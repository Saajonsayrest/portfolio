import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/stretch_title.dart';

/// Splits a project's name for a big title. "NCash" and "SmartSikshya" stay on one line. A long
/// name ("Classic Tech app portfolio") breaks at the space nearest its middle, so the two lines
/// are about as long and both can fill the room.
List<String> nameLines(String name) {
  if (name.length <= 14) {
    return <String>[name];
  }
  final middle = name.length / 2;
  var cut = -1;
  for (var i = 0; i < name.length; i++) {
    if (name[i] == ' ' &&
        (cut < 0 || (i - middle).abs() < (cut - middle).abs())) {
      cut = i;
    }
  }
  return cut < 0
      ? <String>[name]
      : <String>[name.substring(0, cut), name.substring(cut + 1)];
}

/// Width of a text at size 1, per text, width of the letters and text setting. The six names never
/// change, so each one is measured once and a window being resized costs nothing.
///
/// The text setting makes the letters larger but not the space between them, so its effect has to
/// be measured and cannot be multiplied in afterwards.
final Map<(String, double, double), double> _widths =
    <(String, double, double), double>{};

double _widthAtOne(String text, double stretch, [double scale = 1]) =>
    _widths.putIfAbsent((text, stretch, scale), () {
      final painter = TextPainter(
        textScaler: TextScaler.linear(scale),
        text: TextSpan(
          text: text,
          style: displayStyle(
            size: 100,
            stretch: stretch,
            color: SiteColors.ink,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final width = painter.width / 100;
      painter.dispose();
      return width;
    });

/// A main button that always shows its whole label. The label of a [PrimaryButton] has one line, and
/// on a very small phone, or with a large text setting, the end of a long one would be cut off.
/// Here the letters get a little smaller instead, and the button keeps its height.
class CaseButton extends StatelessWidget {
  const CaseButton({required this.label, required this.href, super.key});

  final String label;
  final String href;

  /// The space at both ends of a [PrimaryButton], and a little air.
  static const double _ends = 54;

  @override
  Widget build(BuildContext context) {
    final button = PrimaryButton(label: label, href: href);
    final style = context.type.button;
    return LayoutBuilder(
      builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context);
        final painter = TextPainter(
          text: TextSpan(text: label, style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout();
        final share = (box.maxWidth - _ends) / painter.width;
        painter.dispose();
        return share >= 1
            ? button
            : MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scaler.scale(16) / 16 * share),
                ),
                child: button,
              );
      },
    );
  }
}

/// A [StretchTitle] that finds its own size: as large as the longest line allows with letters as
/// wide as [stretch], and never over [maxSize]. The shorter line then gets wider letters.
class CaseTitle extends StatelessWidget {
  const CaseTitle({
    required this.lines,
    required this.level,
    required this.maxSize,
    this.stretch = 112,
    this.lineHeight = 0.96,
    super.key,
  });

  final List<String> lines;
  final int level;
  final double maxSize;

  /// How wide the letters of the longest line are, 50 to 150.
  final double stretch;
  final double lineHeight;

  /// Over this text setting [StretchTitle] turns into ordinary text that wraps.
  static const double _plainFrom = 1.3;

  /// What [StretchTitle] does to the size of that ordinary text, and how wide its letters are.
  static const double _plainShrink = 0.62;
  static const double _plainStretch = 88;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return LayoutBuilder(
      builder: (context, box) {
        var size = maxSize;
        if (scale > _plainFrom) {
          // It wraps between words, so only the longest word has to fit. Without this a long
          // name would break in the middle of a word on a small phone.
          for (final word in lines.join(' ').split(' ')) {
            size = math.min(
              size,
              (box.maxWidth - 2) /
                  (_widthAtOne(word, _plainStretch, scale) * _plainShrink),
            );
          }
        } else {
          for (final line in lines) {
            size = math.min(size, box.maxWidth / _widthAtOne(line, stretch));
          }
        }
        return StretchTitle(
          lines: lines,
          size: size,
          level: level,
          lineHeight: lineHeight,
        );
      },
    );
  }
}
