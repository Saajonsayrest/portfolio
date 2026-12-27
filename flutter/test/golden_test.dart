import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/app.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/theme_controller.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/showcase/xray.dart';

import 'support/pump_site.dart';
import 'support/specimen.dart';

// Images of the pages, for review without a browser. Regenerate with:
//   flutter test --update-goldens test/golden_test.dart
// Shaders and motion do not show up here. Those need a real browser (plan/00-START.md).
void main() {
  const themes = <String, bool>{'dark': false, 'light': true};

  // The x-ray frame-time box would print a different real number on every run.
  setUpAll(() => xrayMeasureFrames = false);
  tearDownAll(() => xrayMeasureFrames = true);

  group('shell', () {
    for (final themeEntry in themes.entries) {
      for (final sizeName in kGoldenSizes) {
        testWidgets('$sizeName ${themeEntry.key}: top of the page', (
          tester,
        ) async {
          await pumpSite(
            tester,
            size: kSizes[sizeName]!,
            light: themeEntry.value,
          );
          await expectLater(
            find.byType(SiteApp),
            matchesGoldenFile(
              'goldens/shell_${sizeName}_${themeEntry.key}_top.png',
            ),
          );
        });

        testWidgets('$sizeName ${themeEntry.key}: footer', (tester) async {
          await pumpSite(
            tester,
            size: kSizes[sizeName]!,
            light: themeEntry.value,
          );
          await scrollToBottom(tester);
          await expectLater(
            find.byType(SiteApp),
            matchesGoldenFile(
              'goldens/shell_${sizeName}_${themeEntry.key}_footer.png',
            ),
          );
        });
      }
    }

    testWidgets('404 page at 1280 dark', (tester) async {
      await pumpSite(tester, size: kSizes['1280']!, location: '/no-such-page/');
      await expectLater(
        find.byType(SiteApp),
        matchesGoldenFile('goldens/not_found_1280_dark.png'),
      );
    });
  });

  // Every page is drawn twice per size and theme: the first screen as a visitor lands on it, and
  // the whole page in one tall image, so one look shows the whole layout.
  group('home', () {
    for (final themeEntry in themes.entries) {
      for (final sizeName in kGoldenSizes) {
        testWidgets('$sizeName ${themeEntry.key}: first screen', (
          tester,
        ) async {
          await pumpSite(
            tester,
            size: kSizes[sizeName]!,
            light: themeEntry.value,
          );
          await expectLater(
            find.byType(SiteApp),
            matchesGoldenFile(
              'goldens/home_${sizeName}_${themeEntry.key}_top.png',
            ),
          );
        });

        testWidgets('$sizeName ${themeEntry.key}: whole page', (tester) async {
          // Tests draw a shadow as a solid block unless told otherwise. The stickers and phones
          // stand on soft shadows, so this picture needs the real ones.
          debugDisableShadows = false;
          await pumpFullPage(
            tester,
            width: kSizes[sizeName]!.width,
            light: themeEntry.value,
          );
          await expectLater(
            find.byType(SiteApp),
            matchesGoldenFile(
              'goldens/home_${sizeName}_${themeEntry.key}_full.png',
            ),
          );
          debugDisableShadows = true;
        });
      }
    }
  });

  // The other pages, whole page in one image. To keep the folder small, dark is drawn at all four
  // sizes and light at the two ends.
  group('pages', () {
    const pages = <String, String>{
      'work': '/work/',
      'services': '/services/',
      'about': '/about/',
      'cv': '/cv/',
      'contact': '/contact/',
    };
    // [size name, dark or light]
    const shots = <(String, String)>[
      ('360', 'dark'),
      ('768', 'dark'),
      ('1280', 'dark'),
      ('1920', 'dark'),
      ('360', 'light'),
      ('1280', 'light'),
    ];
    for (final page in pages.entries) {
      for (final (sizeName, theme) in shots) {
        testWidgets('${page.key} $sizeName $theme', (tester) async {
          await pumpFullPage(
            tester,
            width: kSizes[sizeName]!.width,
            location: page.value,
            light: theme == 'light',
          );
          await expectLater(
            find.byType(SiteApp),
            matchesGoldenFile(
              'goldens/${page.key}_${sizeName}_${theme}_full.png',
            ),
          );
        });
      }
    }
  });

  // Case studies: one with screens (WiPray), one for each of the other kinds, at the narrow and
  // the wide size. WiPray also in light.
  group('case studies', () {
    const slugs = <String>[
      'wipray',
      'we-preach',
      'classic-tech',
      'smartsikshya',
      'luminate',
      'jeewit-bachan',
      'ncash',
    ];
    for (final slug in slugs) {
      for (final sizeName in <String>['360', '1280']) {
        testWidgets('$slug $sizeName dark', (tester) async {
          await pumpFullPage(
            tester,
            width: kSizes[sizeName]!.width,
            location: '/work/$slug/',
          );
          await expectLater(
            find.byType(SiteApp),
            matchesGoldenFile('goldens/case_${slug}_${sizeName}_dark_full.png'),
          );
        });
      }
    }
    testWidgets('wipray 1280 light', (tester) async {
      await pumpFullPage(
        tester,
        width: kSizes['1280']!.width,
        location: '/work/wipray/',
        light: true,
      );
      await expectLater(
        find.byType(SiteApp),
        matchesGoldenFile('goldens/case_wipray_1280_light_full.png'),
      );
    });
  });

  // The phase 6 extras that show on screen: the command palette and x-ray mode. The theme
  // reveal is motion and needs a browser.
  group('extras', () {
    Future<void> openPalette(WidgetTester tester) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }

    Future<void> runEntry(WidgetTester tester, String query) async {
      await openPalette(tester);
      await tester.enterText(find.byType(TextField), query);
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    for (final themeEntry in themes.entries) {
      testWidgets('palette open, 1280 ${themeEntry.key}', (tester) async {
        await pumpSite(tester, size: kSizes['1280']!, light: themeEntry.value);
        await openPalette(tester);
        // The listing icons in the hero decode outside the test clock. Without this wait the
        // image can be taken before or after they appear, depending on how busy the machine is.
        await settleImages(tester);
        await expectLater(
          find.byType(SiteApp),
          matchesGoldenFile('goldens/palette_1280_${themeEntry.key}.png'),
        );
      }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
    }

    testWidgets('palette with a search typed, 1280 dark', (tester) async {
      await pumpSite(tester, size: kSizes['1280']!);
      await openPalette(tester);
      await tester.enterText(find.byType(TextField), 'wp');
      await tester.pumpAndSettle();
      await settleImages(tester);
      await expectLater(
        find.byType(SiteApp),
        matchesGoldenFile('goldens/palette_search_1280_dark.png'),
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    for (final sizeName in <String>['1280', '360']) {
      testWidgets('x-ray on, home $sizeName dark', (tester) async {
        await pumpSite(tester, size: kSizes[sizeName]!);
        await runEntry(tester, 'x-ray');
        await settleImages(tester);
        await expectLater(
          find.byType(SiteApp),
          matchesGoldenFile('goldens/xray_home_${sizeName}_dark.png'),
        );
      });
    }

    testWidgets('x-ray on, WiPray case study 1280 dark, whole page', (
      tester,
    ) async {
      await pumpFullPage(
        tester,
        width: kSizes['1280']!.width,
        location: '/work/wipray/',
      );
      await tester.tap(find.text(FooterCopy.xray));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SiteApp),
        matchesGoldenFile('goldens/xray_wipray_1280_dark_full.png'),
      );
    });
  });

  group('design system specimen', () {
    const sizes = <String, Size>{
      '1280': Size(1280, 2300),
      '360': Size(360, 3300),
    };
    for (final themeEntry in themes.entries) {
      for (final sizeEntry in sizes.entries) {
        testWidgets('${sizeEntry.key} ${themeEntry.key}', (tester) async {
          tester.view.physicalSize = sizeEntry.value;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final colors = themeEntry.value ? SiteColors.light : SiteColors.dark;
          final controller = ThemeController(initialLight: themeEntry.value);
          await tester.pumpWidget(
            ThemeScope(
              controller: controller,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: buildTheme(colors),
                home: Material(
                  color: colors.bg,
                  child: const SingleChildScrollView(child: DesignSpecimen()),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/specimen_${sizeEntry.key}_${themeEntry.key}.png',
            ),
          );
        });
      }
    }
  });
}
