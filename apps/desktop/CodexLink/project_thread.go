package main

import (
	"bytes"
	"context"
	"crypto/rand"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"time"
	"unicode"

	"github.com/shuaigehuang/codexlink/internal/codex"
)

type CreateProjectResult struct {
	Thread            ThreadBrief `json:"thread"`
	ProjectID         string      `json:"projectId"`
	ProjectName       string      `json:"projectName"`
	Cwd               string      `json:"cwd"`
	TurnID            string      `json:"turnId"`
	Status            string      `json:"status"`
	ProjectRegistered bool        `json:"projectRegistered"`
	ProjectWarning    string      `json:"projectWarning,omitempty"`
}

func (s *CodexLinkService) CreateProjectThread(ctx context.Context, text string) (CreateProjectResult, error) {
	text = strings.TrimSpace(text)
	if text == "" {
		return CreateProjectResult{}, errors.New("指令不能为空")
	}

	s.opMu.Lock()
	defer s.opMu.Unlock()

	if err := s.ensureCodex(ctx); err != nil {
		return CreateProjectResult{}, err
	}

	root := s.newProjectRoot(ctx)
	projectName := projectNameFromText(text)
	folder, err := createProjectFolder(root, projectName)
	if err != nil {
		return CreateProjectResult{}, fmt.Errorf("创建项目目录失败: %w", err)
	}
	projectName = filepath.Base(folder)

	started, err := s.client.StartThread(ctx, codex.ThreadStartParams{
		Cwd:            folder,
		ApprovalPolicy: "on-request",
		ThreadSource:   "codexlink-mobile",
	})
	if err != nil {
		_ = os.Remove(folder)
		return CreateProjectResult{}, fmt.Errorf("创建项目会话失败: %w", err)
	}

	turn, err := s.client.StartTurn(ctx, codex.TurnStartParams{
		ThreadID:       started.Thread.ID,
		Cwd:            folder,
		ApprovalPolicy: "on-request",
		Input: []codex.UserInput{
			{Type: "text", Text: text},
		},
	})
	if err != nil {
		cleanupCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		var deleted any
		_ = s.client.Call(cleanupCtx, "thread/delete", map[string]string{
			"threadId": started.Thread.ID,
		}, &deleted)
		_ = os.RemoveAll(folder)
		return CreateProjectResult{}, fmt.Errorf("开启项目对话失败: %w", err)
	}

	projectID, registerErr := registerCodexProject(started.Thread.ID, folder)
	result := CreateProjectResult{
		Thread:            toThreadBrief(started.Thread),
		ProjectID:         projectID,
		ProjectName:       projectName,
		Cwd:               folder,
		TurnID:            turn.Turn.ID,
		Status:            turn.Turn.Status,
		ProjectRegistered: registerErr == nil,
	}
	result.Thread.Cwd = folder
	result.Thread.Name = projectName
	result.Thread.UpdatedAt = time.Now().Unix()
	result.Thread.UpdatedLabel = formatUnix(result.Thread.UpdatedAt)
	if registerErr != nil {
		result.ProjectWarning = "项目会话已创建，但写入 Codex 项目列表失败: " + registerErr.Error()
	}
	return result, nil
}

func (s *CodexLinkService) newProjectRoot(ctx context.Context) string {
	if configured := strings.TrimSpace(os.Getenv("CODEXLINK_PROJECTS_ROOT")); configured != "" {
		if absolute, err := filepath.Abs(configured); err == nil {
			return absolute
		}
	}
	if executable, err := os.Executable(); err == nil {
		if resolved, err := filepath.EvalSymlinks(executable); err == nil {
			executable = resolved
		}
		if root := codexAncestor(filepath.Dir(executable)); root != "" {
			return root
		}
	}
	threads, err := s.client.ListThreads(ctx, codex.ThreadListParams{
		Limit:         10,
		SortKey:       "updated_at",
		SortDirection: "desc",
	})
	if err == nil {
		for _, thread := range threads.Data {
			if root := codexAncestor(thread.Cwd); root != "" {
				return root
			}
		}
	}
	for _, candidate := range []string{`D:\codex`, `C:\codex`} {
		if info, err := os.Stat(candidate); err == nil && info.IsDir() {
			return candidate
		}
	}
	home, err := os.UserHomeDir()
	if err != nil {
		return filepath.Join(os.TempDir(), "CodexLinkProjects")
	}
	return filepath.Join(home, "Documents", "CodexLinkProjects")
}

func codexAncestor(path string) string {
	path = strings.TrimSpace(path)
	if path == "" {
		return ""
	}
	info, err := os.Stat(path)
	if err != nil || !info.IsDir() {
		return ""
	}
	clean := filepath.Clean(path)
	volume := filepath.VolumeName(clean)
	rest := strings.TrimPrefix(clean, volume)
	parts := strings.FieldsFunc(rest, func(r rune) bool {
		return r == '\\' || r == '/'
	})
	for index := len(parts) - 1; index >= 0; index-- {
		if strings.EqualFold(parts[index], "codex") {
			return volume + string(os.PathSeparator) + filepath.Join(parts[:index+1]...)
		}
	}
	return ""
}

