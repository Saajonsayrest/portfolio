import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'breakpoints.dart';
import 'typography.dart';

/// The name of a project as a title. Its words never break: when the longest one does not fit at the
/// visitor's text size, the whole name gets smaller until it does.
class ProjectName extends StatelessWidget {
  const ProjectName(this.name, {required this.style, super.key});

  final String name;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Text(
      name,
      style: fitName(
        name,
        style,
        MediaQuery.textScalerOf(context),
        box.maxWidth,
      ),
    ),
  );
}

/// [style], made just small enough for the longest word of [name] to fit in [room].
TextStyle fitName(
  String name,
  TextStyle style,
  TextScaler scaler,
  double room,
) {
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  );
  var widest = 0.0;
  for (final word in name.split(' ')) {
    painter
      ..text = TextSpan(text: word, style: style)
      ..layout();
    widest = math.max(widest, painter.width);
  }
  painter.dispose();
  return widest <= room
      ? style
      : style.copyWith(fontSize: style.fontSize! * room / widest * 0.98);
}

/// The name of a project or an app, in one size everywhere. It is no longer stretched to fill its
/// line, so a short name and a long one look the same (Sajon, 2026-12-30). [page]: the title of its
/// own page, a step larger than on a block.
TextStyle projectNameStyle(
  SiteLayout layout,
  Color color, {
  bool page = false,
}) {
  final most = page ? 88.0 : 68.0;
  final size = (layout.width * (page ? 0.064 : 0.047)).clamp(
    page ? 46.0 : 40.0,
    most,
  );
  return displayStyle(
    size: size,
    stretch: 112,
    weight: 780,
    height: 1.04,
    color: color,
  );
}
