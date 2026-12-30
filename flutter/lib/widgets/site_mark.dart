import 'package:flutter/widgets.dart';

import '../content/mark.dart';
import '../design/tokens.dart';

/// The mark of the site, see content/mark.dart, in one solid colour.
class SiteMark extends StatelessWidget {
  const SiteMark({required this.color, this.size = markSize, super.key});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _MarkPainter(color));
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color);

  final Color color;

  static final Path _path = _draw();

  static Path _draw() {
    final path = Path();
    for (final (kind, at) in markOutline) {
      switch (kind) {
        case 'M':
          path.moveTo(at[0], at[1]);
        case 'L':
          path.lineTo(at[0], at[1]);
        case 'A':
          path.arcToPoint(
            Offset(at[2], at[3]),
            radius: Radius.circular(at[0]),
            clockwise: at[1] == 1,
          );
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / markSize)
      ..drawPath(_path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color;
}

/// The line that shows the scroll: the light blue on a deep ground and the dark blue on a bright one,
/// so it can be told from every ground.
extension BarLight on SiteColors {
  Color get lit => isDark ? SiteColors.popFill : SiteColors.popInk;
}
