import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sajon_portfolio/app.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/theme_controller.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/router/page_ground.dart';
import 'package:sajon_portfolio/router/router.dart';
import 'package:sajon_portfolio/router/transitions.dart';
import 'package:sajon_portfolio/widgets/pop_from.dart';
import 'package:sajon_portfolio/widgets/pressable.dart';
import 'package:sajon_portfolio/widgets/reveal.dart';

// A page change once let the words of the old page shine through the new one. Now the colour of the
// new page covers the old one completely before the new page exists.
void main() {
  Future<GoRouter> pumpApp(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = buildRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      SiteApp(
        router: router,
        themeController: ThemeController(initialLight: true),
      ),
    );
    await _run(tester, 1500);
    return router;
  }

  const sizes = <String, Size>{
    'a phone': Size(390, 844),
    'a laptop': Size(1440, 900),
  };

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('on $name the new page is only built behind its full colour', (
      tester,
    ) async {
      final router = await pumpApp(tester, size);
      expect(find.byType(PageTurn), findsOneWidget);
      expect(_colour, findsNothing, reason: 'no colour at rest');

      router.go('/work/wipray/');
      await tester.pump();
      await tester.pump();

      var grew = false;
      var pageCame = false;
      for (var ms = 0; ms < 1200; ms += 16) {
        await tester.pump(const Duration(milliseconds: 16));
        final turns = find.byType(PageTurn).evaluate().toList();
        final hasNew = _hasPage(turns.last);
        if (turns.length == 2) {
          grew = true;
          if (hasNew) {
            expect(_cover(tester, turns.last), 1, reason: '$ms ms');
          }
        }
        pageCame |= hasNew;
      }
      expect(grew, isTrue);
      expect(pageCame, isTrue);
      expect(find.byType(PageTurn), findsOneWidget);
      expect(_colour, findsNothing, reason: 'the colour is gone at the end');
    });

    testWidgets('on $name what is in view arrives with the page, once', (
      tester,
    ) async {
      final router = await pumpApp(tester, size);
      router.go('/about/');
      await tester.pump();
      await tester.pump();
      // Just after the colour has covered the window, while the page comes out of it.
      await _run(tester, kPageCover.inMilliseconds + 180);
      expect(find.byType(PageTurn), findsOneWidget);
      for (final element in find.byType(Reveal).evaluate()) {
        final box = element.renderObject! as RenderBox;
        if (box.localToGlobal(Offset.zero).dy > size.height - 80) {
          continue;
        }
        final place = tester.widget<Transform>(
          find
              .descendant(of: _of(element), matching: find.byType(Transform))
              .first,
        );
        expect(place.transform.getTranslation().y, 0);
      }
      await _run(tester, 1000);
    });
  }

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('on $name Services grows out of the Services button', (
      tester,
    ) async {
      await pumpApp(tester, size);
      // The page stands still for a while first. The start was once lost then, and the colour came
      // out of the middle of the window.
      await tester.pump(const Duration(seconds: 5));
      final button = find.ancestor(
        of: find.text('Services').hitTestable(),
        matching: find.byType(Pressable),
      );
      final shape = tester.getRect(button.first);
      LastPressed.note(tester.element(button.first), shape.height / 2);
      GoRouter.of(tester.element(button.first)).go('/services/');
      await tester.pump();
      await tester.pump();
      final before = _shape(tester);
      expect(
        before.outerRect.center,
        offsetMoreOrLessEquals(shape.center, epsilon: 1),
      );
      expect(
        before.width,
        moreOrLessEquals(shape.width, epsilon: 6),
        reason: 'it starts as the button',
      );
      var last = before.width;
      for (var ms = 0; ms < 240; ms += 16) {
        await tester.pump(const Duration(milliseconds: 16));
        final now = _shape(tester);
        expect(
          now.outerRect.center,
          offsetMoreOrLessEquals(shape.center, epsilon: 1),
        );
        expect(now.width, greaterThanOrEqualTo(last));
        last = now.width;
      }
      await _run(tester, 1500);
      expect(find.byType(PageTurn), findsOneWidget);
    });
  }

  testWidgets('a press on something large opens from the touched spot', (
    tester,
  ) async {
    final router = await pumpApp(tester, const Size(390, 844));
    // An empty spot, so the touch itself opens nothing.
    final touch = await tester.startGesture(const Offset(2, 300));
    await touch.up();
    router.go('/about/');
    await tester.pump();
    await tester.pump();
    expect(
      _shape(tester).outerRect.center,
      offsetMoreOrLessEquals(const Offset(2, 300)),
    );
    await _run(tester, 1500);
  });

  test('the shape covers every corner in the end, from anywhere', () {
    const size = Size(1440, 900);
    for (final from in <RRect>[
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(700, 30, 96, 44),
        const Radius.circular(22),
      ),
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 880, 20, 20),
        const Radius.circular(4),
      ),
      RRect.fromRectAndRadius(const Offset(720, 450) & Size.zero, Radius.zero),
    ]) {
      final end = PopFrom(kAlwaysCompleteAnimation, origin: from).getClip(size);
      for (final corner in <Offset>[
        const Offset(0.1, 0.1),
        Offset(size.width - 0.1, 0.1),
        Offset(0.1, size.height - 0.1),
        Offset(size.width - 0.1, size.height - 0.1),
      ]) {
        expect(end.contains(corner), isTrue, reason: '$from $corner');
      }
    }
  });

  testWidgets('every page starts with the colour it arrives in', (
    tester,
  ) async {
    final router = await pumpApp(tester, const Size(1440, 900));
    for (final meta in siteRoutes) {
      router.go(meta.path);
      await tester.pump();
      await _run(tester, 1500);
      final page = find.byType(PageTurn);
      expect(page, findsOneWidget, reason: meta.path);
      // The wide block at the top of the page.
      Color? found;
      for (final element
          in find
              .descendant(of: page, matching: find.byType(Ground))
              .evaluate()) {
        final box = element.renderObject! as RenderBox;
        if (box.localToGlobal(Offset.zero).dy < 90 && box.size.width > 900) {
          found = (element.widget as Ground).color;
          break;
        }
      }
      expect(found, pageGround(SiteColors.light, meta.path), reason: meta.path);
    }
  });

  testWidgets('two quick changes end on the last page, and nothing is left', (
    tester,
  ) async {
    final router = await pumpApp(tester, const Size(390, 844));
    router.go('/services/');
    await tester.pump();
    await _run(tester, 100);
    router.go('/about/');
    await tester.pump();
    await _run(tester, 2000);
    expect(find.byType(PageTurn), findsOneWidget);
    expect(_hasPage(find.byType(PageTurn).evaluate().single), isTrue);
    expect(_colour, findsNothing);
  });

  testWidgets('with reduced motion nothing grows', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final router = await pumpApp(tester, const Size(390, 844));
    router.go('/services/');
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(_cover(tester, find.byType(PageTurn).evaluate().last), 1);
    await _run(tester, 1000);
    expect(find.byType(PageTurn), findsOneWidget);
    expect(_colour, findsNothing);
  });
}

