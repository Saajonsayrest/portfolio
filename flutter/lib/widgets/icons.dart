import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

enum SiteIconKind {
  menu,
  close,
  chevronDown,
  arrowRight,
  arrowUpRight,
  plus,
  search,

  // The four pages in the bar at the bottom of a phone.
  work,
  services,
  about,
  cv,
}

/// Small line icons drawn in code, so no icon font is bundled and no glyph can be missing.
class SiteIcon extends StatelessWidget {
  const SiteIcon(
    this.kind, {
    this.size = 24,
    this.color,
    this.strokeWidth = 1.75,
    this.filled = false,
    super.key,
  });

  final SiteIconKind kind;
  final double size;
  final Color? color;
  final double strokeWidth;

  /// The solid version, for the page that is open. Only the four page icons have one.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _IconPainter(
          kind,
          color ?? context.colors.text,
          strokeWidth,
          filled,
        ),
      ),
    );
  }
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.kind, this.color, this.strokeWidth, this.filled);

  final SiteIconKind kind;
  final Color color;
  final double strokeWidth;
  final bool filled;

  /// A wrench that leans to the right: a round handle, and a head with an open mouth.
  static Path _wrench() {
    final handle = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-2.6, 0, 2.6, 14.5),
          const Radius.circular(2.6),
        ),
      );
    final head = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: 5.9));
    final mouth = Path()..addRect(const Rect.fromLTRB(-2.1, -8, 2.1, -0.6));
    final upright = Path.combine(
      PathOperation.difference,
      Path.combine(PathOperation.union, head, handle),
      mouth,
    );
    return upright.transform(
      (Matrix4.translationValues(15.1, 8.9, 0)..rotateZ(math.pi / 4)).storage,
    );
  }

  /// Draws [shape], given in the 24 by 24 grid, as a line or as a solid.
  void _draw(Canvas canvas, Paint line, double u, Path shape) {
    final scaled = shape.transform(Matrix4.diagonal3Values(u, u, 1).storage);
    if (filled) {
      canvas.drawPath(scaled, Paint()..color = color);
    }
    canvas.drawPath(scaled, line);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * u
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset p(double x, double y) => Offset(x * u, y * u);

    switch (kind) {
      case SiteIconKind.menu:
        canvas.drawLine(p(4, 9), p(20, 9), paint);
        canvas.drawLine(p(4, 15), p(20, 15), paint);
      case SiteIconKind.close:
        canvas.drawLine(p(6, 6), p(18, 18), paint);
        canvas.drawLine(p(18, 6), p(6, 18), paint);
      case SiteIconKind.chevronDown:
        canvas.drawPath(
          Path()
            ..moveTo(6 * u, 9.5 * u)
            ..lineTo(12 * u, 15.5 * u)
            ..lineTo(18 * u, 9.5 * u),
          paint,
        );
      case SiteIconKind.arrowRight:
        canvas.drawLine(p(5, 12), p(19, 12), paint);
        canvas.drawPath(
          Path()
            ..moveTo(13 * u, 6 * u)
            ..lineTo(19 * u, 12 * u)
            ..lineTo(13 * u, 18 * u),
          paint,
        );
      case SiteIconKind.arrowUpRight:
        canvas.drawLine(p(7, 17), p(17, 7), paint);
        canvas.drawPath(
          Path()
            ..moveTo(8.5 * u, 7 * u)
            ..lineTo(17 * u, 7 * u)
            ..lineTo(17 * u, 15.5 * u),
          paint,
        );
      case SiteIconKind.plus:
        canvas.drawLine(p(5, 12), p(19, 12), paint);
        canvas.drawLine(p(12, 5), p(12, 19), paint);
      case SiteIconKind.search:
        canvas.drawCircle(p(10.5, 10.5), 6 * u, paint);
        canvas.drawLine(p(15, 15), p(20, 20), paint);
      case SiteIconKind.work:
        // Four app icons, the way they stand on a phone.
        for (final corner in const <Offset>[
          Offset(3.5, 3.5),
          Offset(13.5, 3.5),
          Offset(3.5, 13.5),
          Offset(13.5, 13.5),
        ]) {
          _draw(
            canvas,
            paint,
            u,
            Path()..addRRect(
              RRect.fromRectAndRadius(
                corner & const Size(7, 7),
                const Radius.circular(2.4),
              ),
            ),
          );
        }
      case SiteIconKind.services:
        _draw(canvas, paint, u, _wrench());
      case SiteIconKind.about:
        _draw(
          canvas,
          paint,
          u,
          Path()..addOval(
            Rect.fromCircle(center: const Offset(12, 7.6), radius: 4.1),
          ),
        );
        _draw(
          canvas,
          paint,
          u,
          Path()
            ..moveTo(4.4, 20.4)
            ..cubicTo(4.4, 16.6, 7.6, 14.9, 12, 14.9)
            ..cubicTo(16.4, 14.9, 19.6, 16.6, 19.6, 20.4)
            ..close(),
        );
      case SiteIconKind.cv:
        final page = Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTRB(4.8, 3.2, 19.2, 20.8),
              const Radius.circular(3.4),
            ),
          );
        if (filled) {
          // The lines of writing are holes, so they show whatever the icon stands on.
          var solid = page;
          for (final (y, right) in const <(double, double)>[
            (8.6, 15.4),
            (12.4, 15.4),
            (16.2, 12.6),
          ]) {
            solid = Path.combine(
              PathOperation.difference,
              solid,
              Path()..addRRect(
                RRect.fromRectAndRadius(
                  Rect.fromLTRB(8.6, y - 0.95, right, y + 0.95),
                  const Radius.circular(0.95),
                ),
              ),
            );
          }
          final scale = Matrix4.diagonal3Values(u, u, 1).storage;
          canvas.drawPath(solid.transform(scale), Paint()..color = color);
          canvas.drawPath(page.transform(scale), paint);
        } else {
          _draw(canvas, paint, u, page);
          canvas.drawLine(p(9, 8.6), p(15, 8.6), paint);
          canvas.drawLine(p(9, 12.4), p(15, 12.4), paint);
          canvas.drawLine(p(9, 16.2), p(12.2, 16.2), paint);
        }
    }
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.kind != kind ||
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.filled != filled;
}
