import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../design/typography.dart';
import 'stretch_title.dart';

/// A [StretchTitle] for words that are not split by hand. A short title stands on one line and a
/// long one breaks into two lines of about the same length. The size goes down before the letters
/// become too narrow to be calm.
///
/// With a large text setting [StretchTitle] draws ordinary text. A long name would then be cut in
/// the middle of a word on a phone, so the size here goes down until the longest word fits.
class FittedTitle extends StatelessWidget {
  const FittedTitle(
    this.text, {
    required this.size,
    this.twoLineSize,
    this.level = 1,
    this.narrowest = 66,
    super.key,
  });

  final String text;

  /// Font size while the title stands on one line.
  final double size;

  /// Font size on two lines. The same as [size] when null.
  final double? twoLineSize;

  /// Heading level, 1 to 6.
  final int level;

  /// The narrowest letters the title may have, 50 to 150.
  final double narrowest;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final fit = fitTitle(
          text,
          room: box.maxWidth,
          size: size,
          twoLineSize: twoLineSize,
          narrowest: narrowest,
        );
        var chosen = fit.size;
        if (scaler.scale(16) / 16 > 1.3) {
          // The same share and letters that StretchTitle uses for large text.
          final widest = text
              .split(' ')
              .map((word) => _widthOf(word, chosen * 0.62, 88, scaler))
              .reduce(math.max);
          chosen *= math.min(1, (box.maxWidth - 2) / widest);
        }
        return StretchTitle(lines: fit.lines, size: chosen, level: level);
      },
    );
  }
}

/// The lines of a title and their font size, for a [room] this wide.
({List<String> lines, double size}) fitTitle(
  String text, {
  required double room,
  required double size,
  double? twoLineSize,
  double narrowest = 66,
}) {
  final lines = _split(text, room, size, narrowest);
  final wanted = lines.length > 1 ? (twoLineSize ?? size) : size;
  final widest = lines
      .map((line) => _widthOf(line, wanted, narrowest))
      .reduce(math.max);
  return (
    lines: lines,
    size: widest > room - 1 ? wanted * (room - 1) / widest : wanted,
  );
}

/// One line when it fits, also when it must be up to a quarter smaller for that. Or else a break at
/// the space that keeps the longer line shortest.
List<String> _split(String text, double room, double size, double narrowest) {
  final words = text.split(' ');
  if (words.length < 2 || _widthOf(text, size, narrowest) * 0.75 <= room - 1) {
    return <String>[text];
  }
  var best = <String>[text];
  var longest = double.infinity;
  for (var i = 1; i < words.length; i++) {
    final lines = <String>[
      words.sublist(0, i).join(' '),
      words.sublist(i).join(' '),
    ];
    final width = lines
        .map((line) => _widthOf(line, size, narrowest))
        .reduce(math.max);
    if (width < longest) {
      longest = width;
      best = lines;
    }
  }
  return best;
}

double _widthOf(
  String text,
  double size,
  double stretch, [
  TextScaler scaler = TextScaler.noScaling,
]) {
  final painter = TextPainter(
    textScaler: scaler,
    text: TextSpan(
      text: text,
      style: displayStyle(size: size, stretch: stretch, color: SiteColors.ink),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}
