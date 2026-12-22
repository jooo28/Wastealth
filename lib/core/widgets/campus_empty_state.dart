import 'package:flutter/material.dart';

/// One-shot parcel entrance inspired by FruiTex. No network work or repeating
/// ticker. The caller must distinguish empty confirmed data from loading/error.
class CampusEmptyState extends StatelessWidget {
  const CampusEmptyState({super.key, required this.titleEn,
    required this.titleBn, this.icon = Icons.inventory_2_outlined,
    this.compact = false});

  final String titleEn, titleBn;
  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 14 : 26),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ExcludeSemantics(child: TweenAnimationBuilder<double>(
          tween: Tween(begin: reduceMotion ? 1.0 : 0.0, end: 1.0),
          duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 850),
          curve: Curves.easeOutCubic,
          builder: (context, progress, child) => SizedBox(
            width: compact ? 104 : 156, height: compact ? 86 : 128,
            child: CustomPaint(painter: _ParcelPainter(progress: reduceMotion ? 1 : progress,
              ink: scheme.primary, panel: scheme.surfaceContainerHighest,
              outline: scheme.outlineVariant), child: Align(
                alignment: Alignment.topCenter,
                child: Transform.translate(
                  offset: Offset(0, reduceMotion ? 0 : (1 - progress) * 22),
                  child: Opacity(opacity: reduceMotion ? 1 : progress,
                    child: Container(
                      width: compact ? 44 : 60, height: compact ? 44 : 60,
                      decoration: BoxDecoration(color: scheme.surface,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: scheme.outlineVariant)),
                      child: Icon(icon, color: scheme.primary, size: compact ? 25 : 34),
                    )),
                ),
              )),
          ),
        )),
        const SizedBox(height: 10),
        Text(bn ? titleBn : titleEn, textAlign: TextAlign.center,
          style: (compact ? theme.textTheme.titleSmall : theme.textTheme.titleMedium)
              ?.copyWith(color: scheme.onSurface)),
      ]),
    );
  }
}

class _ParcelPainter extends CustomPainter {
  const _ParcelPainter({required this.progress, required this.ink,
    required this.panel, required this.outline});
  final double progress;
  final Color ink, panel, outline;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 156, size.height / 128);
    final fill = Paint()..color = panel;
    final stroke = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawOval(const Rect.fromLTWH(28, 112, 100, 10), Paint()..color = ink.withValues(alpha: .10));
    final box = RRect.fromRectAndRadius(const Rect.fromLTWH(34, 65, 88, 49), const Radius.circular(9));
    canvas.drawRRect(box, fill);
    canvas.drawRRect(box, stroke);
    final left = Path()..moveTo(34, 65)..lineTo(17 + 17 * (1 - progress), 48 + 17 * (1 - progress))..lineTo(60, 48)..lineTo(78, 65)..close();
    final right = Path()..moveTo(78, 65)..lineTo(96, 48)..lineTo(139 - 17 * (1 - progress), 48 + 17 * (1 - progress))..lineTo(122, 65)..close();
    for (final flap in [left, right]) {
      canvas.drawPath(flap, fill);
      canvas.drawPath(flap, stroke);
    }
    canvas.drawLine(const Offset(78, 65), const Offset(78, 114), stroke);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(63, 83, 30, 6), const Radius.circular(3)), Paint()..color = ink.withValues(alpha: .55));
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _ParcelPainter oldDelegate) =>
      progress != oldDelegate.progress || ink != oldDelegate.ink ||
      panel != oldDelegate.panel || outline != oldDelegate.outline;
}
