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

/// Whether [element] is one of several that take turns, and not the one that is seen now.
bool _waits(Element element) {
  var waits = false;
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    waits = widget is AnimatedOpacity && widget.opacity == 0;
    return !waits && widget is! HeroSection;
  });
  return waits;
}

/// The [type] that is seen right now, of all that take turns.
Finder _seen(Type type) => find.byElementPredicate(
  (element) => element.widget.runtimeType == type && !_waits(element),
);

/// The links beside or under the phone that can be seen right now and lead to one project.
Iterable<String> _shownLinks(WidgetTester tester) =>
    <String>[
      for (final element in _seen(Link).evaluate())
        if (element.findAncestorWidgetOfExactType<AppReel>() == null)
          (element.widget as Link).uri.toString(),
    ].where(
      (href) =>
          href.startsWith('/apps/') ||
          href.startsWith('/work/') && href != '/work/',
    );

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
        // Beside a phone, the name of each app is read as the headline as well. Only one of them is
        // there for a screen reader at a time, and nobody sees the headline twice.
        expect(find.text(HomeCopy.headline), findsNothing);
        expect(headings.first.properties.headingLevel, 1);
        expect(headings.first.properties.label, HomeCopy.headline);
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
            find.descendant(of: _seen(button), matching: find.byType(Link)),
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
            _seen(StretchTitle),
            find.text(HomeCopy.lede),
            find.byType(PrimaryButton),
            _seen(GhostButton),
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
        final title = tester.getRect(_seen(StretchTitle));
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
      final title = tester.getRect(_seen(StretchTitle));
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
        final room = tester.getRect(_seen(StretchTitle)).width;
        final lines = find.descendant(
          of: _seen(StretchTitle),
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

    testWidgets('on a phone nothing of the words looks out over the top bar '
        'while the phone is held', (tester) async {
      await pumpSite(tester, size: const Size(390, 844));
      double seen() => tester
          .widget<AnimatedOpacity>(
            find
                .ancestor(
                  of: find.text(HomeCopy.lede, skipOffstage: false),
                  matching: find.byType(AnimatedOpacity),
                )
                .first,
          )
          .opacity;
      expect(seen(), 1);
      // An app that the arrows bring takes no words away.
      await _show(tester, 1);
      expect(seen(), 1);
      await scrollTo(tester, 1);
      expect(seen(), 0);
      _page(tester).jumpTo(0);
      await tester.pumpAndSettle();
      expect(seen(), 1);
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
      // One movement of the hand is one app (test/one_step_test.dart).
      expect(_page(tester).pixels, PinnedSteps.eachFor(900));
      expect(_front(tester), 1);
      expect(_motion(tester).place.value, 1);

      await tester.dragFrom(_grip(tester), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(_page(tester).pixels, 0);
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

    testWidgets('goes on from the app that the arrows have shown, and ends on '
        'the last one', (tester) async {
      await pumpSite(tester, size: const Size(1440, 900));
      await _show(tester, 3);
      await scrollTo(tester, 1);
      expect(_front(tester), 4);
      await scrollTo(tester, kReelScreens - 1);
      expect(_front(tester), kReelScreens - 1);
    });

    testWidgets('the top of the page is his photo again, whatever the arrows '
        'have done', (tester) async {
      await pumpSite(tester, size: const Size(1440, 900));
      for (var clicks = 1; clicks <= kReelScreens + 1; clicks++) {
        for (var i = 0; i < clicks; i++) {
          _motion(tester).step(1);
        }
        await tester.pumpAndSettle();
        await scrollTo(tester, 2);
        await scrollTo(tester, 0.3);
        await scrollTo(tester, 0);
        expect(_front(tester), 0, reason: '$clicks clicks');
        expect(_motion(tester).place.value, 0, reason: '$clicks clicks');
      }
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
      for (var i = 1; i <= 9; i++) {
        _page(tester).jumpTo(i * 12);
        await tester.pump(const Duration(milliseconds: 16));
      }
      debugOnRebuildDirtyWidget = null;
      expect(built, isEmpty);
    });
  });

  group('Nothing by itself', () {
    testWidgets('his photo and the headline stay until the visitor moves', (
      tester,
    ) async {
      studioHoldStill = false;
      addTearDown(() => studioHoldStill = true);
      await _pumpHero(tester);
      await tester.pump(const Duration(minutes: 1));
      expect(_front(tester), 0);
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('a screen reader hears a change only after a hand', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpSite(tester, size: const Size(1440, 900));
      bool live(int app) => tester
          .getSemantics(find.bySemanticsLabel(heroApps[app].label))
          .flagsCollection
          .isLiveRegion;
      _page(tester).jumpTo(PinnedSteps.eachFor(900));
      await tester.pumpAndSettle();
      expect(_front(tester), 1);
      expect(live(0), isFalse);
      await tester.tap(_next);
      await tester.pumpAndSettle();
      expect(live(1), isTrue);
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    });

    testWidgets('with less motion a new screen only fades', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pumpHero(tester);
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
              blockHref(
                app.slug == familyHome.slug
                    ? familyHome
                    : projectBySlug(app.slug)!,
              ),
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
              greaterThan(tester.getRect(_seen(button)).bottom),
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

    testWidgets('the title opens once', (tester) async {
      await _pumpHero(
        tester,
        size: const Size(820, 1180),
        showAll: false,
        settle: false,
      );
      expect(stretch(tester), 50);
      await tester.pumpAndSettle();
      expect(stretch(tester), greaterThan(100));

      // Only once: another window does not close it again.
      tester.view.physicalSize = const Size(768, 1024);
      await tester.pump();
      expect(stretch(tester), greaterThan(100));
    });
  });
}
