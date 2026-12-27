import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Linear value between [min] at width 360 and [max] at width 1440, clamped outside that range.
double fluid(double width, double min, double max) {
  const from = 360.0;
  const to = 1440.0;
  final t = ((width - from) / (to - from)).clamp(0.0, 1.0);
  return min + (max - min) * t;
}

/// Body text never gets wider than about 68 characters.
const double kMeasure = 680;

/// The two large title styles. Its round letters are squared off like an app icon, and its width
/// axis runs from 50 (very narrow) to 150 (very wide).
const String kDisplayFamily = 'Anybody';

/// Everything a visitor reads.
const String kTextFamily = 'Figtree';

/// The narrowest and the widest a title is drawn.
const double kNarrowest = 50;
const double kWidest = 150;

/// A title in the display face. [stretch] is the width axis: 50 to 150, 100 is normal.
///
/// The letters stand closer together the wider they are. Narrow letters need the space between
/// them, wide ones look like they fall apart with it.
TextStyle displayStyle({
  required double size,
  required Color color,
  double stretch = 100,
  double weight = 740,
  double height = 1,
}) {
  final t = (stretch - kNarrowest) / (kWidest - kNarrowest);
  return TextStyle(
    fontFamily: kDisplayFamily,
    fontSize: size,
    height: height,
    letterSpacing: size * (0.004 - 0.034 * t),
    color: color,
    fontVariations: <FontVariation>[
      FontVariation('wght', weight),
      FontVariation('wdth', stretch.clamp(kNarrowest, kWidest).toDouble()),
    ],
  );
}

TextStyle _text(double size, double weight, double height, Color color) {
  return TextStyle(
    fontFamily: kTextFamily,
    fontSize: size,
    height: height,
    letterSpacing: 0,
    color: color,
    // Variable font: weight comes from the axis. Leaving fontWeight at its default stops the
    // browser from adding a fake bold on top.
    fontVariations: <FontVariation>[FontVariation('wght', weight)],
  );
}

/// The type scale for one viewport width. Build it with `context.type`.
@immutable
class SiteType {
  const SiteType._({
    required this.display,
    required this.pageTitle,
    required this.h2,
    required this.h3,
    required this.lede,
    required this.body,
    required this.small,
    required this.label,
  });

  factory SiteType.forWidth(double width, SiteColors c) {
    // Titles get wider letters as the window gets wider, so they keep filling their line.
    TextStyle title(double min, double max, double height) => displayStyle(
      size: fluid(width, min, max),
      stretch: fluid(width, 84, 118),
      height: height,
      color: c.text,
    );
    TextStyle text(
      double min,
      double max,
      double weight,
      double height,
      Color color,
    ) => _text(fluid(width, min, max), weight, height, color);

    return SiteType._(
      display: title(60, 132, 0.96),
      pageTitle: title(52, 112, 0.98),
      h2: title(36, 64, 1.02),
      h3: text(21, 26, 700, 1.22, c.text),
      lede: text(18, 22, 450, 1.48, c.textMuted),
      body: text(16, 17, 450, 1.6, c.text),
      small: text(15, 15, 450, 1.5, c.textMuted),
      label: text(14, 15, 600, 1.3, c.textMuted),
    );
  }

  /// The hero. Drawn by `StretchTitle`, which also sets the width of the letters.
  final TextStyle display;
  final TextStyle pageTitle;
  final TextStyle h2;

  /// A small title inside a section. In the text face, because the display face is for large sizes.
  final TextStyle h3;
  final TextStyle lede;
  final TextStyle body;
  final TextStyle small;

  /// Small words that name something: a date, a group of links, a table head. Sentence case.
  final TextStyle label;

  /// A button's label.
  TextStyle get button => body.copyWith(
    fontSize: 16,
    height: 1.2,
    fontVariations: const <FontVariation>[FontVariation('wght', 650)],
  );
}

extension SiteTypeContext on BuildContext {
  /// The type scale for the current window width and theme.
  SiteType get type => SiteType.forWidth(MediaQuery.sizeOf(this).width, colors);
}