func projectNameFromText(text string) string {
	line := strings.TrimSpace(strings.SplitN(text, "\n", 2)[0])
	var runes []rune
	for _, r := range line {
		if unicode.IsControl(r) || strings.ContainsRune(`<>:"/\|?*`, r) {
			r = ' '
		}
		runes = append(runes, r)
		if len(runes) >= 24 {
			break
		}
	}
	name := strings.Trim(strings.TrimSpace(string(runes)), ". ")
	if name == "" {
		name = "codex-" + time.Now().Format("20060102-150405")
	}
	switch strings.ToUpper(name) {
	case "CON", "PRN", "AUX", "NUL",
		"COM1", "COM2", "COM3", "COM4", "COM5", "COM6", "COM7", "COM8", "COM9",
		"LPT1", "LPT2", "LPT3", "LPT4", "LPT5", "LPT6", "LPT7", "LPT8", "LPT9":
		name = "codex-" + name
	}
	return name
}

func createProjectFolder(root, name string) (string, error) {
	if err := os.MkdirAll(root, 0o755); err != nil {
		return "", err
	}
	candidate := filepath.Join(root, name)
	for suffix := 0; suffix < 1000; suffix++ {
		path := candidate
		if suffix > 0 {
			path = fmt.Sprintf("%s-%d", candidate, suffix+1)
		}
		err := os.Mkdir(path, 0o755)
		if err == nil {
			return path, nil
		}
		if !errors.Is(err, os.ErrExist) {
			return "", err
		}
	}
	return "", errors.New("同名项目过多，请稍后重试")
}

func registerCodexProject(threadID, folder string) (string, error) {
	home, err := os.UserHomeDir()
	if err != nil {
		return "", err
	}
	statePath := filepath.Join(home, ".codex", ".codex-global-state.json")
	original, err := os.ReadFile(statePath)
	if err != nil {
		return "", err
	}
	decoder := json.NewDecoder(bytes.NewReader(original))
	decoder.UseNumber()
	var state map[string]any
	if err := decoder.Decode(&state); err != nil {
		return "", err
	}
	projects := anyMap(state["local-projects"])
	for id, raw := range projects {
		project := anyMap(raw)
		if project == nil {
			continue
		}
		for _, root := range anyStrings(project["rootPaths"]) {
			if samePath(root, folder) {
				assignThreadToProject(state, threadID, id)
				if err := writeCodexState(statePath, state, original); err != nil {
					return id, err
				}
				return id, nil
			}
		}
	}

	projectID, err := newProjectUUID()
	if err != nil {
		return "", err
	}
	now := time.Now().UnixMilli()
	projects[projectID] = map[string]any{
		"id":        projectID,
		"name":      filepath.Base(folder),
		"rootPaths": []any{folder},
		"createdAt": now,
		"updatedAt": now,
	}
	state["local-projects"] = projects
	order := anyStrings(state["project-order"])
	nextOrder := []any{projectID}
	for _, id := range order {
		if id != projectID {
			nextOrder = append(nextOrder, id)
		}
	}
	state["project-order"] = nextOrder
	assignThreadToProject(state, threadID, projectID)
	if err := writeCodexState(statePath, state, original); err != nil {
		return "", err
	}
	return projectID, nil
}

func assignThreadToProject(state map[string]any, threadID, projectID string) {
	assignments := anyMap(state["thread-project-assignments"])
	assignments[threadID] = map[string]any{
		"projectKind": "local",
		"projectId":   projectID,
	}
	state["thread-project-assignments"] = assignments

	membership := anyMap(state["thread-project-membership-host-ids"])
	membership[threadID] = "local"
	state["thread-project-membership-host-ids"] = membership

	if projectless, ok := state["projectless-thread-ids"].([]any); ok {
		kept := make([]any, 0, len(projectless))
		for _, id := range projectless {
			if fmt.Sprint(id) != threadID {
				kept = append(kept, id)
			}
		}
		state["projectless-thread-ids"] = kept
	}
}

func writeCodexState(path string, state map[string]any, original []byte) error {
	data, err := json.Marshal(state)
	if err != nil {
		return err
	}
	backup := path + ".codexlink-backup"
	if _, err := os.Stat(backup); errors.Is(err, os.ErrNotExist) {
		_ = os.WriteFile(backup, original, 0o600)
	}
	temp := path + ".codexlink-tmp"
	if err := os.WriteFile(temp, data, 0o600); err != nil {
		return err
	}
	if err := os.Rename(temp, path); err != nil {
		_ = os.Remove(temp)
		return os.WriteFile(path, data, 0o600)
	}
	return nil
}

func anyMap(value any) map[string]any {
	if mapped, ok := value.(map[string]any); ok {
		return mapped
	}
	return map[string]any{}
}

func anyStrings(value any) []string {
	out := make([]string, 0)
	switch values := value.(type) {
	case []any:
		for _, item := range values {
			out = append(out, fmt.Sprint(item))
		}
	case []string:
		out = append(out, values...)
	}
	return out
}

func samePath(left, right string) bool {
	return strings.EqualFold(filepath.Clean(left), filepath.Clean(right))
}

func newProjectUUID() (string, error) {
	var value [16]byte
	if _, err := rand.Read(value[:]); err != nil {
		return "", err
	}
	value[6] = (value[6] & 0x0f) | 0x40
	value[8] = (value[8] & 0x3f) | 0x80
	return fmt.Sprintf(
		"%x-%x-%x-%x-%x",
		value[0:4],
		value[4:6],
		value[6:8],
		value[8:10],
		value[10:16],
	), nil
}
