import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../mobile_controller.dart';
import '../models.dart';
import '../relay_client.dart';
import '../theme.dart';
import 'widgets.dart';

class ThreadDetailScreen extends StatefulWidget {
  const ThreadDetailScreen({
    super.key,
    required this.controller,
    required this.thread,
    this.initialDraft = '',
    this.autoSend = false,
  });

  final MobileController controller;
  final ThreadBrief thread;
  final String initialDraft;
  final bool autoSend;

  @override
  State<ThreadDetailScreen> createState() => _ThreadDetailScreenState();
}

class _ThreadDetailScreenState extends State<ThreadDetailScreen>
    with WidgetsBindingObserver {
  final TextEditingController _composer = TextEditingController();
  final ScrollController _scroll = ScrollController();
  ThreadDetail? _detail;
  String? _error;
  bool _loading = true;
  bool _sending = false;
  bool _uploading = false;
  double _uploadProgress = 0;
  String _uploadingFileName = '';
  UploadedFile? _pendingUpload;
  bool _waitingReply = false;
  bool _showJumpToBottom = false;
  bool _pollingLive = false;
  bool _loadingOlder = false;
  bool _loadingReasoning = false;
  bool _reasoningLoaded = false;
  bool _hasMore = false;
  bool _appActive = true;
  int _latestTimestamp = 0;
  String _olderCursor = '';
  Timer? _liveTimer;
  bool _wasConnected = false;
  bool _autoSendStarted = false;
  late bool _collapseCommands;
  final Map<String, bool> _commandExpanded = <String, bool>{};
  final Map<String, bool> _reasoningExpanded = <String, bool>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _collapseCommands = widget.controller.collapseCommands;
    _wasConnected = widget.controller.connected;
    if (widget.initialDraft.isNotEmpty) {
      _composer.text = widget.initialDraft;
    }
    widget.controller.addListener(_handleControllerChange);
    _scroll.addListener(_handleScroll);
    unawaited(
      _load(scrollToBottom: true).then((_) {
        if (!mounted ||
            !widget.autoSend ||
            _autoSendStarted ||
            _composer.text.trim().isEmpty) {
          return;
        }
        _autoSendStarted = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            unawaited(_send());
          }
        });
      }),
    );
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(_handleControllerChange);
    _scroll.removeListener(_handleScroll);
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    if (_appActive) {
      unawaited(_load(scrollToBottom: true));
    } else {
      _liveTimer?.cancel();
    }
  }

  void _handleControllerChange() {
    final collapsed = widget.controller.collapseCommands;
    final connected = widget.controller.connected;
    final reconnected = connected && !_wasConnected;
    _wasConnected = connected;
    if (collapsed != _collapseCommands && mounted) {
      setState(() {
        _collapseCommands = collapsed;
        _commandExpanded.clear();
      });
    }
    if (reconnected && mounted) {
      unawaited(_load(scrollToBottom: true));
    }
  }

  void _handleScroll() {
    if (!_scroll.hasClients) {
      return;
    }
    final show = _scroll.offset > 240;
    if (show != _showJumpToBottom && mounted) {
      setState(() => _showJumpToBottom = show);
    }
  }

  bool _isCommandExpanded(String key) {
    return _commandExpanded[key] ?? !_collapseCommands;
  }

  void _toggleCommand(String key) {
    setState(() => _commandExpanded[key] = !_isCommandExpanded(key));
  }

  bool _isReasoningExpanded(ThreadItem item) {
    final expanded = _reasoningExpanded[item.id];
    return expanded ?? !item.completed;
  }

  void _toggleReasoning(String key, bool current) {
    setState(() => _reasoningExpanded[key] = !current);
  }

  Future<void> _showMobileFileSheet() async {
    FocusScope.of(context).unfocus();
    final shouldPick = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '加入手机内的文件',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '从手机存储中选择文件，上传后会保存到电脑并加入当前会话。',
                style: TextStyle(
                  color: textSecondary,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Material(
                color: bgColor,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: () => Navigator.pop(context, true),
                  borderRadius: BorderRadius.circular(20),
                  child: const Padding(
                    padding: EdgeInsets.all(15),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 23,
                          backgroundColor: softBlue,
                          child: Icon(
                            Icons.folder_open_rounded,
                            color: brandColor,
                            size: 24,
                          ),
                        ),
                        SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '从手机选择文件',
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                '支持普通文件，单个文件最大 100 MB',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: textTertiary),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (shouldPick == true && mounted) {
      await _pickAndUpload();
    }
  }

  Future<void> _pickAndUpload() async {
    if (_uploading || _sending) {
      return;
    }
    try {
      final selected = await FilePicker.pickFile();
      if (selected == null || !mounted) {
        return;
      }
      final selectedPath = selected.path;
      if (selectedPath == null || selectedPath.isEmpty) {
        throw const RelayException('无法读取所选文件路径，请重新选择');
      }
      final file = File(selectedPath);
      if (!await file.exists()) {
        throw const RelayException('无法读取所选文件，请重新选择');
      }
      final size = await file.length();
      if (!mounted) {
        return;
      }
      if (size > maxUploadFileBytes) {
        showMessage(context, '文件不能超过 100 MB', error: true);
        return;
      }
      final fileName = selected.name.trim().isEmpty
          ? 'upload.bin'
          : selected.name.trim();
      setState(() {
        _uploading = true;
        _uploadProgress = 0;
        _uploadingFileName = fileName;
      });
      final uploaded = await widget.controller.uploadFile(
        file,
        fileName,
        onProgress: (progress) {
          if (mounted) {
            setState(() => _uploadProgress = progress);
          }
        },
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _pendingUpload = uploaded;
        _uploadProgress = 1;
      });
      showMessage(context, '文件已上传到电脑，发送指令时会继续当前会话');
    } catch (exception) {
      if (mounted) {
        showMessage(context, friendlyError(exception), error: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploading = false;
          _uploadingFileName = '';
          if (_pendingUpload == null) {
            _uploadProgress = 0;
          }
        });
      }
    }
  }

  Future<void> _load({bool scrollToBottom = false}) async {
    if (mounted) {
      setState(() {
        _loading = _detail == null;
        _error = null;
      });
    }
    if (_detail == null) {
      final cached = await widget.controller.readCachedThread(widget.thread.id);
      if (cached != null && mounted) {
        _applyDetail(
          cached,
          scrollToBottom: scrollToBottom,
          finishLoading: true,
        );
      }
    }
    try {
      final detail = await widget.controller.readThread(widget.thread.id);
      if (!mounted) {
        return;
      }
      _applyDetail(detail, scrollToBottom: scrollToBottom);
      widget.controller.cacheThread(detail);
      _scheduleReasoningLoad();
    } catch (exception) {
      if (mounted && _detail == null) {
        setState(() => _error = friendlyError(exception));
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _scheduleNextPoll();
      }
    }
  }

  void _applyDetail(
    ThreadDetail detail, {
    bool scrollToBottom = false,
    bool finishLoading = false,
  }) {
    if (!mounted) {
      return;
    }
    final thread = detail.thread.name.isEmpty ? widget.thread : detail.thread;
    setState(() {
      _detail = ThreadDetail(
        thread: thread,
        items: detail.items,
        turns: detail.turns,
        latestTimestamp: detail.latestTimestamp,
        active: detail.active,
        hasMore: detail.hasMore,
        olderCursor: detail.olderCursor,
      );
      _error = null;
      _olderCursor = _detail!.olderCursor;
      _hasMore = _detail!.hasMore;
      _latestTimestamp = _newestTimestamp(
        _detail!.items,
        _detail!.latestTimestamp,
      );
      if (finishLoading) {
        _loading = false;
      }
      if (_detail!.items.any((item) => item.isReasoning)) {
        _reasoningLoaded = true;
      }
    });
    if (scrollToBottom) {
      _scrollToBottom();
    }
  }

  void _scheduleReasoningLoad() {
    if (_reasoningLoaded || _loadingReasoning) {
      return;
    }
    _loadingReasoning = true;
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 180), _loadReasoning),
    );
  }

  Future<void> _loadReasoning() async {
    try {
      final update = await widget.controller.readLatestReasoning(
        widget.thread.id,
      );
      if (!mounted || update.items.isEmpty) {
        return;
      }
      final current = _detail;
      if (current == null) {
        return;
      }
      final merged = mergeThreadItems(current.items, update.items);
      final nextLatest = _newestTimestamp(update.items, _latestTimestamp);
      setState(() {
        _detail = ThreadDetail(
          thread: update.thread.name.isEmpty ? current.thread : update.thread,
          items: merged,
          turns: current.turns,
          latestTimestamp: nextLatest,
          active: update.active || current.active,
          hasMore: current.hasMore,
          olderCursor: current.olderCursor,
        );
        _latestTimestamp = nextLatest;
        _reasoningLoaded = true;
      });
      widget.controller.cacheThread(_detail!);
    } catch (_) {
      // Reasoning is an enrichment; the summary view remains usable.
    } finally {
      _loadingReasoning = false;
    }
  }

  Future<void> _loadOlder() async {
    final current = _detail;
    if (current == null || _loadingOlder || !_hasMore || _olderCursor.isEmpty) {
      return;
    }
    setState(() => _loadingOlder = true);
    try {
      final page = await widget.controller.readOlderThread(
        widget.thread.id,
        cursor: _olderCursor,
      );
      if (!mounted) {
        return;
      }
      final merged = mergeOlderThreadItems(page.items, current.items);
      setState(() {
        _detail = ThreadDetail(
          thread: current.thread,
          items: merged,
          turns: current.turns + page.turns,
          latestTimestamp: current.latestTimestamp,
          active: current.active || page.active,
          hasMore: page.hasMore,
          olderCursor: page.olderCursor,
        );
        _hasMore = page.hasMore;
        _olderCursor = page.olderCursor;
      });
      widget.controller.cacheThread(_detail!);
    } catch (exception) {
      if (mounted) {
        showMessage(context, friendlyError(exception), error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _loadingOlder = false);
      }
    }
  }

  Future<void> _pollLive() async {
    if (!mounted ||
        !_appActive ||
        _loading ||
        _pollingLive ||
        !widget.controller.connected ||
        _detail == null) {
      return;
    }
    _pollingLive = true;
    try {
      final current = _detail!;
      final update = await widget.controller.readThread(
        widget.thread.id,
        sinceTimestamp: _latestTimestamp,
        includeReasoning: current.active,
      );
      if (!mounted) {
        return;
      }
      if (update.items.isEmpty) {
        if (update.active != current.active) {
          setState(() {
            _detail = ThreadDetail(
              thread: current.thread,
              items: current.items,
              turns: current.turns,
              latestTimestamp: current.latestTimestamp,
              active: update.active,
              hasMore: current.hasMore,
              olderCursor: current.olderCursor,
            );
          });
        }
        return;
      }
      final merged = mergeThreadItems(current.items, update.items);
      if (_sameThreadItems(current.items, merged) &&
          update.active == current.active) {
        return;
      }
      final followBottom = !_scroll.hasClients || _scroll.offset < 96;
      final nextLatest = _newestTimestamp(update.items, _latestTimestamp);
      setState(() {
        _detail = ThreadDetail(
          thread: update.thread.name.isEmpty ? current.thread : update.thread,
          items: merged,
          turns: current.turns,
          latestTimestamp: nextLatest,
          active: update.active,
          hasMore: current.hasMore,
          olderCursor: current.olderCursor,
        );
        _latestTimestamp = nextLatest;
        if (merged.any((item) => item.isReasoning)) {
          _reasoningLoaded = true;
        }
      });
      widget.controller.cacheThread(_detail!);
      if (followBottom) {
        _scrollToBottom();
      }
    } catch (_) {
      // Transient polling failures are retried on the next interval.
    } finally {
      _pollingLive = false;
    }
  }

  void _scheduleNextPoll() {
    _liveTimer?.cancel();
    if (!mounted || !_appActive) {
      return;
    }
    final delay = (_detail?.active ?? false)
        ? const Duration(milliseconds: 500)
        : const Duration(seconds: 3);
    _liveTimer = Timer(delay, () async {
      await _pollLive();
      _scheduleNextPoll();
    });
  }

  void _scrollToBottom({bool animated = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) {
        return;
      }
      if (animated) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      } else {
        _scroll.jumpTo(0);
      }
    });
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    final upload = _pendingUpload;
    if ((text.isEmpty && upload == null) || _sending || _uploading) {
      return;
    }
    final messageText = upload == null
        ? text
        : text.isEmpty
        ? '手机上传的文件已保存到电脑：${upload.path}\n请查看这个文件。'
        : '手机上传的文件已保存到电脑：${upload.path}\n\n$text';
    setState(() {
      _sending = true;
      _waitingReply = true;
    });
    var waitNoticeShown = false;
    try {
      var attempt = 0;
      SendResult? sent;
      while (true) {
        try {
          sent = await widget.controller.sendMessage(
            widget.thread.id,
            messageText,
          );
          break;
        } catch (exception) {
          final busy = exception.toString().contains('thread_busy');
          if (!busy || attempt >= 39) {
            rethrow;
          }
          attempt += 1;
          if (!waitNoticeShown && mounted) {
            waitNoticeShown = true;
            showMessage(context, '电脑端正在使用这个会话，请在电脑上切换到其他会话；正在自动等待，不会新建会话');
          }
          await Future<void>.delayed(const Duration(seconds: 3));
        }
      }
      _composer.clear();
      if (mounted) {
        setState(() {
          _pendingUpload = null;
          _uploadProgress = 0;
          if (_detail != null) {
            _detail = ThreadDetail(
              thread: _detail!.thread,
              items: _detail!.items,
              turns: _detail!.turns,
              latestTimestamp: _detail!.latestTimestamp,
              active: true,
              hasMore: _detail!.hasMore,
              olderCursor: _detail!.olderCursor,
            );
          }
        });
        _scheduleNextPoll();
      }
      if (mounted) {
        showMessage(
          context,
          sent.status == 'queued'
              ? '指令已加入电脑端会话队列，将在当前任务结束后继续执行'
              : '指令已发送到当前会话，正在等待 Codex 回复',
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 350));
      await _pollLive();
    } catch (exception) {
      if (mounted) {
        showMessage(context, friendlyError(exception), error: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
          _waitingReply = false;
        });
        _scheduleNextPoll();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _detail?.items ?? const <ThreadItem>[];
    final rows = _buildRows(items);
    final olderRowCount = rows.isNotEmpty && _hasMore ? 1 : 0;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        backgroundColor: bgColor,
        leadingWidth: 70,
        leading: Padding(
          padding: const EdgeInsets.only(left: 14, top: 8, bottom: 8),
          child: CircleIconButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.maybePop(context),
            tooltip: '返回',
          ),
        ),
        title: Text(
          _detail?.thread.name ?? widget.thread.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14, top: 8, bottom: 8),
            child: CircleIconButton(
              icon: Icons.refresh_rounded,
              tooltip: '刷新回复',
              onTap: _loading ? null : () => _load(scrollToBottom: true),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null && items.isEmpty
                    ? EmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: '读取会话失败',
                        message: _error!,
                        action: FilledButton(
                          onPressed: () => _load(scrollToBottom: true),
                          child: const Text('重新加载'),
                        ),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        reverse: true,
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                        itemCount: rows.isEmpty
                            ? 1
                            : rows.length + olderRowCount,
                        itemBuilder: (context, index) {
                          if (rows.isEmpty) {
                            return SizedBox(
                              height: MediaQuery.sizeOf(context).height * 0.55,
                              child: const Center(
                                child: EmptyState(
                                  icon: Icons.hourglass_empty_rounded,
                                  title: '这个会话还没有消息',
                                  message: '在下方输入指令，开始新的对话。',
                                ),
                              ),
                            );
                          }
                          if (index == rows.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Center(
                                child: TextButton.icon(
                                  onPressed: _loadingOlder ? null : _loadOlder,
                                  icon: _loadingOlder
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.expand_more_rounded,
                                          size: 18,
                                        ),
                                  label: Text(
                                    _loadingOlder ? '正在加载' : '加载更早消息',
                                  ),
                                ),
                              ),
                            );
                          }
                          final row = rows[rows.length - 1 - index];
                          if (!row.isCommand) {
                            if (row.isReasoning) {
                              final item = row.items.first;
                              final reasoningKey = item.id.isEmpty
                                  ? 'reasoning-${row.startIndex}'
                                  : 'reasoning-${item.id}';
                              final expanded = _isReasoningExpanded(item);
                              return _ReasoningBlock(
                                item: item,
                                expanded: expanded,
                                onToggle: () =>
                                    _toggleReasoning(reasoningKey, expanded),
                              );
                            }
                            return _MessageBubble(item: row.items.first);
                          }
                          final commandKey = row.items.first.id.isEmpty
                              ? 'group-${row.startIndex}'
                              : 'group-${row.items.first.id}';
                          return _CommandBlock(
                            items: row.items,
                            expanded: _isCommandExpanded(commandKey),
                            onToggle: () => _toggleCommand(commandKey),
                          );
                        },
                      ),
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 160),
                    opacity: _showJumpToBottom ? 1 : 0,
                    child: IgnorePointer(
                      ignoring: !_showJumpToBottom,
                      child: _JumpToBottomButton(
                        onTap: () => _scrollToBottom(animated: true),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_waitingReply)
            const LinearProgressIndicator(
              minHeight: 2,
              backgroundColor: Colors.transparent,
            ),
          _Composer(
            controller: _composer,
            sending: _sending || _uploading,
            uploading: _uploading,
            uploadProgress: _uploadProgress,
            uploadingFileName: _uploadingFileName,
            attachedFile: _pendingUpload,
            onPickFile: _showMobileFileSheet,
            onRemoveAttachment: () {
              setState(() {
                _pendingUpload = null;
                _uploadProgress = 0;
              });
            },
            onSend: _send,
          ),
        ],
      ),
    );
  }
}

