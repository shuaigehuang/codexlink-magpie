import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

const double appCircleButtonSize = 44;
const double appCircleButtonTapSize = 48;
const double appComposerSendSize = 36;
const double appComposerAddIconSize = 24;
const double appQuickChipHeight = 36;

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? cardColor,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: borderColor ?? cardBorderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) {
      return content;
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: content,
      ),
    );
  }
}

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = appCircleButtonSize,
    this.background = cardColor,
    this.foreground = textPrimary,
    this.showShadow = true,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final Color background;
  final Color foreground;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final hitSize = size < appCircleButtonTapSize
        ? appCircleButtonTapSize
        : size;
    final button = Material(
      color: background,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: size * 0.58, color: foreground),
        ),
      ),
    );
    final decorated = showShadow
        ? DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: size <= appCircleButtonSize ? 12 : 18,
                  offset: size <= appCircleButtonSize
                      ? const Offset(0, 5)
                      : const Offset(0, 7),
                ),
              ],
            ),
            child: button,
          )
        : button;
    final hitTarget = SizedBox(
      width: hitSize,
      height: hitSize,
      child: Center(child: decorated),
    );
    if (tooltip == null) {
      return hitTarget;
    }
    return Tooltip(message: tooltip!, child: hitTarget);
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    required this.onMenu,
    this.action,
    this.showMenu = true,
  });

  final String title;
  final VoidCallback onMenu;
  final Widget? action;
  final bool showMenu;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
      child: Row(
        children: [
          CircleIconButton(
            icon: showMenu ? Icons.menu_rounded : Icons.arrow_back_rounded,
            onTap: onMenu,
            tooltip: showMenu ? '打开菜单' : '返回',
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: textPrimary,
              ),
            ),
          ),
          SizedBox(
            width: appCircleButtonTapSize,
            height: appCircleButtonTapSize,
            child: action ?? const SizedBox(),
          ),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.ok,
    this.warning = false,
  });

  final String label;
  final bool ok;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final color = warning ? warningColor : (ok ? accentColor : textTertiary);
    final background = warning
        ? const Color(0xFFFFF4E4)
        : (ok ? softGreen : const Color(0xFFF1F3F6));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: ok || warning ? color : textSecondary,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class WarningCard extends StatelessWidget {
  const WarningCard({
    super.key,
    required this.title,
    required this.message,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6F2),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF5D8CF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Color(0xFFFFE9E0),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: Color(0xFFD86A45),
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF8F3F2D),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 14.5,
                    height: 1.5,
                    color: Color(0xFF9A5A49),
                  ),
                ),
                if (action != null) ...[const SizedBox(height: 10), action!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: const BoxDecoration(
                color: softGray,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: textTertiary),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: textSecondary,
                fontSize: 15,
                height: 1.5,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 22), action!],
          ],
        ),
      ),
    );
  }
}

class InfoLine extends StatelessWidget {
  const InfoLine({
    super.key,
    required this.label,
    required this.value,
    this.monospace = false,
  });

