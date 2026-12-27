import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/app.dart';
import 'package:sajon_portfolio/pages/home/app_reel.dart';
import 'package:sajon_portfolio/showcase/studio_clock.dart';
import 'package:sajon_portfolio/widgets/pinned_steps.dart';

import '../support/pump_site.dart';

// A camera, not a check: the first screen of Home or Services, scrolled one step after the other.
//
//   flutter test test/look/reel_look_test.dart --update-goldens \
//     --dart-define=SIZES=1440x900,390x844 --dart-define=ON=0,1.4,2 --dart-define=THEME=light \
//     --dart-define=PAGE=/services/ --dart-define=OUT=/tmp/looks
//
// ON  how many steps the page is scrolled, with "top" for a page that is not scrolled at all. On
//     Home 1.4 is a screen on its way from 1 to 2
void main() {
  const sizes = String.fromEnvironment('SIZES');
  const on = String.fromEnvironment('ON', defaultValue: 'top');
  const theme = String.fromEnvironment('THEME', defaultValue: 'light');
  const page = String.fromEnvironment('PAGE', defaultValue: '/');
  const out = String.fromEnvironment('OUT', defaultValue: '/tmp/looks');

  if (sizes.isEmpty) {
    test('nothing to draw', () {});
    return;
  }

  for (final entry in sizes.split(',')) {
    final parts = entry.split('x').map(double.parse).toList();
    for (final place in on.split(',')) {
      final name =
          '${page == '/' ? 'reel' : page.replaceAll('/', '')}'
          '_${entry}_${theme}_$place.png';
      testWidgets(name, (tester) async {
        debugDisableShadows = false;
        // With the button that stops the screens, as a visitor sees it.
        studioHoldStill = page != '/';
        try {
          await pumpSite(
            tester,
            size: Size(parts[0], parts[1]),
            location: page,
            light: theme == 'light',
          );
          await settleImages(tester);
          if (place != 'top') {
            final to = double.parse(place);
            final pinned = tester.renderObject<RenderPinned>(
              find.byWidgetPredicate(
                (widget) => '${widget.runtimeType}' == '_Pinned',
              ),
            );
            Scrollable.of(tester.element(find.byType(PinnedSteps))).position
                .jumpTo(
                  pinned.heldFrom + to.round() * PinnedSteps.eachFor(parts[1]),
                );
            await tester.pumpAndSettle();
            if (to != to.roundToDouble()) {
              tester.widget<AppReel>(find.byType(AppReel)).motion.place.value =
                  to;
              await tester.pump();
            }
          }
          await expectLater(
            find.byType(SiteApp),
            matchesGoldenFile(File('$out/$name').absolute.uri),
          );
          await tester.pumpWidget(const SizedBox());
        } finally {
          studioHoldStill = true;
          debugDisableShadows = true;
        }
      });
    }
  }
}