class _ThreadRow {
  _ThreadRow(this.items, this.startIndex);

  final List<ThreadItem> items;
  final int startIndex;

  bool get isCommand => items.isNotEmpty && items.first.isCommand;
  bool get isReasoning => items.isNotEmpty && items.first.isReasoning;
}

List<_ThreadRow> _buildRows(List<ThreadItem> items) {
  final rows = <_ThreadRow>[];
  var index = 0;
  while (index < items.length) {
    if (items[index].isReasoning) {
      rows.add(_ThreadRow(<ThreadItem>[items[index]], index));
      index += 1;
      continue;
    }
    if (!items[index].isCommand) {
      rows.add(_ThreadRow(<ThreadItem>[items[index]], index));
      index += 1;
      continue;
    }
    final start = index;
    final group = <ThreadItem>[];
    while (index < items.length && items[index].isCommand) {
      group.add(items[index]);
      index += 1;
    }
    rows.add(_ThreadRow(group, start));
  }
  return rows;
}

int _newestTimestamp(List<ThreadItem> items, int fallback) {
  var newest = fallback;
  for (final item in items) {
    if (item.timestamp > newest) {
      newest = item.timestamp;
    }
  }
  return newest;
}

bool _sameThreadItems(List<ThreadItem> current, List<ThreadItem> next) {
  if (current.length != next.length) {
    return false;
  }
  for (var index = 0; index < current.length; index += 1) {
    final left = current[index];
    final right = next[index];
    if (left.id != right.id ||
        left.type != right.type ||
        left.text != right.text ||
        left.command != right.command ||
        left.output != right.output ||
        left.timestamp != right.timestamp ||
        left.completed != right.completed) {
      return false;
    }
  }
  return true;
}

