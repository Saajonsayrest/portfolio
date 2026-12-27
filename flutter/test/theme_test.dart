import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/theme_controller.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/platform/dom.dart';
import 'package:sajon_portfolio/shell/theme_toggle.dart';

import 'support/pump_site.dart';

void main() {
  group('ThemeController', () {
    setUp(() => writeStoredDarkTheme(dark: false));
    tearDown(() => writeStoredDarkTheme(dark: false));

    test('starts light when nothing is stored', () {
      expect(ThemeController().isLight, isTrue);
    });

    test('starts dark when dark was stored on an earlier visit', () {
      writeStoredDarkTheme(dark: true);
      expect(ThemeController().isLight, isFalse);
    });

    test('toggling stores the choice, choosing light again clears it', () {
      final controller = ThemeController();
      controller.toggle();
      expect(controller.isLight, isFalse);
      expect(readStoredDarkTheme(), isTrue);
      controller.toggle();
      expect(controller.isLight, isTrue);
      expect(readStoredDarkTheme(), isFalse);
    });

    test('notifies once per real change', () {
      final controller = ThemeController();
      var calls = 0;
      controller.addListener(() => calls++);
      controller.setLight(true);
      expect(calls, 0);
      controller.setLight(false);
      expect(calls, 1);
    });
  });

  group('theme', () {
    test('carries the site colours as a theme extension', () {
      expect(
        buildTheme(SiteColors.dark).extension<SiteColors>(),
        same(SiteColors.dark),
      );
      expect(
        buildTheme(SiteColors.light).extension<SiteColors>(),
        same(SiteColors.light),
      );
    });

    test('colours blend smoothly between dark and light', () {
      final half = SiteColors.dark.lerp(SiteColors.light, 0.5);
      expect(half.bg, Color.lerp(SiteColors.dark.bg, SiteColors.light.bg, 0.5));
    });

    testWidgets('the toggle in the top bar switches the whole site', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!);
      Brightness shown() =>
          Theme.of(tester.element(find.byType(ThemeToggle))).brightness;
      expect(shown(), Brightness.dark);

      await tapThemeToggle(tester);
      await tester.pumpAndSettle();
      expect(shown(), Brightness.light);
      expect(
        ThemeScope.of(tester.element(find.byType(ThemeToggle))).isLight,
        isTrue,
      );

      await tapThemeToggle(tester);
      await tester.pumpAndSettle();
      expect(shown(), Brightness.dark);
    });
  });
}