  final String label;
  final String value;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(color: textSecondary, fontSize: 15),
            ),
          ),
          Expanded(
            child: SelectableText(
              value.isEmpty ? '—' : value,
              style: TextStyle(
                fontSize: 15,
                height: 1.45,
                color: textPrimary,
                fontFamily: monospace ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SegmentedPill extends StatelessWidget {
  const SegmentedPill({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: softGray,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == index ? cardColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: i == index
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.045),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: i == index
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: i == index ? textPrimary : textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class QuickChip extends StatelessWidget {
  const QuickChip({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: appQuickChipHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: textPrimary),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WireframeBot extends StatelessWidget {
  const WireframeBot({super.key, this.size = 168});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _BotPainter()),
    );
  }
}

class _BotPainter extends CustomPainter {
  static const _ink = Color(0xFF2A2D33);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 200;
    canvas.save();
    canvas.scale(scale);

    final outline = Paint()
      ..color = _ink.withValues(alpha: 0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.45
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final grid = Paint()
      ..color = _ink.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.65;
    final fill = Paint()
      ..color = Colors.white.withValues(alpha: 0.72)
      ..style = PaintingStyle.fill;

    void mesh(Path path, Rect bounds) {
      canvas.save();
      canvas.clipPath(path);
      canvas.drawPath(path, fill);
      for (var x = bounds.left; x <= bounds.right; x += 8) {
        canvas.drawLine(Offset(x, bounds.top), Offset(x, bounds.bottom), grid);
      }
      for (var y = bounds.top; y <= bounds.bottom; y += 8) {
        canvas.drawLine(Offset(bounds.left, y), Offset(bounds.right, y), grid);
      }
      canvas.drawPath(path, outline);
      canvas.restore();
    }

    final headRect = const Rect.fromLTWH(56, 44, 88, 72);
    final head = Path()
      ..addRRect(RRect.fromRectAndRadius(headRect, const Radius.circular(28)));
    mesh(head, headRect);

    final leftEar = Path()
      ..moveTo(74, 48)
      ..lineTo(64, 25)
      ..quadraticBezierTo(63, 21, 68, 22)
      ..lineTo(90, 39)
      ..close();
    mesh(leftEar, const Rect.fromLTWH(60, 20, 32, 26));
    final rightEar = Path()
      ..moveTo(126, 48)
      ..lineTo(136, 25)
      ..quadraticBezierTo(137, 21, 132, 22)
      ..lineTo(110, 39)
      ..close();
    mesh(rightEar, const Rect.fromLTWH(108, 20, 32, 26));

    final leftPod = Path()
      ..addOval(Rect.fromCircle(center: const Offset(48, 82), radius: 17));
    mesh(leftPod, const Rect.fromLTWH(31, 65, 34, 34));
    final rightPod = Path()
      ..addOval(Rect.fromCircle(center: const Offset(152, 82), radius: 17));
    mesh(rightPod, const Rect.fromLTWH(135, 65, 34, 34));
    canvas.drawCircle(const Offset(48, 82), 8.5, outline);
    canvas.drawCircle(const Offset(152, 82), 8.5, outline);

    for (final x in [82.0, 102.0]) {
      final eye = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, 68, 16, 29),
            const Radius.circular(8),
          ),
        );
      mesh(eye, Rect.fromLTWH(x, 68, 16, 29));
      canvas.drawLine(Offset(x + 8, 75), Offset(x + 8, 90), outline);
    }
    canvas.drawLine(const Offset(92, 105), const Offset(108, 105), outline);

    canvas.drawLine(const Offset(100, 116), const Offset(100, 126), outline);
    final bodyRect = const Rect.fromLTWH(72, 126, 56, 43);
    final body = Path()
      ..addRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(18)));
    mesh(body, bodyRect);
    final chest = Path()
      ..addOval(Rect.fromCircle(center: const Offset(100, 147), radius: 8));
    mesh(chest, const Rect.fromLTWH(92, 139, 16, 16));
    canvas.drawLine(const Offset(96, 147), const Offset(104, 147), outline);

    final leftArm = Path()
      ..addOval(Rect.fromCircle(center: const Offset(59, 146), radius: 14));
    mesh(leftArm, const Rect.fromLTWH(45, 132, 28, 28));
    final rightArm = Path()
      ..addOval(Rect.fromCircle(center: const Offset(141, 146), radius: 14));
    mesh(rightArm, const Rect.fromLTWH(127, 132, 28, 28));
    canvas.drawLine(const Offset(73, 139), const Offset(63, 140), outline);
    canvas.drawLine(const Offset(127, 139), const Offset(137, 140), outline);

    final leftLeg = Path()
      ..addOval(Rect.fromCircle(center: const Offset(84, 177), radius: 13));
    mesh(leftLeg, const Rect.fromLTWH(71, 164, 26, 26));
    final rightLeg = Path()
      ..addOval(Rect.fromCircle(center: const Offset(116, 177), radius: 13));
    mesh(rightLeg, const Rect.fromLTWH(103, 164, 26, 26));
    canvas.drawLine(const Offset(88, 168), const Offset(82, 158), outline);
    canvas.drawLine(const Offset(112, 168), const Offset(118, 158), outline);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Future<void> showSecretDialog(
  BuildContext context, {
  required String title,
  required String name,
  required String secret,
  required bool insecure,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('密钥名称：$name', style: const TextStyle(color: textSecondary)),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F7FA),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: cardBorderColor),
              ),
              child: SelectableText(
                secret,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 15,
                  height: 1.45,
                  color: textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              '完整密钥只显示这一次，关闭后无法再次查看。请立即复制并妥善保存。',
              style: TextStyle(color: Color(0xFFB57322), fontSize: 14.5),
            ),
            if (insecure) ...[
              const SizedBox(height: 10),
              const Text(
                '当前为 HTTP 明文连接，密钥在传输途中可能被截获。',
                style: TextStyle(color: dangerColor, fontSize: 14.5),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: secret));
            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('密钥已复制')));
            }
          },
          icon: const Icon(Icons.copy_rounded),
          label: const Text('复制密钥'),
        ),
      ],
    ),
  );
}

void showMessage(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: error ? const Color(0xFF8F3F3F) : null,
    ),
  );
}

double softRadius(double value) => math.min(value, 30);
