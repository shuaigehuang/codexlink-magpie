package main

import (
	"path/filepath"
	"strings"
	"testing"
)

func TestProjectNameFromText(t *testing.T) {
	name := projectNameFromText("  帮我做一个 / 新项目: 测试?\n第二行 ")
	if strings.ContainsAny(name, `<>:"/\|?*`) {
		t.Fatalf("name still contains invalid path characters: %q", name)
	}
	if name == "" || len([]rune(name)) > 24 {
		t.Fatalf("unexpected name: %q", name)
	}
}

func TestCodexAncestor(t *testing.T) {
	root := filepath.Join(t.TempDir(), "codex", "project")
	if _, err := createProjectFolder(root, "child"); err != nil {
		t.Skipf("cannot create test folder: %v", err)
	}
	got := codexAncestor(filepath.Join(root, "child"))
	want := filepath.Dir(root)
	if !samePath(got, want) {
		t.Fatalf("codexAncestor() = %q, want %q", got, want)
	}
}

func TestCreateProjectFolderAvoidsCollisions(t *testing.T) {
	root := t.TempDir()
	first, err := createProjectFolder(root, "demo")
	if err != nil {
		t.Fatal(err)
	}
	second, err := createProjectFolder(root, "demo")
	if err != nil {
		t.Fatal(err)
	}
	if first == second {
		t.Fatalf("expected unique folders, both were %q", first)
	}
}
