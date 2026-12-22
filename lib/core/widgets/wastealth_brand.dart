import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'wastealth_crest_data.dart';

/// Shared identity, with the same crest geometry in the launcher and both themes.
class WastealthBrandMark extends StatelessWidget {
  const WastealthBrandMark({super.key, required this.size,
    this.decorative = true});

  final double size;
  final bool decorative;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      dark ? 'assets/images/wastealth_splash_logo_dark.png'
          : 'assets/images/wastealth_splash_logo.png',
      width: size, height: size, fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      excludeFromSemantics: decorative, semanticLabel: 'Wastealth',
    );
  }
}

/// Only absolute M/L/C/H/V/Z are used by the supplied crest and wordmark.
/// M's extra coordinate pairs become L, as specified by SVG path syntax.
Path _parsePath(String data) {
  final tokens = RegExp(r'[MLCHVZ]|[-+]?(?:\d*\.\d+|\d+\.?\d*)')
      .allMatches(data).map((match) => match.group(0)!).toList();
  final path = Path()..fillType = PathFillType.evenOdd;
  var index = 0;
  var command = '';
  var x = 0.0, y = 0.0, startX = 0.0, startY = 0.0;
  double number() => double.parse(tokens[index++]);
  while (index < tokens.length) {
    if ('MLCHVZ'.contains(tokens[index])) {
      command = tokens[index++];
    }
    switch (command) {
      case 'M':
        x = number(); y = number();
        path.moveTo(x, y); startX = x; startY = y;
        command = 'L';
        break;
      case 'L':
        x = number(); y = number(); path.lineTo(x, y);
        break;
      case 'H':
        x = number(); path.lineTo(x, y);
        break;
      case 'V':
        y = number(); path.lineTo(x, y);
        break;
      case 'C':
        final x1 = number(), y1 = number(), x2 = number(), y2 = number();
        x = number(); y = number(); path.cubicTo(x1, y1, x2, y2, x, y);
        break;
      case 'Z':
        path.close(); x = startX; y = startY; command = '';
        break;
      default:
        throw const FormatException('Unsupported crest path command');
    }
  }
  return path;
}

class _Strand {
  _Strand(String route, String guide)
      : face = _parsePath(route), metrics = _parsePath(guide).computeMetrics().toList();
  final Path face;
  final List<ui.PathMetric> metrics;
  late final double length = metrics.fold(0.0, (sum, m) => sum + m.length);
}

final _strands = List.generate(crestRoutes.length,
    (i) => _Strand(crestRoutes[i], crestGuides[i]));
final _wordmark = _parsePath(crestWordmark);

/// Timeline: draw for 3050 ms (same as the HTML crest), reveal the name,
/// reveal the translated slogan one word at a time, then briefly hold.
class WastealthBrandIntro extends StatelessWidget {
  const WastealthBrandIntro({super.key, required this.elapsed,
    required this.slogan, this.waiting = false});

  static const duration = Duration(milliseconds: 4700);
  final double elapsed;
  final String slogan;
  final bool waiting;

