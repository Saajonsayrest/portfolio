import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/design/theme_controller.dart';
import 'package:sajon_portfolio/shell/theme_toggle.dart';
import 'package:sajon_portfolio/showcase/theme_reveal.dart';

import 'support/pump_site.dart';

const Key _reveal = ValueKey<String>('theme-reveal');

bool _lightNow(WidgetTester tester) =>
    ThemeScope.of(tester.element(find.byType(ThemeToggle))).isLight;

void main() {
  group('Theme reveal', () {
    testWidgets(
      'the old look stays on top as a picture while a circle grows, then goes',
      (tester) async {
        await pumpSite(tester, size: kSizes['1280']!);
        expect(find.byKey(_reveal), findsNothing);

        await tapThemeToggle(tester);
        // The theme has changed for real, and the old look is drawn above it.
        expect(_lightNow(tester), isTrue);
        expect(find.byKey(_reveal), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(_reveal), findsOneWidget);

        await tester.pump(kThemeRevealDuration);
        await tester.pump();
        expect(find.byKey(_reveal), findsNothing);
      },
    );

    testWidgets('the picture never takes a tap from the page', (tester) async {
      await pumpSite(tester, size: kSizes['1280']!);
      await tapThemeToggle(tester);
      expect(find.byKey(_reveal), findsOneWidget);
      // The toggle is under the picture and still works.
      await tester.tap(find.byType(ThemeToggle));
      await tester.pump();
      expect(_lightNow(tester), isFalse);
      await tester.pumpAndSettle();
    });

    testWidgets('reduced motion fades the picture out, in less time', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await pumpSite(tester, size: kSizes['1280']!);
      await tapThemeToggle(tester);
      expect(find.byKey(_reveal), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(find.byKey(_reveal), findsNothing);
      expect(_lightNow(tester), isTrue);
    });

    testWidgets('the circle starts at the toggle', (tester) async {
      await pumpSite(tester, size: kSizes['1280']!);
      final toggle = tester.getCenter(find.byType(ThemeToggle));
      await tapThemeToggle(tester);
      final paint = tester.widget<CustomPaint>(find.byKey(_reveal));
      expect((paint.painter! as RevealPainter).origin, toggle);
      await tester.pumpAndSettle();
    });

    test('the hole starts at nothing and ends past the farthest corner', () {
      const window = Size(1000, 600);
      const origin = Offset(900, 30);
      expect(revealRadius(t: 0, window: window, origin: origin), 0);
      final end = revealRadius(t: 1, window: window, origin: origin);
      // The farthest corner is the bottom left one.
      expect(end, greaterThan((const Offset(0, 600) - origin).distance));
      expect(end, lessThan((const Offset(0, 600) - origin).distance + 5));
      expect(
        revealRadius(t: 0.5, window: window, origin: origin),
        closeTo(end / 2, 0.001),
      );
    });

    testWidgets('with the reveal switched off the theme changes at once', (
      tester,
    ) async {
      final controller = ThemeController(initialLight: false);
      await tester.pumpWidget(
        ThemeScope(
          controller: controller,
          child: MaterialApp(
            builder: (context, child) =>
                ThemeReveal(enabled: false, child: child!),
            home: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => ThemeReveal.switchTheme(context),
                  child: const Text('flip'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('flip'));
      await tester.pump();
      expect(controller.isLight, isTrue);
      expect(find.byKey(_reveal), findsNothing);
    });

    testWidgets('without the reveal around it the theme still changes', (
      tester,
    ) async {
      final controller = ThemeController(initialLight: false);
      await tester.pumpWidget(
        ThemeScope(
          controller: controller,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => ThemeReveal.switchTheme(context),
                  child: const Text('flip'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('flip'));
      await tester.pump();
      expect(controller.isLight, isTrue);
    });
  });
}
