import 'package:flutter/material.dart';

import '../../design/ground.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/heading.dart';
import '../../widgets/stretch_title.dart';

/// One word of a cover title, on its own baseline.
@immutable
class CoverWord {
  const CoverWord(this.text, this.left, this.baseline, this.fit);

  final String text;

  /// From the left edge of the block.
  final double left;

  /// From the top edge of the block.
  final double baseline;
  final LineFit fit;

  /// How wide [text] is with these letters.
  static double widthOf(String text, double size, double stretch) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: displayStyle(
          size: size,
          stretch: stretch,
          color: SiteColors.ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}

/// The huge title of About and of the CV, made to stand behind something. It fills its parent. A
/// screen reader reads it as one heading of level 1.
///
/// Its letters are the dark blue of the Flutter logo by day and white at night, never ink: his hair
/// is nearly black, and in front of black letters it could not be seen.
class CoverLetters extends StatelessWidget {
  const CoverLetters({required this.title, required this.words, super.key});

  final String title;
  final List<CoverWord> words;

  @override
  Widget build(BuildContext context) {
    final colour = Ground.isNight(context)
        ? context.colors.text
        : SiteColors.popInk;
    return Heading(
      level: 1,
      label: title,
      child: Stack(
        children: <Widget>[
          for (final word in words)
            Positioned(
              left: word.left,
              top: 0,
              child: Baseline(
                baseline: word.baseline,
                baselineType: TextBaseline.alphabetic,
                child: Text(
                  word.text,
                  maxLines: 1,
                  softWrap: false,
                  textScaler: TextScaler.noScaling,
                  style: displayStyle(
                    size: word.fit.size,
                    stretch: word.fit.stretch,
                    color: colour,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
