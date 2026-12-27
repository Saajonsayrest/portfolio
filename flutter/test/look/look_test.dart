import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/app.dart';

import '../support/pump_site.dart';

// A camera, not a check: draws any page at any window size into a folder, to look at it without a
// browser. It does nothing unless it is told what to draw:
//
//   flutter test test/look/look_test.dart --update-goldens \
//     --dart-define=PAGE=/work/ --dart-define=SIZES=390x844,820x1180,1440x900 \
//     --dart-define=OUT=/tmp/looks --dart-define=AT=0,900 --dart-define=THEME=light
//
// SIZES  window sizes, commas between them
// AT     how far down the page is scrolled, commas between them. `full` draws the whole page
// THEME  light, dark or both
void main() {
  const page = String.fromEnvironment('PAGE');
  const sizes = String.fromEnvironment(
    'SIZES',
    defaultValue: '390x844,820x1180,1440x900',
  );
  const at = String.fromEnvironment('AT', defaultValue: '0');
  const theme = String.fromEnvironment('THEME', defaultValue: 'light');
  const out = String.fromEnvironment('OUT', defaultValue: '/tmp/looks');

  if (page.isEmpty) {
    test('nothing to draw', () {});
    return;
  }

  final slug = page.replaceAll('/', '_');
  for (final light in <bool>[
    if (theme != 'dark') true,
    if (theme != 'light') false,
  ]) {
    for (final entry in sizes.split(',')) {
      final parts = entry.split('x').map(double.parse).toList();
      for (final place in at.split(',')) {
        final name = '$slug${entry}_${light ? 'light' : 'dark'}_$place.png';
        testWidgets(name, (tester) async {
          debugDisableShadows = false;
          try {
            if (place == 'full') {
              await pumpFullPage(
                tester,
                width: parts[0],
                location: page,
                light: light,
              );
            } else {
              await pumpSite(
                tester,
                size: Size(parts[0], parts[1]),
                location: page,
                light: light,
              );
              await settleImages(tester);
              final position = tester
                  .state<ScrollableState>(find.byType(Scrollable).first)
                  .position;
              // In steps, so a lazy list has built what is on the way.
              final target = double.parse(place);
              while (position.pixels < target &&
                  position.pixels < position.maxScrollExtent) {
                position.jumpTo(
                  (position.pixels + 500).clamp(0, target).toDouble(),
                );
                await tester.pump();
              }
              await settleImages(tester);
            }
            Directory(out).createSync(recursive: true);
            await expectLater(
              find.byType(SiteApp),
              matchesGoldenFile('$out/$name'),
            );
          } finally {
            debugDisableShadows = true;
          }
        });
      }
    }
  }
}
