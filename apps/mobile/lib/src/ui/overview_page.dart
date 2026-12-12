import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../mobile_controller.dart';
import '../models.dart';
import '../relay_client.dart';
import '../theme.dart';
import 'thread_detail_screen.dart';
import 'widgets.dart';

class OverviewPage extends StatefulWidget {
  const OverviewPage({
    super.key,
    required this.controller,
    required this.onOpenDrawer,
    required this.onOpenThreads,
    required this.onOpenMagpie,
    required this.onOpenSettings,
  });

  final MobileController controller;
  final VoidCallback onOpenDrawer;
  final VoidCallback onOpenThreads;
  final VoidCallback onOpenMagpie;
  final VoidCallback onOpenSettings;

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  final TextEditingController _composer = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await widget.controller.refreshAll();
    } catch (exception) {
      if (mounted) {
        showMessage(context, friendlyError(exception), error: true);
      }
    }
  }

  void _openThread(
    ThreadBrief thread, {
    String draft = '',
    bool autoSend = false,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ThreadDetailScreen(
          controller: widget.controller,
          thread: thread,
          initialDraft: draft,
          autoSend: autoSend,
        ),
      ),
    );
  }

  Future<void> _submitComposer() async {
    if (_submitting) {
      return;
    }
    final text = _composer.text.trim();
    if (text.isEmpty) {
      return;
    }
    setState(() => _submitting = true);
    try {
      if (widget.controller.newProjectOnSend) {
        final created = await widget.controller.createProjectThread(text);
        if (!mounted) {
          return;
        }
        _composer.clear();
        unawaited(
          widget.controller.refreshThreads(silent: true).catchError((_) {}),
        );
        if (created.projectWarning.isNotEmpty) {
          showMessage(context, created.projectWarning, error: true);
        }
        _openThread(created.thread);
        return;
      }

      final threads = widget.controller.threads;
      if (threads.isEmpty) {
        showMessage(context, '还没有可继续的会话，请先在电脑上打开 Codex');
        widget.onOpenThreads();
        return;
      }
      _composer.clear();
      _openThread(threads.first, draft: text, autoSend: true);
    } catch (exception) {
      if (mounted) {
        showMessage(context, friendlyError(exception), error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _showComposerActions() async {
    FocusScope.of(context).unfocus();
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 12),
                child: Text(
                  '添加内容',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              _ComposerAction(
                icon: Icons.history_rounded,
                title: '历史会话',
                subtitle: '打开电脑上的 Codex 会话',
                onTap: () {
                  Navigator.pop(context);
                  widget.onOpenThreads();
                },
              ),
              _ComposerAction(
                icon: Icons.key_rounded,
                title: 'Magpie 密钥',
                subtitle: '查看、新建和轮换网关密钥',
                onTap: () {
                  Navigator.pop(context);
                  widget.onOpenMagpie();
                },
              ),
              _ComposerAction(
                icon: Icons.tune_rounded,
                title: '连接设置',
                subtitle: '查看服务器、权限和安全状态',
                onTap: () {
                  Navigator.pop(context);
                  widget.onOpenSettings();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final node = widget.controller.node;
    final relay = widget.controller.relay;
    final connected = widget.controller.connected;
    final syncError = widget.controller.syncError.isEmpty
        ? (connected ? '' : widget.controller.connectionError)
        : widget.controller.syncError;
    final deviceName = node?.deviceName.isNotEmpty == true
        ? node!.deviceName
        : (widget.controller.config?.deviceName ?? '我的电脑');

    return Column(
      children: [
        PageHeader(
          title: 'CodexLink',
          onMenu: widget.onOpenDrawer,
          action: CircleIconButton(
            icon: Icons.refresh_rounded,
            tooltip: '刷新全部状态',
            onTap: widget.controller.busy ? null : _refresh,
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              children: [
                const Center(child: WireframeBot(size: 176)),
                const SizedBox(height: 8),
                const Text(
                  'CodexLink，我来帮你',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 31,
                    height: 1.18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.1,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '连接 $deviceName，在手机上继续 Codex 会话、发送指令并管理 Magpie。',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: textSecondary,
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 13),
                Center(
                  child: StatusBadge(
                    label: connected
                        ? '已连接'
                        : (widget.controller.connecting ? '连接中' : '离线'),
                    ok: connected,
                    warning: !connected && widget.controller.connecting,
                  ),
                ),
                const SizedBox(height: 20),
                SegmentedPill(
                  labels: const ['工作台', '我的电脑'],
                  index: 0,
                  onChanged: (value) {
                    if (value == 1) {
                      widget.onOpenSettings();
                    }
                  },
                ),
                const SizedBox(height: 18),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    QuickChip(
                      icon: Icons.history_rounded,
                      label: '历史会话',
                      onTap: widget.onOpenThreads,
                    ),
                    QuickChip(
                      icon: Icons.key_rounded,
                      label: '密钥管理',
                      onTap: widget.onOpenMagpie,
                    ),
                    QuickChip(
                      icon: Icons.sync_rounded,
                      label: '刷新状态',
                      onTap: widget.controller.busy ? () {} : _refresh,
                    ),
                  ],
                ),
                if (widget.controller.insecure) ...[
                  const SizedBox(height: 18),
                  const WarningCard(
                    title: '当前连接未加密',
                    message: '正在使用 HTTP 明文中继。对话、指令、配对令牌及 Magpie 密钥可能在公网传输中被截获。正式使用请准备已备案域名并启用 HTTPS。',
                  ),
                ],
                if (syncError.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  SectionCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          color: dangerColor,
                          size: 25,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '暂时无法同步',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                syncError,
                                style: const TextStyle(
                                  color: textSecondary,
                                  fontSize: 15,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: widget.controller.busy ? null : _refresh,
                          child: const Text('重试'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = (constraints.maxWidth - 10) / 2;
                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        SizedBox(
                          width: width,
                          child: _StatusCard(
                            icon: Icons.terminal_rounded,
                            label: 'Codex',
                            value: node?.codex.connected == true ? '在线' : '未识别',
                            detail:
                                '${node?.codex.threads ?? widget.controller.threads.length} 个会话',
                            ok: node?.codex.connected == true,
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: _StatusCard(
                            icon: Icons.route_rounded,
                            label: 'Magpie',
                            value: node?.magpie.connected == true
                                ? '运行中'
                                : '未运行',
                            detail:
                                '${node?.magpie.gatewayKeyCount ?? 0} 个网关密钥',
                            ok: node?.magpie.connected == true,
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: _StatusCard(
                            icon: Icons.cloud_done_outlined,
                            label: '中继',
                            value: connected ? '在线' : '离线',
                            detail: relay?.transportLabel ?? '等待连接',
                            ok: connected,
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: _StatusCard(
                            icon: Icons.forum_outlined,
                            label: '历史对话',
                            value: '${widget.controller.threads.length}',
                            detail: widget.controller.lastSyncedAt == null
                                ? '等待同步'
                                : _timeLabel(widget.controller.lastSyncedAt!),
                            ok: widget.controller.threads.isNotEmpty,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '最近会话',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: widget.onOpenThreads,
                      child: const Text('查看全部'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (widget.controller.threads.isEmpty)
                  SectionCard(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: textTertiary,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            '同步后，电脑上的最近 Codex 会话会显示在这里。',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 15.5,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...widget.controller.threads
                      .take(3)
                      .map(
                        (thread) => Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: _RecentThreadCard(
                            thread: thread,
                            onTap: () => _openThread(thread),
                          ),
                        ),
                      ),
                if (node != null) ...[
                  const SizedBox(height: 8),
                  SectionCard(
                    padding: EdgeInsets.zero,
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        dividerColor: Colors.transparent,
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                      ),
                      child: ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 2,
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          18,
                          0,
                          18,
                          16,
                        ),
                        title: const Text(
                          '电脑与版本详情',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        children: [
                          InfoLine(label: '电脑名称', value: node.deviceName),
                          InfoLine(
                            label: 'Codex 版本',
                            value: node.codex.userAgent,
                          ),
                          InfoLine(
                            label: 'Codex 路径',
                            value: node.codex.executable,
                            monospace: true,
                          ),
                          InfoLine(
                            label: 'Magpie 版本',
                            value: node.magpie.version,
                          ),
                          InfoLine(
                            label: 'Magpie 地址',
                            value: node.magpie.url,
                            monospace: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        _HomeComposer(
          controller: _composer,
          enabled: !widget.controller.busy,
          busy: _submitting,
          onAdd: _showComposerActions,
          onSend: () {
            _submitComposer();
          },
        ),
      ],
    );
  }

  String _timeLabel(DateTime time) {
    final minute = time.minute.toString().padLeft(2, '0');
    return '${time.hour}:$minute 已同步';
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    required this.ok,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: ok ? softGreen : softGray,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: ok ? accentColor : textTertiary,
                ),
              ),
              const Spacer(),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ok ? accentColor : textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            label,
            style: const TextStyle(color: textSecondary, fontSize: 14.5),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: textTertiary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _RecentThreadCard extends StatelessWidget {
  const _RecentThreadCard({required this.thread, required this.onTap});

  final ThreadBrief thread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = thread.preview.trim().isEmpty
        ? (thread.cwd.isEmpty ? '暂无预览' : thread.cwd)
        : thread.preview.trim().replaceAll('\n', ' ');
    return SectionCard(
      padding: const EdgeInsets.all(15),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: softBlue,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: brandColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  thread.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: textSecondary, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (thread.updatedLabel.isNotEmpty)
                Text(
                  thread.updatedLabel,
                  style: const TextStyle(color: textTertiary, fontSize: 12.5),
                ),
              const SizedBox(height: 5),
              const Icon(
                Icons.chevron_right_rounded,
                color: textTertiary,
                size: 21,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HomeComposer extends StatelessWidget {
  const _HomeComposer({
    required this.controller,
    required this.enabled,
    required this.busy,
    required this.onAdd,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool busy;
  final VoidCallback onAdd;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: false,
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
                blurRadius: 24,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: enabled && !busy ? onAdd : null,
                tooltip: '添加',
                iconSize: appComposerAddIconSize,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: appCircleButtonTapSize,
                  height: appCircleButtonTapSize,
                ),
                icon: const Icon(
                  Icons.add_rounded,
                  size: appComposerAddIconSize,
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: TextField(
                  controller: controller,
                  enabled: enabled && !busy,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => onSend(),
                  decoration: InputDecoration(
                    filled: false,
                    isDense: true,
                    hintText: busy ? '正在发送指令…' : '安排任务，或发送指令…',
                    hintStyle: const TextStyle(
                      color: textTertiary,
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 2),
              SizedBox(
                width: appCircleButtonTapSize,
                height: appCircleButtonTapSize,
                child: Center(
                  child: Material(
                    color: enabled && !busy
                        ? textPrimary
                        : const Color(0xFFDDE1E8),
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: enabled && !busy ? onSend : null,
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: appComposerSendSize,
                        height: appComposerSendSize,
                        child: busy
                            ? const Padding(
                                padding: EdgeInsets.all(13),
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
        ),
      ),
    );
  }
}

class _ComposerAction extends StatelessWidget {
  const _ComposerAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: textPrimary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: textTertiary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
