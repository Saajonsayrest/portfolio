import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/design/glass_tone.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/project_colour.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/widgets/pressable.dart';

// The glass of the bars must let the colours behind it through, and still be readable whatever they
// are. Both are checked here for every ground a bar can float over, in both themes.
void main() {
  final grounds = <String, Color>{
    'paper': SiteColors.light.surface,
    'hero': SiteColors.light.heroGround,
    for (final project in projects) project.slug: projectGround(project),
  };
  final all = <String, Color>{
    for (final MapEntry(:key, :value) in grounds.entries) ...<String, Color>{
      '$key by day': value,
      '$key at night': key == 'paper'
          ? SiteColors.dark.surface
          : nightOf(value).ground,
    },
  };

  for (final MapEntry(key: name, value: ground) in all.entries) {
    final words = SiteColors.on(ground).text;
    final tone = GlassTone.of(ground, <Color>[words]);

    test('$name: the words can be read over anything', () {
      // Colours the search itself did not look at.
      for (var r = 0; r < 256; r += 51) {
        for (var g = 0; g < 256; g += 51) {
          for (var b = 0; b < 256; b += 51) {
            final glass = tone.over(Color.fromARGB(255, r, g, b));
            expect(
              contrastOf(words, glass),
              greaterThanOrEqualTo(4.5),
              reason: 'over $r $g $b',
            );
          }
        }
      }
    });

    test('$name: it is clear glass, not paint', () {
      final red = tone.over(const Color(0xFFE53935));
      final blue = tone.over(const Color(0xFF1E88E5));
      final apart =
          (red.r - blue.r).abs() +
          (red.g - blue.g).abs() +
          (red.b - blue.b).abs();
      // printed, so a look at the log shows how clear each one is
      debugPrint('$name: ${apart.toStringAsFixed(2)}');
      expect(apart, greaterThan(0.3));
    });
  }
}