/// The colour of a page change.
final Finder _colour = find.byWidgetPredicate(
  (widget) => switch (widget) {
    ClipRRect(clipper: PopFrom()) => true,
    _ => false,
  },
);

/// The shape of that colour right now.
RRect _shape(WidgetTester tester) => tester
    .widget<ClipRRect>(_colour)
    .clipper!
    .getClip(tester.view.physicalSize);

Finder _of(Element element) => find.byElementPredicate((e) => e == element);

/// Lets [ms] pass in frames. Parts of the site never stand still, so `pumpAndSettle` cannot be used.
Future<void> _run(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 40) {
    await tester.pump(const Duration(milliseconds: 40));
  }
}

bool _hasPage(Element turn) => find
    .descendant(of: _of(turn), matching: find.byType(Scrollable))
    .evaluate()
    .isNotEmpty;

/// How solid the colour of [turn] is when it covers the whole window, and 0 when it does not.
double _cover(WidgetTester tester, Element turn) {
  final clip = find.descendant(of: _of(turn), matching: _colour);
  if (clip.evaluate().isEmpty) {
    return 0;
  }
  final size = tester.view.physicalSize;
  final shape = _shape(tester);
  final whole = <Offset>[
    const Offset(0.1, 0.1),
    Offset(size.width - 0.1, 0.1),
    Offset(0.1, size.height - 0.1),
    Offset(size.width - 0.1, size.height - 0.1),
  ].every(shape.contains);
  final fade = tester.widget<FadeTransition>(
    find.ancestor(of: clip, matching: find.byType(FadeTransition)).first,
  );
  return whole ? fade.opacity.value : 0;
}
