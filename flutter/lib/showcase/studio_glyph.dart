import 'dart:math' as math;

import 'package:flutter/widgets.dart';

enum GlyphKind {
  play,
  pause,
  backspace,
  check,
  chevronDown,
  watch,
  pay,
  chat,
  bell,
  home,
  search,
  person,
  arrow,
  renew,

  // The marks of the four demo brands.
  orbit,
  fern,
  ember,
  tide,
}

/// The small icons inside the phone, drawn with paths so no icon font is loaded.
/// Hidden from screen readers: the control around an icon carries the label.
class StudioGlyph extends StatelessWidget {
  const StudioGlyph(
    this.kind, {
    required this.color,
    this.size = 24,
    super.key,
  });

  final GlyphKind kind;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _GlyphPainter(kind, color),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.kind, this.color);

  final GlyphKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      paintGlyph(canvas, Offset.zero & size, kind, color);

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}

/// Draws [kind] into the square [box]. Also used by the painters of the scenes.
void paintGlyph(Canvas canvas, Rect box, GlyphKind kind, Color color) {
  final s = box.width;
  Offset p(double x, double y) => box.topLeft + Offset(x * s, y * s);
  RRect rounded(double l, double t, double r, double b, double radius) =>
      RRect.fromRectAndRadius(
        Rect.fromPoints(p(l, t), p(r, b)),
        Radius.circular(radius * s),
      );

  final fill = Paint()..color = color;
  final stroke = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.095
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  Path line(List<Offset> points) => Path()..addPolygon(points, false);

  switch (kind) {
    case GlyphKind.play:
      final triangle = Path()
        ..addPolygon(<Offset>[
          p(0.34, 0.24),
          p(0.78, 0.5),
          p(0.34, 0.76),
        ], true);
      canvas
        ..drawPath(triangle, fill)
        // The same shape with a round line on top gives it round corners.
        ..drawPath(triangle, stroke..strokeWidth = s * 0.14);
    case GlyphKind.pause:
      canvas
        ..drawRRect(rounded(0.24, 0.18, 0.42, 0.82, 0.09), fill)
        ..drawRRect(rounded(0.58, 0.18, 0.76, 0.82, 0.09), fill);
    case GlyphKind.backspace:
      canvas
        ..drawPath(
          line(<Offset>[
            p(0.12, 0.5),
            p(0.34, 0.25),
            p(0.86, 0.25),
            p(0.86, 0.75),
            p(0.34, 0.75),
          ])..close(),
          stroke,
        )
        ..drawLine(p(0.5, 0.41), p(0.68, 0.59), stroke)
        ..drawLine(p(0.68, 0.41), p(0.5, 0.59), stroke);
    case GlyphKind.check:
      canvas.drawPath(
        line(<Offset>[p(0.2, 0.53), p(0.41, 0.73), p(0.8, 0.3)]),
        stroke..strokeWidth = s * 0.12,
      );
    case GlyphKind.chevronDown:
      canvas.drawPath(
        line(<Offset>[p(0.24, 0.38), p(0.5, 0.63), p(0.76, 0.38)]),
        stroke,
      );
    case GlyphKind.watch:
      canvas
        ..drawRRect(rounded(0.1, 0.2, 0.9, 0.8, 0.2), stroke)
        ..drawPath(
          Path()..addPolygon(<Offset>[
            p(0.43, 0.37),
            p(0.64, 0.5),
            p(0.43, 0.63),
          ], true),
          fill,
        );
    case GlyphKind.pay:
      canvas
        ..drawRRect(rounded(0.1, 0.22, 0.9, 0.78, 0.17), stroke)
        ..drawLine(p(0.1, 0.42), p(0.9, 0.42), stroke)
        ..drawLine(p(0.28, 0.61), p(0.44, 0.61), stroke);
    case GlyphKind.chat:
      // A round speech bubble with its tail at the lower left, and two lines of text in it.
      canvas
        ..drawPath(
          Path()
            ..moveTo(p(0.2, 0.9).dx, p(0.2, 0.9).dy)
            ..lineTo(p(0.25, 0.73).dx, p(0.25, 0.73).dy)
            ..arcToPoint(
              p(0.44, 0.8),
              radius: Radius.elliptical(s * 0.4, s * 0.34),
              largeArc: true,
            )
            ..close(),
          stroke,
        )
        ..drawLine(p(0.36, 0.4), p(0.64, 0.4), stroke)
        ..drawLine(p(0.36, 0.56), p(0.54, 0.56), stroke);
    case GlyphKind.bell:
      canvas
        ..drawPath(
          Path()
            ..moveTo(p(0.14, 0.7).dx, p(0.14, 0.7).dy)
            ..cubicTo(
              p(0.26, 0.6).dx,
              p(0.26, 0.6).dy,
              p(0.24, 0.5).dx,
              p(0.24, 0.5).dy,
              p(0.24, 0.42).dx,
              p(0.24, 0.42).dy,
            )
            ..arcToPoint(p(0.76, 0.42), radius: Radius.circular(s * 0.26))
            ..cubicTo(
              p(0.76, 0.5).dx,
              p(0.76, 0.5).dy,
              p(0.74, 0.6).dx,
              p(0.74, 0.6).dy,
              p(0.86, 0.7).dx,
              p(0.86, 0.7).dy,
            )
            ..close(),
          stroke,
        )
        ..drawArc(
          Rect.fromCircle(center: p(0.5, 0.78), radius: s * 0.11),
          0.25,
          math.pi - 0.5,
          false,
          stroke,
        );
    case GlyphKind.home:
      canvas.drawPath(
        line(<Offset>[
          p(0.14, 0.48),
          p(0.5, 0.16),
          p(0.86, 0.48),
          p(0.78, 0.48),
          p(0.78, 0.84),
          p(0.22, 0.84),
          p(0.22, 0.48),
        ])..close(),
        stroke,
      );
    case GlyphKind.search:
      canvas
        ..drawCircle(p(0.44, 0.44), s * 0.27, stroke)
        ..drawLine(p(0.64, 0.64), p(0.84, 0.84), stroke);
    case GlyphKind.person:
      canvas
        ..drawCircle(p(0.5, 0.33), s * 0.17, stroke)
        ..drawArc(
          Rect.fromLTRB(
            p(0.18, 0).dx,
            p(0, 0.6).dy,
            p(0.82, 0).dx,
            p(0, 1.12).dy,
          ),
          math.pi,
          math.pi,
          false,
          stroke,
        );
    case GlyphKind.arrow:
      canvas
        ..drawLine(p(0.14, 0.5), p(0.84, 0.5), stroke)
        ..drawPath(
          line(<Offset>[p(0.58, 0.24), p(0.84, 0.5), p(0.58, 0.76)]),
          stroke,
        );
    case GlyphKind.renew:
      // Two arrows that run after each other in a circle.
      for (final turn in const <double>[0, math.pi]) {
        canvas
          ..save()
          ..translate(p(0.5, 0.5).dx, p(0.5, 0.5).dy)
          ..rotate(turn)
          ..drawArc(
            Rect.fromCircle(center: Offset.zero, radius: s * 0.34),
            -math.pi * 0.96,
            math.pi * 0.8,
            false,
            stroke,
          )
          ..drawPath(
            Path()
              ..moveTo(s * 0.33, -s * 0.38)
              ..lineTo(s * 0.32, -s * 0.12)
              ..lineTo(s * 0.07, -s * 0.16),
            stroke,
          )
          ..restore();
      }
    case GlyphKind.orbit:
      canvas
        ..drawCircle(p(0.5, 0.5), s * 0.17, fill)
        ..drawArc(
          Rect.fromCircle(center: p(0.5, 0.5), radius: s * 0.38),
          -0.35,
          math.pi * 1.62,
          false,
          stroke,
        )
        ..drawCircle(p(0.81, 0.21), s * 0.09, fill);
    case GlyphKind.fern:
      // One leaf on a stem, with its middle line left open.
      final leaf = Path()
        ..moveTo(p(0.24, 0.74).dx, p(0.24, 0.74).dy)
        ..cubicTo(
          p(0.08, 0.34).dx,
          p(0.08, 0.34).dy,
          p(0.42, 0.1).dx,
          p(0.42, 0.1).dy,
          p(0.88, 0.12).dx,
          p(0.88, 0.12).dy,
        )
        ..cubicTo(
          p(0.9, 0.58).dx,
          p(0.9, 0.58).dy,
          p(0.66, 0.92).dx,
          p(0.66, 0.92).dy,
          p(0.24, 0.74).dx,
          p(0.24, 0.74).dy,
        )
        ..close();
      final vein = Path()
        ..moveTo(p(0.2, 0.78).dx, p(0.2, 0.78).dy)
        ..lineTo(p(0.27, 0.8).dx, p(0.27, 0.8).dy)
        ..lineTo(p(0.7, 0.32).dx, p(0.7, 0.32).dy)
        ..close();
      canvas
        ..drawPath(Path.combine(PathOperation.difference, leaf, vein), fill)
        ..drawLine(p(0.12, 0.88), p(0.23, 0.76), stroke);
    case GlyphKind.ember:
      final flame = Path()
        ..moveTo(p(0.54, 0.06).dx, p(0.54, 0.06).dy)
        ..cubicTo(
          p(0.6, 0.32).dx,
          p(0.6, 0.32).dy,
          p(0.86, 0.42).dx,
          p(0.86, 0.42).dy,
          p(0.82, 0.66).dx,
          p(0.82, 0.66).dy,
        )
        ..cubicTo(
          p(0.78, 0.86).dx,
          p(0.78, 0.86).dy,
          p(0.64, 0.94).dx,
          p(0.64, 0.94).dy,
          p(0.5, 0.94).dx,
          p(0.5, 0.94).dy,
        )
        ..cubicTo(
          p(0.3, 0.94).dx,
          p(0.3, 0.94).dy,
          p(0.18, 0.8).dx,
          p(0.18, 0.8).dy,
          p(0.18, 0.62).dx,
          p(0.18, 0.62).dy,
        )
        ..cubicTo(
          p(0.18, 0.48).dx,
          p(0.18, 0.48).dy,
          p(0.26, 0.4).dx,
          p(0.26, 0.4).dy,
          p(0.33, 0.34).dx,
          p(0.33, 0.34).dy,
        )
        ..cubicTo(
          p(0.34, 0.46).dx,
          p(0.34, 0.46).dy,
          p(0.38, 0.5).dx,
          p(0.38, 0.5).dy,
          p(0.43, 0.5).dx,
          p(0.43, 0.5).dy,
        )
        ..cubicTo(
          p(0.52, 0.4).dx,
          p(0.52, 0.4).dy,
          p(0.44, 0.22).dx,
          p(0.44, 0.22).dy,
          p(0.54, 0.06).dx,
          p(0.54, 0.06).dy,
        )
        ..close();
      canvas.drawPath(flame, fill);
    case GlyphKind.tide:
      for (final (y, from, to) in const <(double, double, double)>[
        (0.32, 0.2, 0.8),
        (0.52, 0.1, 0.9),
        (0.72, 0.2, 0.8),
      ]) {
        final wave = Path()..moveTo(p(from, y).dx, p(from, y).dy);
        const steps = 16;
        for (var i = 1; i <= steps; i++) {
          final x = from + (to - from) * i / steps;
          final at = p(x, y - 0.06 * math.sin((x - 0.1) / 0.8 * math.pi * 4));
          wave.lineTo(at.dx, at.dy);
        }
        canvas.drawPath(wave, stroke);
      }
  }
}