class _ReasoningBlock extends StatelessWidget {
  const _ReasoningBlock({
    required this.item,
    required this.expanded,
    required this.onToggle,
  });

  final ThreadItem item;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: softBlue,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDCE6FB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  const Icon(
                    Icons.psychology_alt_rounded,
                    size: 19,
                    color: brandColor,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    '思考过程',
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.completed ? '已完成' : '进行中',
                    style: TextStyle(
                      color: item.completed ? accentColor : brandColor,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    expanded ? '收起' : '展开',
                    style: const TextStyle(color: textSecondary, fontSize: 13),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 20,
                    color: textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 0, 15, 14),
              child: SelectableText(
                item.text,
                style: const TextStyle(
                  color: textPrimary,
                  fontSize: 15,
                  height: 1.55,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CommandBlock extends StatelessWidget {
  const _CommandBlock({
    required this.items,
    required this.expanded,
    required this.onToggle,
  });

  final List<ThreadItem> items;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final hasOutput = items.any((item) => item.output.isNotEmpty);
    final label = items.length > 1 ? '电脑命令 ×${items.length}' : '电脑命令';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.terminal_rounded,
                    size: 18,
                    color: textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      color: textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (!expanded && hasOutput) ...[
                    const SizedBox(width: 8),
                    const Text(
                      '有输出',
                      style: TextStyle(color: textTertiary, fontSize: 12.5),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    expanded ? '收起' : '展开',
                    style: const TextStyle(color: textSecondary, fontSize: 13),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 20,
                    color: textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < items.length; i += 1) ...[
                    if (i > 0) const Divider(height: 18),
                    SelectableText(
                      '\$ ${items[i].command}',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                        height: 1.45,
                        color: Color(0xFF227A67),
                      ),
                    ),
                    if (items[i].output.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SelectableText(
                        items[i].output,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          height: 1.45,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _JumpToBottomButton extends StatelessWidget {
  const _JumpToBottomButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardColor,
      elevation: 5,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: cardBorderColor),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.arrow_downward_rounded, size: 18, color: brandColor),
              SizedBox(width: 6),
              Text(
                '到底部',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.item});

  final ThreadItem item;

  @override
  Widget build(BuildContext context) {
    final isUser = item.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.86,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isUser ? softGray : cardColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(22),
            topRight: const Radius.circular(22),
            bottomLeft: Radius.circular(isUser ? 22 : 7),
            bottomRight: Radius.circular(isUser ? 7 : 22),
          ),
          border: Border.all(color: isUser ? softGray : cardBorderColor),
          boxShadow: isUser
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.025),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isUser ? '你' : 'Codex',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: isUser ? textSecondary : brandColor,
              ),
            ),
            const SizedBox(height: 6),
            SelectableText(
              item.text,
              style: const TextStyle(
                fontSize: 16.5,
                height: 1.52,
                color: textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.uploading,
    required this.uploadProgress,
    required this.uploadingFileName,
    required this.attachedFile,
    required this.onPickFile,
    required this.onRemoveAttachment,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final bool uploading;
  final double uploadProgress;
  final String uploadingFileName;
  final UploadedFile? attachedFile;
  final VoidCallback onPickFile;
  final VoidCallback onRemoveAttachment;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 5),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: cardBorderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (uploading || attachedFile != null) ...[
                _AttachmentPanel(
                  uploading: uploading,
                  progress: uploadProgress,
                  uploadingFileName: uploadingFileName,
                  file: attachedFile,
                  onRemove: onRemoveAttachment,
                ),
                const SizedBox(height: 8),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: sending ? null : onPickFile,
                    tooltip: '加入手机内的文件',
                    iconSize: appComposerAddIconSize,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: appCircleButtonTapSize,
                      height: appCircleButtonTapSize,
                    ),
                    icon: uploading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              value: uploadProgress <= 0
                                  ? null
                                  : uploadProgress,
                            ),
                          )
                        : const Icon(
                            Icons.add_rounded,
                            size: appComposerAddIconSize,
                          ),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        filled: false,
                        isDense: true,
                        hintText: attachedFile == null
                            ? '发送指令，或加入文件…'
                            : '补充说明，或直接发送文件…',
                        hintStyle: const TextStyle(
                          color: textTertiary,
                          fontSize: 16.5,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  SizedBox(
                    width: appCircleButtonTapSize,
                    height: appCircleButtonTapSize,
                    child: Center(
                      child: Material(
                        color: sending ? const Color(0xFFDDE1E8) : textPrimary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: sending ? null : onSend,
                          customBorder: const CircleBorder(),
                          child: SizedBox(
                            width: appComposerSendSize,
                            height: appComposerSendSize,
                            child: sending
                                ? const Padding(
                                    padding: EdgeInsets.all(10),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.arrow_upward_rounded,
                                    color: Colors.white,
                                    size: 21,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttachmentPanel extends StatelessWidget {
  const _AttachmentPanel({
    required this.uploading,
    required this.progress,
    required this.uploadingFileName,
    required this.file,
    required this.onRemove,
  });

  final bool uploading;
  final double progress;
  final String uploadingFileName;
  final UploadedFile? file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final uploaded = file;
    final percent = (progress * 100).clamp(0, 100).round();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardBorderColor),
      ),
      child: Row(
        children: [
          Icon(
            uploading ? Icons.cloud_upload_rounded : Icons.check_circle_rounded,
            size: 24,
            color: uploading ? warningColor : accentColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  uploading
                      ? '正在上传到电脑 · $percent%'
                      : '已上传到电脑 · ${_formatFileSize(uploaded!.size)}',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  uploading ? uploadingFileName : uploaded!.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, color: textSecondary),
                ),
                if (!uploading && uploaded != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    uploaded.path,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      height: 1.3,
                      color: textTertiary,
                    ),
                  ),
                ],
                if (uploading) ...[
                  const SizedBox(height: 7),
                  LinearProgressIndicator(
                    minHeight: 4,
                    value: progress <= 0 ? null : progress,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ],
            ),
          ),
          if (!uploading)
            IconButton(
              tooltip: '从待发送中移除，电脑上的文件不会删除',
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
        ],
      ),
    );
  }
}

String _formatFileSize(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  if (bytes >= 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }
  return '$bytes B';
}
