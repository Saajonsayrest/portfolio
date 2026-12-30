import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';

import 'support/brand_art.dart';
import 'support/pump_site.dart';

// The share images and the icons are goldens that sit straight in web/, so `flutter build web`
// ships them and nothing has to be copied. Regenerate them with:
//   flutter test --update-goldens test/brand_assets_test.dart
// The first run of a new route fails until they exist.
void main() {
  Future<void> pumpArt(
    WidgetTester tester,
    Size size,
    Widget child, {
    SiteColors colors = SiteColors.light,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(colors),
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox.fromSize(size: size, child: child),
        ),
      ),
    );
    await settleImages(tester);
  }

  group('share images, 1200 by 630', () {
    for (final route in siteRoutes) {
      testWidgets(route.ogImage, (tester) async {
        // Without this a test draws every shadow as a hard shape.
        debugDisableShadows = false;
        try {
          await pumpArt(tester, OgCard.size, OgCard(route: route));
          await expectLater(
            find.byType(OgCard),
            matchesGoldenFile('../web${route.ogImage}'),
          );
        } finally {
          debugDisableShadows = true;
        }
      });

      test('${route.ogImage} is small enough for every link preview', () {
        // WhatsApp shows a small square or nothing over 300 KB.
        expect(
          File('web${route.ogImage}').lengthSync(),
          lessThanOrEqualTo(300 * 1024),
        );
      });
    }

    testWidgets('the image of an app that is not released says so', (
      tester,
    ) async {
      for (final project in projects.where((p) => p.status != null)) {
        final route = siteRoutes.firstWhere((r) => r.path == project.path);
        await pumpArt(tester, OgCard.size, OgCard(route: route));
        expect(find.text(project.status!), findsOneWidget);
      }
    });

    test(
      'each route has its own image and the file name matches the route',
      () {
        final images = siteRoutes.map((route) => route.ogImage).toList();
        expect(
          images.toSet().length,
          images.length,
          reason: 'two routes share one',
        );
        for (final route in siteRoutes) {
          expect(route.ogImage, startsWith('/og/'));
          expect(route.ogImage, endsWith('.png'));
          expect(
            File('web${route.ogImage}').existsSync(),
            isTrue,
            reason: '${route.ogImage} is missing, run the golden update above',
          );
        }
      },
    );

    test('404.html and the default use the Home image, which exists', () {
      expect(File('web/og/home.png').existsSync(), isTrue);
    });
  });

  group('icons', () {
    // Name, edge in pixels, how much of it the mark takes, round corners or a full square.
    const icons = <(String, int, double, bool)>[
      // The mark is a whole number of times its own 30 pixels, so its edges are sharp. A tab shows
      // the first one 16 pixels high: then the line, the gaps and the edge are 2, 2 and 3 pixels.
      ('favicon.png', 96, 60 / 96, true),
      ('icons/Icon-192.png', 192, 120 / 192, false),
      ('icons/Icon-512.png', 512, 300 / 512, false),
      ('icons/Icon-maskable-192.png', 192, 90 / 192, false),
      ('icons/Icon-maskable-512.png', 512, 240 / 512, false),
    ];
    for (final (name, edge, share, round) in icons) {
      testWidgets(name, (tester) async {
        final size = Size(edge.toDouble(), edge.toDouble());
        await pumpArt(
          tester,
          size,
          RepaintBoundary(
            child: MarkIcon(share: share, round: round),
          ),
        );
        await expectLater(
          find.byType(MarkIcon),
          matchesGoldenFile('../web/$name'),
        );
      });
    }
  });
}
