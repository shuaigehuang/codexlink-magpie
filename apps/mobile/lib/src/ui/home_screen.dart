import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../mobile_controller.dart';
import '../models.dart';
import '../theme.dart';
import 'magpie_page.dart';
import 'overview_page.dart';
import 'settings_page.dart';
import 'thread_detail_screen.dart';
import 'threads_page.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final MobileController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final List<int> _tabHistory = <int>[];
  int _index = 0;
  bool _initialLoadStarted = false;
  DateTime? _lastRootBackAt;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_controllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controllerChanged();
      }
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_controllerChanged);
    super.dispose();
  }

  void _controllerChanged() {
    if (!mounted ||
        _initialLoadStarted ||
        !widget.controller.connected ||
        widget.controller.busy) {
      return;
    }
    _initialLoadStarted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_loadInitialData());
      }
    });
  }

  Future<void> _loadInitialData() async {
    try {
      await widget.controller.refreshAll();
    } catch (_) {
      // The overview shows the connection/sync error and a retry action.
    }
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _select(int index) {
    if (_scaffoldKey.currentState?.isDrawerOpen == true) {
      Navigator.of(context).pop();
    }
    if (_index != index) {
      setState(() {
        _tabHistory.add(_index);
        _index = index;
      });
    }
  }

  void _handleSystemBack() {
    if (_scaffoldKey.currentState?.isDrawerOpen == true) {
      Navigator.of(context).pop();
      return;
    }
    if (_tabHistory.isNotEmpty) {
      setState(() => _index = _tabHistory.removeLast());
      return;
    }
    if (_index != 0) {
      setState(() => _index = 0);
      return;
    }
    final now = DateTime.now();
    final lastBack = _lastRootBackAt;
    if (lastBack != null &&
        now.difference(lastBack) <= const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastRootBackAt = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('再按一次返回键退出 CodexLink')));
  }

  void _openThread(ThreadBrief thread) {
    if (_scaffoldKey.currentState?.isDrawerOpen == true) {
      Navigator.of(context).pop();
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ThreadDetailScreen(controller: widget.controller, thread: thread),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      OverviewPage(
        controller: widget.controller,
        onOpenDrawer: _openDrawer,
        onOpenThreads: () => _select(1),
        onOpenMagpie: () => _select(2),
        onOpenSettings: () => _select(3),
      ),
      ThreadsPage(controller: widget.controller, onOpenDrawer: _openDrawer),
      MagpiePage(controller: widget.controller, onOpenDrawer: _openDrawer),
      SettingsPage(controller: widget.controller, onOpenDrawer: _openDrawer),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleSystemBack();
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        drawer: _AppDrawer(
          controller: widget.controller,
          index: _index,
          onSelect: _select,
          onOpenThread: _openThread,
        ),
        body: SafeArea(
          bottom: true,
          child: IndexedStack(index: _index, children: pages),
        ),
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer({
    required this.controller,
    required this.index,
    required this.onSelect,
    required this.onOpenThread,
  });

  final MobileController controller;
  final int index;
  final ValueChanged<int> onSelect;
  final ValueChanged<ThreadBrief> onOpenThread;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final recent = controller.threads.take(4).toList();
    return Drawer(
      width: mathMin(width * 0.86, 340),
      backgroundColor: bgColor,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(34)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 14, 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: softBlue,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.terminal_rounded,
                      color: brandColor,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.node?.deviceName.isNotEmpty == true
                              ? controller.node!.deviceName
                              : (controller.config?.deviceName ?? '我的电脑'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          controller.connected ? '电脑在线' : '等待连接',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: controller.connected
                                ? accentColor
                                : textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.settings_rounded,
                    showShadow: false,
                    onTap: () => onSelect(3),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: SegmentedPill(
                labels: const ['工作台', '历史会话'],
                index: index == 1 ? 1 : 0,
                onChanged: (value) => onSelect(value),
              ),
            ),
            const SizedBox(height: 14),
            _DrawerItem(
              icon: Icons.grid_view_rounded,
              label: '工作台',
              selected: index == 0,
              onTap: () => onSelect(0),
            ),
            _DrawerItem(
              icon: Icons.history_rounded,
              label: '历史会话',
              selected: index == 1,
              onTap: () => onSelect(1),
            ),
            _DrawerItem(
              icon: Icons.key_rounded,
              label: 'Magpie 密钥',
              selected: index == 2,
              onTap: () => onSelect(2),
              showChevron: true,
            ),
            _DrawerItem(
              icon: Icons.tune_rounded,
              label: '设置',
              selected: index == 3,
              onTap: () => onSelect(3),
              showChevron: true,
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 8, 22, 8),
              child: Divider(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 4, 18, 4),
              child: Row(
                children: [
                  const Text(
                    '最近会话',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => onSelect(1),
                    child: const Text('查看全部'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: recent.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          '暂无会话',
                          style: TextStyle(color: textSecondary, fontSize: 15),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                      itemCount: recent.length,
                      itemBuilder: (context, i) {
                        final thread = recent[i];
                        return _DrawerThread(
                          thread: thread,
                          onTap: () => onOpenThread(thread),
                        );
                      },
                    ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 8, 22, 16),
              child: Text(
                'CodexLink 1.3.2',
                style: TextStyle(color: textTertiary, fontSize: 12.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.showChevron = false,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected ? cardColor : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: selected ? textPrimary : textSecondary,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                ),
                if (showChevron)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: textTertiary,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerThread extends StatelessWidget {
  const _DrawerThread({required this.thread, required this.onTap});

  final ThreadBrief thread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: softBlue,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: brandColor,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      thread.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (thread.updatedLabel.isNotEmpty)
                      Text(
                        thread.updatedLabel,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: textTertiary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

double mathMin(double a, double b) => a < b ? a : b;
