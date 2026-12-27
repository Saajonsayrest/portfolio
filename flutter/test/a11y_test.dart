import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/routes.dart';

import 'support/pump_site.dart';

// Phase 9: the three accessibility checks that Flutter ships, on every page, in both themes.
//
// - `androidTapTargetGuideline`: every tappable thing is at least 48 by 48 (interaction rule 8).
// - `labeledTapTargetGuideline`: every tappable thing has a spoken label.
// - `textContrastGuideline`: text against what is painted behind it, AA (4.5 body, 3 large).
//
// The guidelines look at what is on screen, so each page is checked at the top and again after
// scrolling to the bottom (where the footer is).
//
// The bars are solid here, the way somebody with strong contrast sees them. Through clear glass the
// check compares the two most common colours behind the pane and never looks at the words.
// `glass_tone_test.dart` proves the words on the glass, over every colour that can be behind it.
void main() {
  final paths = siteRoutes.map((route) => route.path).toList();

  // A phone and a laptop. The other sizes only change the layout, never the colours or sizes of
  // a tappable thing, and `layout_test.dart` already covers them.
  const sizes = <String, Size>{'360': Size(360, 800), '1280': Size(1280, 800)};

  for (final themeName in <String>['dark', 'light']) {
    final light = themeName == 'light';
    for (final entry in sizes.entries) {
      for (final path in paths) {
        testWidgets(
          '${entry.key}px $themeName: $path meets the accessibility guidelines',
          (tester) async {
            final handle = tester.ensureSemantics();
            tester.platformDispatcher.accessibilityFeaturesTestValue =
                const FakeAccessibilityFeatures(highContrast: true);
            addTearDown(
              tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
            );
            await pumpSite(
              tester,
              size: entry.value,
              location: path,
              light: light,
            );
            await settleImages(tester);

            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));

            await scrollToBottom(tester);
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));

            handle.dispose();
          },
        );
      }
    }
  }
}
