import 'package:flutter/widgets.dart';

/// Text that never ends in one lonely word. When the last line would be very short, all the lines
/// get a little narrower, until a few more words move down to it. It never needs an extra line.
class BalancedText extends StatelessWidget {
  const BalancedText(this.text, {required this.style, this.room, super.key});

  final String text;
  final TextStyle style;

  /// The width it gets, for a place that has to know its height before the layout (the footer).
  /// Null measures it.
  final double? room;

  /// The last line is at least this share of the room.
  static const double shortest = 0.36;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    // The same style a plain Text would use, so what is measured is what is drawn.
    final drawn = DefaultTextStyle.of(context).style.merge(style);
    Widget fit(double room) => Align(
      alignment: Alignment.topLeft,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: _width(room, drawn, scaler)),
        child: Text(text, style: style),
      ),
    );
    final known = room;
    if (known != null) {
      return fit(known);
    }
    return LayoutBuilder(
      builder: (context, box) =>
          box.hasBoundedWidth ? fit(box.maxWidth) : Text(text, style: style),
    );
  }

  double _width(double room, TextStyle style, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    );
    (int, double) linesAt(double width) {
      painter.layout(maxWidth: width);
      final lines = painter.computeLineMetrics();
      return (lines.length, lines.isEmpty ? 0 : lines.last.width);
    }

    final wanted = room * shortest;
    final (lines, last) = linesAt(room);
    var width = room;
    if (lines > 1 && last < wanted) {
      for (var share = 0.98; share > 0.6; share -= 0.02) {
        final (count, end) = linesAt(room * share);
        if (count > lines) {
          break;
        }
        width = room * share;
        if (end >= wanted) {
          break;
        }
      }
    }
    painter.dispose();
    return width;
  }
}