/// Four bars of signal. [strength] from 0 to 1 says how many are full.
class SignalPainter extends CustomPainter {
  const SignalPainter({required this.color, required this.strength});

  final Color color;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    const bars = 4;
    final gap = size.width * 0.12;
    final width = (size.width - gap * (bars - 1)) / bars;
    for (var i = 0; i < bars; i++) {
      final height = size.height * (0.34 + 0.22 * i);
      final full = (strength * bars - i).clamp(0.0, 1.0).toDouble();
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(i * (width + gap), size.height - height, width, height),
          Radius.circular(width / 2),
        ),
        Paint()..color = color.withValues(alpha: 0.22 + 0.78 * full),
      );
    }
  }

  @override
  bool shouldRepaint(SignalPainter oldDelegate) =>
      oldDelegate.strength != strength || oldDelegate.color != color;
}

/// A fingerprint: five nested ridges, drawn from the middle out as [progress] goes from 0 to 1.
/// The ones not reached yet stay pale.
class FingerprintPainter extends CustomPainter {
  const FingerprintPainter({required this.color, required this.progress});

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final middle = size.center(Offset.zero);
    const ridges = 5;
    Paint pen(double alpha) => Paint()
      ..color = color.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.052
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < ridges; i++) {
      final rx = s * (0.07 + i * 0.088);
      final ry = s * (0.1 + i * 0.09);
      final top = middle.translate(0, -s * 0.04);
      final oval = Rect.fromCenter(center: top, width: rx * 2, height: ry * 2);
      // An arch over the top, with two legs that end a little higher on every second ridge.
      final leg = s * (i.isEven ? 0.2 : 0.12) + s * 0.03 * (ridges - i);
      final ridge = Path()
        ..moveTo(oval.left, top.dy + leg)
        ..lineTo(oval.left, top.dy)
        ..arcTo(oval, math.pi, math.pi, false)
        ..lineTo(oval.right, top.dy + leg * (i.isEven ? 0.55 : 1.1));
      canvas.drawPath(ridge, pen(0.24));
      final local = (progress * (ridges + 1) - i).clamp(0.0, 1.0).toDouble();
      if (local > 0) {
        for (final metric in ridge.computeMetrics()) {
          canvas.drawPath(metric.extractPath(0, metric.length * local), pen(1));
        }
      }
    }
  }

  @override
  bool shouldRepaint(FingerprintPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