  static double _stage(double value, double start, double end) =>
      Curves.easeInOutCubic.transform(((value - start) / (end - start))
          .clamp(0.0, 1.0).toDouble());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final words = slogan.split(RegExp(r'\s+'));
    final reveal = _stage(elapsed, 3050, 3500);
    return LayoutBuilder(builder: (context, bounds) {
      final width = math.min(264.0, bounds.maxWidth * .82);
      return Column(mainAxisSize: MainAxisSize.min, children: [
        RepaintBoundary(child: Semantics(label: 'Wastealth', image: true,
          child: SizedBox.square(dimension: width,
            child: CustomPaint(key: const ValueKey('thread-crest'),
              painter: _ThreadCrestPainter(
                (elapsed / 3050).clamp(0.0, 1.0).toDouble(), dark))))),
        const SizedBox(height: 15),
        Opacity(opacity: reveal,
          child: Transform.translate(offset: Offset(0, 6 * (1 - reveal)),
            child: SizedBox(width: width * .84, height: width * .16,
              child: CustomPaint(key: const ValueKey('thread-wordmark'),
                painter: _WordmarkPainter(theme.colorScheme.onSurface))))),
        const SizedBox(height: 12),
        Semantics(label: slogan, excludeSemantics: true,
          child: Wrap(alignment: WrapAlignment.center,
            spacing: 5, runSpacing: 3, children: [
              for (var i = 0; i < words.length; i++)
                Opacity(key: ValueKey('splash-slogan-word-$i'),
                  opacity: _stage(elapsed,
                    3500 + i * (700 / words.length),
                    3500 + (i + 1) * (700 / words.length)),
                  child: Text(words[i], style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant))),
            ])),
        const SizedBox(height: 32),
        SizedBox(height: 22, width: 22,
          child: waiting ? const CircularProgressIndicator(strokeWidth: 2) : null),
      ]);
    });
  }
}

class _ThreadCrestPainter extends CustomPainter {
  const _ThreadCrestPainter(this.progress, this.dark);
  final double progress;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 100;
    canvas.save();
    canvas.translate((size.width - 100 * scale) / 2,
        (size.height - 100 * scale) / 2);
    canvas.scale(scale);
    final colors = dark ? crestDarkColors : crestLightColors;
    final total = crestWeights.fold(0.0, (sum, w) => sum + w);
    var start = 0.0;
    Offset? tip;
    for (var i = 0; i < _strands.length; i++) {
      final strand = _strands[i];
      final p = ((progress * total - start) / crestWeights[i])
          .clamp(0.0, 1.0).toDouble();
      start += crestWeights[i];
      if (p == 0) continue;
      final a = Color(colors[i][0]), b = Color(colors[i][1]);
      final settle = ((p - .72) / .28).clamp(0.0, 1.0).toDouble();
      ui.Shader gradient(double alpha) => ui.Gradient.linear(
        const Offset(8, 84), const Offset(90, 13),
        [a, b, a, b, a].map((c) => c.withValues(alpha: alpha)).toList(),
        const [0, .39, .69, .86, 1]);
      if (settle > 0) {
        canvas.drawPath(strand.face, Paint()..shader = gradient(settle));
      }
      if (p < 1) {
        // The actual thread follows the supplied guide contours and is clipped
        // to the face, as in the HTML. No rectangular image/background layer.
        canvas.save();
        canvas.clipPath(strand.face);
        final thread = Paint()..shader = gradient(1 - settle)
          ..style = PaintingStyle.stroke..strokeWidth = crestWidths[i]
          ..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
        var remaining = p * strand.length;
        for (final metric in strand.metrics) {
          if (remaining <= 0) break;
          final distance = math.min(remaining, metric.length);
          canvas.drawPath(metric.extractPath(0, distance), thread);
          if (distance < metric.length) {
            tip = metric.getTangentForOffset(distance)?.position;
          }
          remaining -= distance;
        }
        canvas.restore();
      }
    }
    if (tip != null && progress < 1) {
      canvas.drawCircle(tip, 1.15, Paint()..color =
        Color(dark ? 0xFFE6C58B : 0xFF596047).withValues(alpha: .85));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ThreadCrestPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.dark != dark;
}

class _WordmarkPainter extends CustomPainter {
  const _WordmarkPainter(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = _wordmark.getBounds();
    final scale = math.min(size.width / bounds.width, size.height / bounds.height);
    canvas.save();
    canvas.translate((size.width - bounds.width * scale) / 2,
      (size.height - bounds.height * scale) / 2);
    canvas.scale(scale);
    canvas.translate(-bounds.left, -bounds.top);
    canvas.drawPath(_wordmark, Paint()..color = ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WordmarkPainter oldDelegate) => oldDelegate.ink != ink;
}
