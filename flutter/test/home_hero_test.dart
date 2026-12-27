import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/content/site.dart';
import 'package:sajon_portfolio/design/breakpoints.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/project_colour.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/pages/home/app_reel.dart';
import 'package:sajon_portfolio/pages/home/call_screen.dart';
import 'package:sajon_portfolio/pages/home/hero_section.dart';
import 'package:sajon_portfolio/pages/home/reel_motion.dart';
import 'package:sajon_portfolio/platform/dom.dart';
import 'package:sajon_portfolio/shell/bottom_bar.dart';
import 'package:sajon_portfolio/shell/top_bar.dart';
import 'package:sajon_portfolio/showcase/studio_clock.dart';
import 'package:sajon_portfolio/widgets/buttons.dart';
import 'package:sajon_portfolio/widgets/glass.dart';
import 'package:sajon_portfolio/widgets/pinned_steps.dart';
import 'package:sajon_portfolio/widgets/reveal.dart';
import 'package:sajon_portfolio/widgets/screen_shot.dart';
import 'package:sajon_portfolio/widgets/stretch_title.dart';
import 'package:url_launcher/link.dart';

import 'support/pump_site.dart';

/// The hero alone in the real theme, on a page that scrolls. With [showAll] off its own entrance
/// rules decide.
Future<void> _pumpHero(
  WidgetTester tester, {
  Size size = const Size(1440, 900),
  bool light = true,
  bool showAll = true,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    RevealScope(
      showAll: showAll,
      child: MaterialApp(
        theme: buildTheme(light ? SiteColors.light : SiteColors.dark),
        home: const Material(
          child: SingleChildScrollView(child: HeroSection()),
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  }
}

ReelMotion _motion(WidgetTester tester) =>
    tester.widget<AppReel>(find.byType(AppReel)).motion;

int _front(WidgetTester tester) => _motion(tester).front.value;

/// Goes on to screen [index], the way the arrow does.
Future<void> _show(WidgetTester tester, int index) async {
  final motion = _motion(tester);
  while (motion.front.value != index) {
    motion.step(1);
  }
  await tester.pumpAndSettle();
}

Finder get _phone => find.byType(AppReel);
Finder _screen(int index) => find.byWidgetPredicate(
  (w) => w is ReelScreen && w.index == index,
  skipOffstage: false,
);

Finder get _next => find.bySemanticsLabel(HomeCopy.reelNext);
Finder get _previous => find.bySemanticsLabel(HomeCopy.reelPrevious);

/// A place on the phone that is no button and no link of the call.
Offset _grip(WidgetTester tester) =>
    tester.getRect(_phone).topCenter + const Offset(0, 90);

ScrollPosition _page(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

/// What holds the hero while the page scrolls.
RenderPinned _pinned(WidgetTester tester) => tester.renderObject<RenderPinned>(
  find
      .byElementPredicate((element) => element.renderObject is RenderPinned)
      .first,
);

/// Everything a screen reader finds on the page right now.
List<String> _spoken(WidgetTester tester) {
  final labels = <String>[];
  void visit(SemanticsNode node) {
    if (node.label.isNotEmpty) {
      labels.add(node.label);
    }
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(
    tester.binding.renderViews.single.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  return labels;
}

/// The links of the caption that can be seen right now.
Iterable<String> _shownLinks(WidgetTester tester) sync* {
  final links = find.descendant(
    of: find.byType(ReelCaption),
    matching: find.byType(Link),
  );
  for (final element in links.evaluate()) {
    var shown = true;
    element.visitAncestorElements((ancestor) {
      final widget = ancestor.widget;
      if (widget is AnimatedOpacity && widget.opacity == 0) {
        shown = false;
      }
      return widget is! ReelCaption;
    });
    if (shown) {
      yield (element.widget as Link).uri.toString();
    }
  }
}

void main() {
  group('Words and links', () {
    testWidgets('the title is one level 1 heading, read as one sentence', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      for (final size in <Size>[
        const Size(390, 844),
        const Size(820, 1180),
        const Size(1440, 900),
      ]) {
        await _pumpHero(tester, size: size);
        final headings = tester
            .widgetList<Semantics>(
              find.descendant(
                of: find.byType(HeroSection),
                matching: find.byWidgetPredicate(
                  (w) => w is Semantics && w.properties.headingLevel != null,
                ),
              ),
            )
            .toList();
        expect(headings.map((h) => h.properties.headingLevel), <int>[1]);
        expect(headings.single.properties.label, HomeCopy.headline);
        expect(find.bySemanticsLabel(HomeCopy.headline), findsOneWidget);
        expect(find.text(HomeCopy.lede), findsOneWidget);
      }
      semantics.dispose();
    });

    testWidgets('the two buttons are real links to Contact and Work', (
      tester,
    ) async {
      await _pumpHero(tester);
      String hrefOf(Type button) => tester
          .widget<Link>(
            find.descendant(
              of: find.byType(button),
              matching: find.byType(Link),
            ),
          )
          .uri
          .toString();
      expect(hrefOf(PrimaryButton), contactPath);
      expect(hrefOf(GhostButton), '/work/');
      expect(find.widgetWithText(PrimaryButton, 'Start a project'), findsOne);
      expect(find.widgetWithText(GhostButton, 'See my work'), findsOne);
    });

    testWidgets('the phone holds the call and then every app of heroApps', (
      tester,
    ) async {
      await _pumpHero(tester);
      expect(kReelScreens, heroApps.length + 1);
      expect(
        find.descendant(of: _screen(0), matching: find.byType(CallScreen)),
        findsOneWidget,
      );
      for (final (i, app) in heroApps.indexed) {
        final picture = find.descendant(
          of: _screen(i + 1),
          matching: find.byType(ScreenPicture),
        );
        expect(tester.widget<ScreenPicture>(picture).asset, app.screen);
      }
    });
  });

  group('First screen', () {
    for (final size in <Size>[
      const Size(1180, 820),
      const Size(1280, 720),
      const Size(1366, 768),
      const Size(1440, 900),
      const Size(1920, 1080),
    ]) {
      testWidgets(
        '$size: fills the window, words left and a whole phone right',
        (tester) async {
          await _pumpHero(tester, size: size);
          final block = tester.getRect(find.byType(Ground));
          expect(block.bottom, inInclusiveRange(size.height - 40, size.height));

          final phone = tester.getRect(_phone);
          expect(phone.bottom, lessThan(block.bottom));
          expect(phone.center.dx, greaterThan(size.width * 0.6));
          // The phone is the picture of this screen, not a detail of it.
          expect(phone.height, greaterThan(size.height * 0.72));

          for (final words in <Finder>[
            find.byType(StretchTitle),
            find.text(HomeCopy.lede),
            find.byType(PrimaryButton),
            find.byType(GhostButton),
            find.byType(ReelCaption),
          ]) {
            final rect = tester.getRect(words);
            expect(rect.right, lessThan(phone.left));
            expect(rect.bottom, lessThan(block.bottom));
          }
        },
      );
    }

    testWidgets('an upright tablet: the title over all, a whole phone right', (
      tester,
    ) async {
      for (final size in <Size>[
        const Size(744, 1133),
        const Size(820, 1180),
        const Size(1024, 1366),
      ]) {
        await _pumpHero(tester, size: size);
        final title = tester.getRect(find.byType(StretchTitle));
        final phone = tester.getRect(_phone);
        expect(title.right, greaterThan(phone.right));
        expect(title.bottom, lessThan(phone.top));
        expect(phone.bottom, lessThan(size.height));
        expect(
          tester.getRect(find.byType(ReelCaption)).right,
          lessThan(phone.left),
        );
      }
    });

    for (final (size, share) in <(Size, double)>[
      (const Size(360, 800), 200),
      (const Size(390, 844), 250),
      (const Size(430, 932), 300),
    ]) {
      testWidgets('$size: the phone shows under the buttons, above the bar', (
        tester,
      ) async {
        await _pumpHero(tester, size: size);
        final bar =
            size.height -
            SiteLayout.fromWidth(
              size.width,
              height: size.height,
            ).bottomBarHeight;
        final first = tester.getRect(find.byType(PrimaryButton));
        final second = tester.getRect(find.byType(GhostButton));
        expect(second.top, first.top, reason: 'both buttons on one line');
        final phone = tester.getRect(_phone);
        expect(phone.top, greaterThan(first.bottom));
        expect(bar - phone.top, greaterThan(share));
        // The thumb scrolls. There is no room for arrows, and no need.
        expect(find.byType(ReelArrow), findsNothing);
      });
    }

    testWidgets('the two arrows stand beside the phone, one over the other', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      for (final size in <Size>[
        const Size(744, 1133),
        const Size(1024, 768),
        const Size(1440, 900),
      ]) {
        await _pumpHero(tester, size: size);
        final phone = tester.getRect(_phone);
        final up = tester.getRect(_previous);
        final down = tester.getRect(_next);
        expect(up.left, greaterThanOrEqualTo(phone.right));
        expect(up.right, lessThan(size.width - 16));
        expect(down.left, up.left);
        expect(down.top, greaterThan(up.bottom));
        expect((up.top + down.bottom) / 2, closeTo(phone.center.dy, 1));
      }
      semantics.dispose();
    });

    testWidgets('the caption never covers the words of the call', (
      tester,
    ) async {
      for (final entry in kDevices.entries) {
        await _pumpHero(tester, size: entry.value);
        final caption = tester.getRect(find.byType(ReelCaption));
        for (final label in <String>[HomeCopy.callWork, HomeCopy.callStart]) {
          final words = tester.getRect(
            find.descendant(
              of: find.byType(CallScreen),
              matching: find.text(label),
            ),
          );
          expect(caption.overlaps(words), isFalse, reason: entry.key);
        }
      }
    });

    testWidgets('a phone on its side: title left, a whole phone right', (
      tester,
    ) async {
      const size = Size(844, 390);
      await _pumpHero(tester, size: size);
      final title = tester.getRect(find.byType(StretchTitle));
      final phone = tester.getRect(_phone);
      expect(title.right, lessThan(phone.left));
      expect(phone.bottom, lessThanOrEqualTo(size.height));
      expect(
        tester.getRect(find.byType(PrimaryButton)).bottom,
        lessThan(size.height),
      );
    });

    testWidgets('every line of the title ends at the same edge', (
      tester,
    ) async {
      for (final entry in kDevices.entries) {
        await _pumpHero(tester, size: entry.value);
        final room = tester.getRect(find.byType(StretchTitle)).width;
        final lines = find.descendant(
          of: find.byType(StretchTitle),
          matching: find.byType(Text),
        );
        expect(lines, findsAtLeast(2));
        for (var i = 0; i < lines.evaluate().length; i++) {
          expect(
            tester.getSize(lines.at(i)).width,
            inInclusiveRange(room * 0.97, room),
            reason: '${entry.key}, line $i',
          );
        }
      }
    });
  });

  group('Every screen', () {
    for (final entry in kDevices.entries) {
      for (final light in <bool>[true, false]) {
        testWidgets('${entry.key}, ${light ? 'light' : 'dark'}', (
          tester,
        ) async {
          await _pumpHero(tester, size: entry.value, light: light);
          expect(tester.takeException(), isNull);
          for (var i = 1; i <= kReelScreens; i++) {
            _motion(tester).step(1);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'screen $i');
          }
          expect(_front(tester), 0);
        });
      }
    }

    for (final width in <double>[360, 1280]) {
      testWidgets('text at 200 per cent, $width wide', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pumpHero(tester, size: Size(width, 800));
        expect(tester.takeException(), isNull);
        for (var i = 0; i < kReelScreens; i++) {
          _motion(tester).step(1);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  });

  group('By hand', () {
    testWidgets('the arrows go one screen on and one back, round and round', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpHero(tester);
      for (var i = 1; i <= kReelScreens; i++) {
        await tester.tap(_next);
        await tester.pumpAndSettle();
        expect(_front(tester), i % kReelScreens);
      }
      await tester.tap(_previous);
      await tester.pumpAndSettle();
      expect(_front(tester), kReelScreens - 1);
      for (final arrow in <Finder>[_next, _previous]) {
        final size = tester.getSize(arrow);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      semantics.dispose();
    });

    testWidgets('a click on an app opens its project, with a small slip too', (
      tester,
    ) async {
      for (final slip in <Offset>[Offset.zero, const Offset(2, 0)]) {
        final router = await pumpSite(tester, size: const Size(1440, 900));
        await _show(tester, 1);
        final gesture = await tester.startGesture(
          _grip(tester),
          kind: PointerDeviceKind.mouse,
        );
        await gesture.moveBy(slip);
        await gesture.up();
        await settleAfterLink(tester);
        expect(
          '${locationOf(router)}/',
          projectBySlug(heroApps.first.slug)!.path,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('the arrow keys work from an arrow button', (tester) async {
      await _pumpHero(tester);
      // Tab: the two main buttons, then the first arrow.
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(_front(tester), 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(_front(tester), kReelScreens - 1);

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(_front(tester), kReelScreens - 1, reason: 'nothing has the focus');
    });

    testWidgets('leaving the page while the screens move is fine', (
      tester,
    ) async {
      await _pumpHero(tester);
      _motion(tester).step(1);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });

    testWidgets('the same app stays on the phone when the window changes', (
      tester,
    ) async {
      await _pumpHero(tester);
      await _show(tester, 2);
      for (final size in <Size>[
        const Size(390, 844),
        const Size(820, 1180),
        const Size(844, 390),
        const Size(1440, 900),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(_front(tester), 2, reason: '$size');
        expect(tester.takeException(), isNull, reason: '$size');
      }
    });
  });

  group('By the scroll of the page', () {
    /// The page at [step], counted from where it holds the hero.
    Future<void> scrollTo(WidgetTester tester, double step) async {
      final pinned = _pinned(tester);
      final each = PinnedSteps.eachFor(tester.view.physicalSize.height);
      _page(tester).jumpTo(pinned.heldFrom + step * each);
      await tester.pumpAndSettle();
    }

    for (final size in <Size>[
      const Size(360, 640),
      const Size(390, 844),
      const Size(820, 1180),
      const Size(1024, 768),
      const Size(1440, 900),
      const Size(2560, 1300),
    ]) {
      testWidgets(
        '$size: app after app while the hero stands still, and back',
        (tester) async {
          await pumpSite(tester, size: size);
          await scrollTo(tester, 0);
          final held = tester.getRect(_phone);
          for (var step = 1; step < kReelScreens; step++) {
            await scrollTo(tester, step.toDouble());
            expect(_front(tester), step);
            expect(_motion(tester).place.value, step);
            expect(tester.getRect(_phone), held, reason: 'step $step');
            // Nothing of the next part of the page is seen yet.
            expect(
              tester.getRect(find.byType(Ground).first).bottom,
              greaterThan(size.height - 20),
            );
          }
          for (var step = kReelScreens - 2; step >= 0; step--) {
            await scrollTo(tester, step.toDouble());
            expect(_front(tester), step);
            expect(tester.getRect(_phone), held);
          }
          // After the last app the page goes on.
          await scrollTo(tester, kReelScreens + 0.5);
          expect(tester.getRect(_phone).top, lessThan(held.top - 200));
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('on a phone the whole phone and its caption stand between the '
        'two bars', (tester) async {
      for (final size in <Size>[
        const Size(390, 760),
        const Size(390, 844),
        const Size(430, 932),
      ]) {
        await pumpSite(tester, size: size);
        await scrollTo(tester, 2);
        expect(
          tester.getRect(_phone).top,
          greaterThan(tester.getRect(find.byType(TopBar)).bottom - 14),
        );
        expect(
          tester.getRect(find.byType(ReelCaption)).bottom,
          lessThan(tester.getRect(find.byType(BottomBar)).top),
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a wheel or a finger on the phone scrolls the page', (
      tester,
    ) async {
      await pumpSite(tester, size: const Size(1440, 900));
      final wheel = TestPointer(7, PointerDeviceKind.mouse)
        ..hover(_grip(tester));
      for (var i = 0; i < 4; i++) {
        await tester.sendEventToBinding(wheel.scroll(const Offset(0, 100)));
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.pumpAndSettle();
      expect(_page(tester).pixels, 400);
      expect(_front(tester), 1);
      expect(_motion(tester).place.value, 1);

      await tester.dragFrom(_grip(tester), const Offset(0, 400));
      await tester.pumpAndSettle();
      // A finger moves a little before a drag begins.
      expect(_page(tester).pixels, lessThan(40));
      expect(_front(tester), 0);
    });

    testWidgets('a small move there and back changes nothing', (tester) async {
      await pumpSite(tester, size: const Size(1440, 900));
      await scrollTo(tester, 0.57);
      expect(_front(tester), 1);
      for (final step in <double>[0.52, 0.48, 0.54, 0.46]) {
        await scrollTo(tester, step);
        expect(_front(tester), 1, reason: '$step');
      }
      await scrollTo(tester, 0.4);
      expect(_front(tester), 0);
    });

    testWidgets('a long scroll goes through the screens in one movement', (
      tester,
    ) async {
      await pumpSite(tester, size: const Size(1440, 900));
      final place = _motion(tester).place;
      final each = PinnedSteps.eachFor(900);
      var last = 0.0;
      for (var i = 1; i <= 40; i++) {
        _page(tester).jumpTo(each * 3 * i / 40);
        await tester.pump(const Duration(milliseconds: 16));
        expect(place.value - last, greaterThan(-0.0001), reason: 'never back');
        expect(place.value - last, lessThan(0.25), reason: 'no jump');
        last = place.value;
      }
      await tester.pumpAndSettle();
      expect(place.value, 3);
    });

    testWidgets('goes on from the app that the arrows have shown', (
      tester,
    ) async {
      await pumpSite(tester, size: const Size(1440, 900));
      await _show(tester, 3);
      await scrollTo(tester, 1);
      expect(_front(tester), 4);
      await scrollTo(tester, 5);
      expect(_front(tester), 2, reason: 'round the end');
    });

    testWidgets('another window size is no step', (tester) async {
      await pumpSite(tester, size: const Size(1440, 900));
      await scrollTo(tester, 2);
      for (final size in <Size>[
        const Size(1440, 700),
        const Size(1440, 1000),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(_front(tester), 2, reason: '$size');
      }
    });

    testWidgets('Back opens the page with the app that was there', (
      tester,
    ) async {
      final router = await pumpSite(tester, size: const Size(1440, 900));
      await scrollTo(tester, 3);
      expect(_front(tester), 3);
      unawaited(router.push('/about/'));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      expect(_front(tester), 3);
      expect(_motion(tester).place.value, 3);
    });

    testWidgets('a flat window and a very tall one are never held', (
      tester,
    ) async {
      for (final size in <Size>[const Size(844, 390), const Size(1280, 4000)]) {
        await pumpSite(tester, size: size);
        expect(
          tester.getSize(find.byType(HeroSection)).height,
          _pinned(tester).child!.size.height,
          reason: '$size',
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a scroll builds nothing and paints no part of the hero', (
      tester,
    ) async {
      await pumpSite(tester, size: const Size(1440, 900));
      final built = <String>[];
      debugOnRebuildDirtyWidget = (element, _) {
        if (element.findAncestorWidgetOfExactType<HeroSection>() != null) {
          built.add('${element.widget.runtimeType}');
        }
      };
      for (var i = 1; i <= 15; i++) {
        _page(tester).jumpTo(i * 12);
        await tester.pump(const Duration(milliseconds: 16));
      }
      debugOnRebuildDirtyWidget = null;
      expect(built, isEmpty);
    });
  });

  group('By itself', () {
    setUp(() => studioHoldStill = false);
    tearDown(() => studioHoldStill = true);

    /// Long enough for one screen to come, and to stand still again.
    Future<void> wait(WidgetTester tester, Duration time) async {
      await tester.pump(time);
      await tester.pumpAndSettle();
    }

    const turn = Duration(milliseconds: 4700);

    testWidgets('the next app comes every few seconds, all the way round', (
      tester,
    ) async {
      await _pumpHero(tester);
      final front = _motion(tester).front;
      final seen = <int>[];
      final times = <int>[];
      var now = 0;
      front.addListener(() {
        seen.add(front.value);
        times.add(now);
      });
      for (; seen.length < kReelScreens; now += 100) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(now, lessThan(60000), reason: 'the screens stand still');
      }
      expect(seen, <int>[
        for (var i = 1; i <= kReelScreens; i++) i % kReelScreens,
      ]);
      for (var i = 1; i < times.length; i++) {
        expect(times[i] - times[i - 1], inInclusiveRange(4400, 4800));
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('nothing is drawn while a screen stands still', (tester) async {
      await _pumpHero(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the button stops them and starts them again', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpHero(tester);
      final button = tester.getSize(find.byType(ReelPlayButton));
      expect(button.width, greaterThanOrEqualTo(24));
      await tester.tap(find.bySemanticsLabel(HomeCopy.reelPause));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(HomeCopy.reelPause), findsNothing);
      await wait(tester, const Duration(seconds: 30));
      expect(_front(tester), 0);

      await tester.tap(find.bySemanticsLabel(HomeCopy.reelPlay));
      await wait(tester, const Duration(seconds: 1));
      expect(_front(tester), 1);
      await wait(tester, turn);
      expect(_front(tester), 2);
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    });

    testWidgets('after a scroll they wait longer', (tester) async {
      await pumpSite(tester, size: const Size(1440, 900));
      _page(tester).jumpTo(PinnedSteps.eachFor(900));
      await tester.pumpAndSettle();
      expect(_front(tester), 1);
      await tester.pump(const Duration(seconds: 7));
      expect(_front(tester), 1);
      await wait(tester, const Duration(seconds: 3));
      expect(_front(tester), 2);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('they wait while the mouse is on the caption or an arrow', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpHero(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      for (final place in <Offset>[
        tester.getCenter(find.byType(ReelCaption)),
        tester.getCenter(_next),
      ]) {
        final before = _front(tester);
        await mouse.moveTo(place);
        await wait(tester, const Duration(seconds: 20));
        expect(_front(tester), before);
        await mouse.moveTo(Offset.zero);
        await wait(tester, turn);
        expect(_front(tester), before + 1);
      }
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    });

    testWidgets('they wait while the phone is off screen', (tester) async {
      await pumpSite(tester, size: const Size(1440, 900));
      // The hero has just left the window, so it is still built.
      final past = tester.getSize(find.byType(HeroSection)).height + 40;
      _page(tester).jumpTo(past);
      await tester.pumpAndSettle();
      final motion = tester
          .widget<AppReel>(find.byType(AppReel, skipOffstage: false))
          .motion;
      final front = motion.front.value;
      await wait(tester, const Duration(seconds: 30));
      expect(motion.front.value, front);
      _page(tester).jumpTo(0);
      await tester.pumpAndSettle();
      expect(_front(tester), 0);
      await wait(tester, turn);
      expect(_front(tester), 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a screen reader hears a change only after a hand', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpHero(tester);
      bool live(int app) => tester
          .getSemantics(find.bySemanticsLabel(heroApps[app].label))
          .flagsCollection
          .isLiveRegion;
      await wait(tester, turn);
      expect(_front(tester), 1);
      expect(live(0), isFalse);
      await tester.tap(_next);
      await tester.pumpAndSettle();
      expect(live(1), isTrue);
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    });

    testWidgets('with less motion they never do, and a new one only fades', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pumpHero(tester);
      expect(find.byType(ReelPlayButton), findsNothing);
      await wait(tester, const Duration(seconds: 30));
      expect(_front(tester), 0);

      _motion(tester).step(1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(_motion(tester).place.value, 1);
      expect(_motion(tester).fade.value, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(_motion(tester).fade.value, 1);
    });
  });

  group('The app on the phone', () {
    testWidgets('gives its colour, its words and its link', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final size in <Size>[
        const Size(360, 800),
        const Size(820, 1180),
        const Size(1280, 800),
      ]) {
        for (final light in <bool>[true, false]) {
          await _pumpHero(tester, size: size, light: light);
          Color ground() => tester.widget<Ground>(find.byType(Ground)).color;
          final colors = light ? SiteColors.light : SiteColors.dark;
          const hint = '${HomeCopy.reelTitle}. ${HomeCopy.reelHint}';
          await _show(tester, 0);
          expect(ground(), colors.heroGround);
          expect(_shownLinks(tester), isEmpty);
          expect(_spoken(tester), contains(HomeCopy.callLabel));
          expect(_spoken(tester), contains(hint));

          for (final (i, app) in heroApps.indexed) {
            await _show(tester, i + 1);
            final reason = '$size ${app.name}';
            expect(ground(), projectGroundOf(app.slug), reason: reason);
            expect(_shownLinks(tester), <String>[
              projectBySlug(app.slug)!.path,
            ], reason: reason);
            // A screen reader hears this app and none of the others.
            final spoken = _spoken(tester);
            for (final other in heroApps) {
              final times = other == app ? 1 : 0;
              for (final words in <String>[
                other.label,
                other.screenLabel,
                other.link,
              ]) {
                expect(
                  spoken.where((label) => label == words).length,
                  times,
                  reason: '$reason: "$words"',
                );
              }
            }
            expect(spoken, isNot(contains(HomeCopy.callLabel)));
            expect(spoken, isNot(contains(hint)));
          }
        }
      }
      semantics.dispose();
    });

    testWidgets('changes no size and moves no button', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final entry in kDevices.entries) {
        await _pumpHero(tester, size: entry.value);
        List<Rect> places() => <Rect>[
          tester.getRect(find.byType(HeroSection)),
          tester.getRect(_phone),
          tester.getRect(find.byType(ReelCaption)),
          tester.getRect(find.byType(PrimaryButton)),
          for (final arrow in find.byType(ReelArrow).evaluate())
            tester.getRect(find.byWidget(arrow.widget)),
        ];
        final before = places();
        for (var i = 1; i < kReelScreens; i++) {
          _motion(tester).step(1);
          // Also half way.
          await tester.pump(const Duration(milliseconds: 90));
          await tester.pump(const Duration(milliseconds: 90));
          expect(places(), before, reason: '${entry.key}, app $i, moving');
          await tester.pumpAndSettle();
          expect(places(), before, reason: '${entry.key}, app $i');
          // The pane stays clear of the main buttons, and inside the block.
          final pane = tester.getRect(find.byType(Glass));
          for (final button in <Type>[PrimaryButton, GhostButton]) {
            expect(
              pane.top,
              greaterThan(tester.getRect(find.byType(button)).bottom),
              reason: '${entry.key}, app $i, $button',
            );
          }
          expect(
            pane.bottom,
            lessThan(tester.getRect(find.byType(Ground)).bottom),
          );
        }
      }
      semantics.dispose();
    });
  });

  group('The call', () {
    testWidgets('shows who calls, with the portrait on the lower edge', (
      tester,
    ) async {
      await _pumpHero(tester);
      Finder inCall(Finder finder) =>
          find.descendant(of: find.byType(CallScreen), matching: finder);
      expect(inCall(find.text(site.name)), findsOneWidget);
      expect(inCall(find.text(HomeCopy.callRole)), findsOneWidget);
      final screen = tester.getRect(find.byType(CallScreen));
      final photo = tester.getRect(inCall(find.byType(Image)));
      expect(photo.bottom, closeTo(screen.bottom, 0.5));
      // Large, and its own cut sides lie outside the screen.
      expect(photo.left, lessThan(screen.left));
      expect(photo.right, greaterThan(screen.right));
      expect(photo.height, greaterThan(screen.height * 0.6));
      // The head stays clear of the words.
      expect(
        photo.top + photo.height * CallScreen.hair,
        greaterThan(
          tester.getRect(inCall(find.text(HomeCopy.callRole))).bottom,
        ),
      );
    });

    testWidgets('its buttons work with a pointer only', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpHero(tester);
      final links = find.descendant(
        of: find.byType(CallScreen),
        matching: find.byType(Link),
      );
      expect(
        tester.widgetList<Link>(links).map((link) => link.uri.toString()),
        <String>['/work/', contactPath],
      );
      expect(_spoken(tester), contains(HomeCopy.primaryCta));
      expect(_spoken(tester), isNot(contains(HomeCopy.callWork)));
      expect(_spoken(tester), isNot(contains(HomeCopy.callStart)));

      // Tab goes round without ever stopping inside the phone.
      for (var i = 0; i < 12; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focused = FocusManager.instance.primaryFocus?.context;
        expect(focused, isNotNull);
        expect(focused!.findAncestorWidgetOfExactType<ReelScreen>(), isNull);
      }
      semantics.dispose();
    });

    for (final (label, page) in <(String, String)>[
      (HomeCopy.callStart, '/contact'),
      (HomeCopy.callWork, '/work'),
    ]) {
      testWidgets('$label opens $page', (tester) async {
        final router = await pumpSite(tester, size: const Size(1440, 900));
        await tester.tap(
          find.descendant(
            of: find.byType(CallScreen),
            matching: find.text(label),
          ),
        );
        await settleAfterLink(tester);
        expect(locationOf(router), startsWith(page));
      });
    }
  });

  group('First paint', () {
    tearDown(() => debugSetShellCovers(covers: false));

    /// How wide the letters of the first line are drawn right now.
    double stretch(WidgetTester tester) => tester
        .widget<Text>(
          find
              .descendant(
                of: find.byType(StretchTitle),
                matching: find.byType(Text),
              )
              .first,
        )
        .style!
        .fontVariations!
        .firstWhere((v) => v.axis == 'wdth')
        .value;

    testWidgets('the title opens once the visitor can see it', (tester) async {
      debugSetShellCovers(covers: true);
      await _pumpHero(
        tester,
        size: const Size(820, 1180),
        showAll: false,
        settle: false,
      );
      await tester.pump(const Duration(seconds: 2));
      expect(stretch(tester), 50);
      debugFireAppShown();
      await tester.pumpAndSettle();
      expect(stretch(tester), greaterThan(100));

      // Only once: another window does not close it again.
      tester.view.physicalSize = const Size(768, 1024);
      await tester.pump();
      expect(stretch(tester), greaterThan(100));
    });

    testWidgets('the page is told once, when the portrait is loaded', (
      tester,
    ) async {
      final before = debugFirstScreenAnnouncements();
      await _pumpHero(tester, showAll: false);
      await settleImages(tester);
      expect(debugFirstScreenAnnouncements(), before + 1);
      // Not again when the window changes.
      tester.view.physicalSize = const Size(390, 844);
      await settleImages(tester);
      expect(debugFirstScreenAnnouncements(), before + 1);
    });
  });
}
