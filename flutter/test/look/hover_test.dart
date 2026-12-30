import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/app.dart';

import '../support/pump_site.dart';

// A camera, not a check: draws a page with the mouse resting on a word. Nothing without HOVER.
//
//   flutter test test/look/hover_test.dart --update-goldens \
//     --dart-define=PAGE=/work/ --dart-define=HOVER=Flutter,About --dart-define=OUT=/tmp/looks
void main() {
  const page = String.fromEnvironment('PAGE', defaultValue: '/');
  const words = String.fromEnvironment('HOVER');
  const out = String.fromEnvironment('OUT', defaultValue: '/tmp/looks');
  if (words.isEmpty) {
    test('nothing to draw', () {});
    return;
  }
  for (final word in words.split(',')) {
    for (final light in <bool>[true, false]) {
      final name =
          'hover_${page.replaceAll('/', '')}_${word.replaceAll(' ', '-')}_${light ? 'light' : 'dark'}.png';
      testWidgets(name, (tester) async {
        debugDisableShadows = false;
        try {
          await pumpSite(
            tester,
            size: const Size(1440, 820),
            location: page,
            light: light,
          );
          await settleImages(tester);
          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer(location: Offset.zero);
          await mouse.moveTo(tester.getCenter(find.text(word).first));
          await tester.pumpAndSettle();
          Directory(out).createSync(recursive: true);
          await expectLater(
            find.byType(SiteApp),
            matchesGoldenFile('$out/$name'),
          );
          await mouse.removePointer();
        } finally {
          debugDisableShadows = true;
        }
      });
    }
  }
}
