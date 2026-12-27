import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;

/// What a pane of glass does to the colours behind it.
///
/// A plain tint makes glass dull: to keep words readable over any picture it has to be nearly solid,
/// and then nothing shines through. This treats light and colour apart. How bright or dark a place
/// behind the glass is comes through only a little, because that is what decides if a word can be
/// read. How colourful it is comes through strongly, because that is what the eye sees as clear
/// glass. [GlassTone.of] takes as much of both as the words can stand.
///
/// Behind the glass stands its own ground most of the time. There the pane is a shade lighter (dark
/// words) or deeper (white words) than the ground, so it can be seen as a pane.
class GlassTone {
  GlassTone._(this.matrix) : filter = ui.ColorFilter.matrix(matrix);

  /// The glass on [ground] for [words] in any of these colours. [body] is how much of a pane it is
  /// on its own ground, 0 to 1: more for a large window with small words on it. Or [pane] says which
  /// colour it has there.
  factory GlassTone.of(
    ui.Color ground,
    List<ui.Color> words, {
    double body = 0.2,
    ui.Color? pane,
  }) {
    final key = Object.hash(ground, Object.hashAll(words), body, pane);
    return _known[key] ??= _find(ground, words, body, pane);
  }

  /// Between two panes, for a bar that goes from one ground to the next.
  factory GlassTone.lerp(GlassTone a, GlassTone b, double t) => t <= 0
      ? a
      : t >= 1
      ? b
      : GlassTone._(<double>[
          for (var i = 0; i < 20; i++)
            a.matrix[i] + (b.matrix[i] - a.matrix[i]) * t,
        ]);

  static final Map<int, GlassTone> _known = <int, GlassTone>{};

  final List<double> matrix;
  final ui.ColorFilter filter;

  /// What the glass makes of [behind].
  ui.Color over(ui.Color behind) {
    double row(int r) =>
        ((matrix[r * 5] * behind.r +
                    matrix[r * 5 + 1] * behind.g +
                    matrix[r * 5 + 2] * behind.b) +
                matrix[r * 5 + 4] / 255)
            .clamp(0.0, 1.0);
    return ui.Color.from(alpha: 1, red: row(0), green: row(1), blue: row(2));
  }

  /// The lowest contrast of [word] on this glass, over every colour that can be behind it.
  double worst(ui.Color word) {
    final light = word.computeLuminance();
    var worst = 21.0;
    for (final behind in _everything) {
      final glass = over(behind).computeLuminance();
      final ratio =
          (math.max(light, glass) + 0.05) / (math.min(light, glass) + 0.05);
      worst = math.min(worst, ratio);
    }
    return worst;
  }

  /// 64 colours spread over all there are, black and white and the pure ones among them.
  static final List<ui.Color> _everything = <ui.Color>[
    for (var r = 0; r < 4; r++)
      for (var g = 0; g < 4; g++)
        for (var b = 0; b < 4; b++)
          ui.Color.from(alpha: 1, red: r / 3, green: g / 3, blue: b / 3),
  ];

  static const double _red = 0.2126;
  static const double _green = 0.7152;
  static const double _blue = 0.0722;

  static GlassTone _find(
    ui.Color ground,
    List<ui.Color> words,
    double body,
    ui.Color? wanted,
  ) {
    final darkWords = words.first.computeLuminance() < 0.4;
    final pane =
        wanted ??
        ui.Color.lerp(
          ground,
          darkWords ? const ui.Color(0xFFFFFFFF) : const ui.Color(0xFF000A14),
          body,
        )!;
    var found = _tone(ground, pane, 0, 0);
    // From the clearest glass there could be down to a solid one. On a dark ground it starts lower:
    // bright pictures that pass behind the glass would flash there.
    for (var share = darkWords ? 1.0 : 0.5; share > 0; share -= 0.04) {
      final tone = _tone(ground, pane, 0.6 * share, math.sqrt(share));
      if (words.every((word) => tone.worst(word) >= 4.6)) {
        found = tone;
        break;
      }
    }
    return found;
  }

  /// Glass that shows [pane] where [ground] is behind it. [light] of the brightness and [colour] of
  /// the colour of everything else comes through.
  static GlassTone _tone(
    ui.Color ground,
    ui.Color pane,
    double light,
    double colour,
  ) {
    final bright = _red * ground.r + _green * ground.g + _blue * ground.b;
    List<double> row(double from, double to, int channel) {
      final k = light - colour;
      return <double>[
        k * _red + (channel == 0 ? colour : 0),
        k * _green + (channel == 1 ? colour : 0),
        k * _blue + (channel == 2 ? colour : 0),
        0,
        (to - light * bright - colour * (from - bright)) * 255,
      ];
    }

    return GlassTone._(<double>[
      ...row(ground.r, pane.r, 0),
      ...row(ground.g, pane.g, 1),
      ...row(ground.b, pane.b, 2),
      0, 0, 0, 0, 255, //
    ]);
  }

  @override
  bool operator ==(Object other) =>
      other is GlassTone && listEquals(other.matrix, matrix);

  @override
  int get hashCode => Object.hashAll(matrix);
}
