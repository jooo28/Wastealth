import 'package:flutter/material.dart';

import '../constants/app_appearance.dart';

/// FruiTex-inspired receipt cards emerging from a parcel. Presentation only:
/// the order screen decides whether its confirmed data is empty.
class OrderEmptyState extends StatefulWidget {
  const OrderEmptyState({
    super.key,
    required this.selling,
    this.filtered = false,
  });

  final bool selling;
  final bool filtered;

  @override
  State<OrderEmptyState> createState() => _OrderEmptyStateState();
}

class _OrderEmptyStateState extends State<OrderEmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.stop();
      _entrance.value = 1;
    } else if (_entrance.value == 0 && !_entrance.isAnimating) {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  double _stage(double start, double end) {
    // Match the reference's 1080 ms text entrance within its 2200 ms artwork.
    final assembly = _entrance.value * 2200 / 1080;
    return Curves.easeOutCubic.transform(
      ((assembly - start) / (end - start)).clamp(0.0, 1.0).toDouble(),
    );
  }

  Widget _reveal(Widget child, double progress) => Opacity(
    opacity: progress,
    child: Transform.translate(
      offset: Offset(0, 12 * (1 - progress)),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    // Resolve from the active inherited theme, not a cached/global color.
    Color c(int token) => AppAppearance.color(token, dark: dark);
    final title = widget.filtered
        ? (bn ? 'এই অবস্থায় কোনো অর্ডার নেই।' : 'No orders in this status.')
        : widget.selling
            ? (bn ? 'এখনো কোনো বিক্রয় নেই' : 'No sales yet')
            : (bn ? 'এখনো কোনো কেনাকাটা নেই' : 'No purchases yet');
    final message = widget.filtered
        ? (bn ? 'অন্য অবস্থা নির্বাচন করে দেখুন।' : 'Try another order status.')
        : widget.selling
            ? (bn
                ? 'আপনার উপকরণের জন্য ক্রেতাদের অর্ডার এখানে দেখাবে।'
                : 'Orders buyers place for your materials will appear here.')
            : (bn
                ? 'মার্কেটপ্লেসে দেওয়া আপনার অর্ডারগুলো এখানে দেখাবে।'
                : 'Orders you place from the marketplace will appear here.');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: AnimatedBuilder(
        animation: _entrance,
        builder: (context, child) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: 210,
                  height: 166,
                  // The illustration owns no opaque background. The actual
                  // parent surface must show through every unpainted pixel.
                  child: RepaintBoundary(
                    key: const ValueKey('order-empty-artwork-layer'),
                    child: CustomPaint(
                      key: const ValueKey('order-empty-illustration'),
                      painter: OrderEmptyIllustrationPainter(
                        progress: Curves.easeInOutCubic.transform(_entrance.value),
                        ink: c(0xFF343A2B),
                        paper: c(0xFFF8F2E8),
                        tint: c(0xFFE5D4BC),
                        body: c(0xFFE5D4BC),
                        flap: c(0xFFE7DCCB),
                        edge: c(0xFF596047),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _reveal(
              Text(title, textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface,
                )),
              _stage(.40, .70),
            ),
            const SizedBox(height: 8),
            _reveal(
              Text(message, textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c(0xFF777468), height: 1.5,
                )),
              _stage(.52, .82),
            ),
          ],
        ),
      ),
    );
  }
}

/// Same three receipt cards, stagger, overshoot and parcel geometry as the
/// supplied FruiTex order illustration, with semantic Moya/Obsidian colors.
class OrderEmptyIllustrationPainter extends CustomPainter {
  const OrderEmptyIllustrationPainter({
    required this.progress,
    required this.ink,
    required this.paper,
    required this.tint,
    required this.body,
    required this.flap,
    required this.edge,
  });

  final double progress;
  final Color ink, paper, tint, body, flap, edge;

  @override
  void paint(Canvas canvas, Size size) {
    // Paint only the artwork. Never clear or fill the canvas with a color:
    // it must composite over the live Moya/Obsidian page or card.
    canvas.save();
    canvas.scale(size.width / 210, size.height / 166);
    const center = Offset(105, 166 * .62);
    canvas.drawOval(
      Rect.fromCenter(center: center + const Offset(0, 45),
        width: 128 * progress, height: 13),
      Paint()..color = edge.withValues(alpha: .10),
    );
    for (var i = 0; i < 3; i++) {
      final t = ((progress - i * .13) / .70).clamp(0.0, 1.0).toDouble();
      if (t <= 0) {
        continue;
      }
      final p = Curves.easeOutBack.transform(t);
      canvas.save();
      canvas.translate(center.dx + (i - 1) * 45 * p,
        center.dy - 45 * p - (i == 1 ? 12 : 0));
      canvas.rotate((i - 1) * .16 * p);
      canvas.scale(.65 + .35 * p);
      final card = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-25, -30, 50, 60), const Radius.circular(9));
      canvas.drawRRect(card, Paint()..color = Color.lerp(paper, tint, i / 4)!.withValues(alpha: t));
      canvas.drawRRect(card, Paint()
        ..color = edge.withValues(alpha: .45 * t)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1);
      const icon = Icons.receipt_long_outlined;
      final text = TextPainter(
        text: TextSpan(text: String.fromCharCode(icon.codePoint),
          style: TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage,
            fontSize: 26, color: ink.withValues(alpha: t))),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
      text.dispose();
      canvas.restore();
    }
    final box = Path()..moveTo(center.dx - 55, center.dy - 5)
      ..lineTo(center.dx, center.dy + 6)..lineTo(center.dx + 55, center.dy - 5)
      ..lineTo(center.dx + 49, center.dy + 39)..lineTo(center.dx, center.dy + 49)
      ..lineTo(center.dx - 49, center.dy + 39)..close();
    canvas.drawPath(box, Paint()..color = body);
    final outline = Paint()..color = edge.withValues(alpha: .65)
      ..style = PaintingStyle.stroke..strokeWidth = 1.5;
    canvas.drawPath(box, outline);
    canvas.drawLine(center + const Offset(0, 6), center + const Offset(0, 49), outline);
    for (final side in [-1.0, 1.0]) {
      final lid = Path()..moveTo(center.dx, center.dy + 6)
        ..lineTo(center.dx + side * 55, center.dy - 5)
        ..lineTo(center.dx + side * (65 + progress * 8), center.dy - 18)
        ..lineTo(center.dx + side * 15, center.dy - 8)..close();
      canvas.drawPath(lid, Paint()..color = flap);
      canvas.drawPath(lid, outline);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant OrderEmptyIllustrationPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.ink != ink ||
      oldDelegate.paper != paper || oldDelegate.tint != tint ||
      oldDelegate.body != body || oldDelegate.flap != flap ||
      oldDelegate.edge != edge;
}
