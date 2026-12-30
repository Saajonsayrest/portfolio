import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/design/breakpoints.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/project_colour.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/platform/dom_stub.dart' show debugBrowserBar;
import 'package:sajon_portfolio/router/page_ground.dart';
import 'package:sajon_portfolio/shell/bars.dart';
import 'package:sajon_portfolio/shell/bottom_bar.dart';
import 'package:sajon_portfolio/shell/command_palette.dart';
import 'package:sajon_portfolio/shell/footer.dart';
import 'package:sajon_portfolio/shell/marked_row.dart';
import 'package:sajon_portfolio/shell/theme_toggle.dart';
import 'package:sajon_portfolio/shell/top_bar.dart';
import 'package:sajon_portfolio/showcase/xray.dart';
import 'package:sajon_portfolio/widgets/buttons.dart';
import 'package:sajon_portfolio/widgets/glass.dart';
import 'package:sajon_portfolio/widgets/pressable.dart';

import 'support/pump_site.dart';
import 'support/shell_stage.dart';

// The two floating bars, the glass they are made of, and everything that has to stay clear of them.
// Most tests use the small stage pages of support/shell_stage.dart inside the real shell.

const Size _phone = Size(390, 844);
const Size _laptop = Size(1440, 900);
const Duration _frame = Duration(milliseconds: 16);

final Finder _topBar = find.byType(TopBar);
final Finder _bottomBar = find.byType(BottomBar);
final Finder _topPane = find.descendant(
  of: _topBar,
  matching: find.byType(Glass),
);
final Finder _bottomPane = find.descendant(
  of: _bottomBar,
  matching: find.byType(Glass),
);

Finder _inBar(Finder bar, String text) =>
    find.descendant(of: bar, matching: find.text(text));

ScrollPosition _page(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

/// Contrast by the WCAG formula, written out here so the test does not trust the code it checks.
double _contrast(Color a, Color b) {
  final lights = <double>[a.computeLuminance(), b.computeLuminance()]..sort();
  return (lights[1] + 0.05) / (lights[0] + 0.05);
}

/// The ground whose block is at [y] in the window, or null for paper.
Color? _blockAt(WidgetTester tester, double y) {
  for (final element in find.byType(Ground).evaluate()) {
    final rect = tester.getRect(
      find.byElementPredicate((other) => other == element),
    );
    if (rect.top <= y && rect.bottom > y) {
      return (element.widget as Ground).color;
    }
  }
  return null;
}

/// Every rule about where the two bars may stand.
void _checkBars(WidgetTester tester, Size window) {
  final layout = tester.element(_topBar).layout;
  final top = tester.getRect(_topPane);
  expect(top.top, greaterThanOrEqualTo(8), reason: 'a gap over the top bar');
  expect(top.bottom, lessThanOrEqualTo(layout.topBarClearance));
  expect(top.width, lessThanOrEqualTo(layout.contentWidth + 0.01));
  expect(top.center.dx, closeTo(window.width / 2, 0.6));

  // Its pieces stand beside each other inside it and never touch.
  final pieces = <Rect>[
    for (final element in find.byType(GlassPiece).evaluate())
      tester.getRect(find.byElementPredicate((other) => other == element)),
  ]..sort((a, b) => a.left.compareTo(b.left));
  expect(pieces.length, layout.pagesOnTop ? 3 : anyOf(2, 3));
  expect(pieces.first.left, closeTo(top.left, 0.01));
  expect(pieces.last.right, closeTo(top.right, 0.01));
  for (var i = 1; i < pieces.length; i++) {
    expect(pieces[i].left - pieces[i - 1].right, greaterThanOrEqualTo(7.9));
  }

  final onTop = _inBar(_topBar, 'Work').evaluate().length;
  final below = _inBar(_bottomBar, 'Work').evaluate().length;
  expect(onTop + below, 1, reason: 'the pages stand in one bar, never in two');
  if (layout.pagesOnTop) {
    expect(onTop, 1);
  }

  if (below == 1) {
    final bottom = tester.getRect(_bottomPane);
    expect(
      bottom.top,
      greaterThanOrEqualTo(window.height - layout.bottomBarHeight - 16),
    );
    expect(bottom.bottom, lessThanOrEqualTo(window.height - 6));
    expect(bottom.left, greaterThanOrEqualTo(8));
    expect(bottom.right, lessThanOrEqualTo(window.width - 8));
    expect(bottom.center.dx, closeTo(window.width / 2, 0.6));
    expect(bottom.top, greaterThan(top.bottom));
  }

  // Glass is the most costly thing on the page: one pane per bar, and none inside another.
  expect(find.byType(Glass), findsNWidgets(1 + below));
  expect(find.byType(BackdropFilter), findsNothing);

  final bars = <Finder>[_topBar, if (below == 1) _bottomBar];
  for (final bar in bars) {
    final pane = tester.getRect(bar == _topBar ? _topPane : _bottomPane);
    for (final element
        in find
            .descendant(of: bar, matching: find.byType(Pressable))
            .evaluate()) {
      final rect = tester.getRect(
        find.byElementPredicate((other) => other == element),
      );
      expect(rect.width, greaterThanOrEqualTo(48));
      expect(rect.height, greaterThanOrEqualTo(48));
      expect(rect.left, greaterThanOrEqualTo(pane.left - 0.01));
      expect(rect.right, lessThanOrEqualTo(pane.right + 0.01));
    }
    for (final element
        in find
            .descendant(of: bar, matching: find.byType(RichText))
            .evaluate()) {
      final words = element.renderObject! as RenderParagraph;
      final need = words.getMaxIntrinsicWidth(double.infinity);
      final link = tester.getRect(
        find
            .ancestor(
              of: find.byElementPredicate((other) => other == element),
              matching: find.byType(Pressable),
            )
            .first,
      );
      expect(
        need,
        lessThanOrEqualTo(link.width),
        reason: '"${words.text.toPlainText()}" does not fit its place',
      );
    }
  }
}

void main() {
  final desktop = TargetPlatformVariant.only(TargetPlatform.macOS);

  group('Every device, light and dark', () {
    // On a Mac the search button is there too, which is the fullest top bar.
    for (final device in kDevices.entries) {
      for (final light in <bool>[true, false]) {
        for (final path in <String>['/', '/services/']) {
          testWidgets('${device.key}, ${light ? 'light' : 'dark'}, $path', (
            tester,
          ) async {
            await pumpStage(
              tester,
              size: device.value,
              location: path,
              light: light,
            );
            expect(tester.takeException(), isNull);
            _checkBars(tester, device.value);
          }, variant: desktop);
        }
      }
    }
  });

  group('Larger text', () {
    for (final (size, scale) in const <(Size, double)>[
      (Size(360, 800), 2),
      (Size(1280, 800), 2),
      (Size(320, 568), 2),
      (Size(844, 390), 2),
      (Size(744, 1133), 1.3),
      (Size(820, 1180), 1.3),
      (Size(940, 1100), 1.3),
    ]) {
      testWidgets('${size.width.toInt()} by ${size.height.toInt()} at $scale', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpStage(tester, size: size, location: '/services/');
        expect(tester.takeException(), isNull);
        _checkBars(tester, size);
      }, variant: desktop);
    }
  });

  group('Which bar has the pages', () {
    testWidgets('on top at 744 and at 820', (tester) async {
      await pumpStage(tester, size: const Size(744, 1133));
      expect(_bottomBar, findsNothing);
      for (final item in mainNav) {
        expect(_inBar(_topBar, item.label), findsOneWidget);
      }
    });

    testWidgets('at the bottom of a phone, with Start', (tester) async {
      await pumpStage(tester, size: _phone);
      for (final item in mainNav) {
        expect(_inBar(_topBar, item.label), findsNothing);
        expect(_inBar(_bottomBar, item.label), findsOneWidget);
      }
      expect(_inBar(_bottomBar, ShellCopy.startShort), findsOneWidget);
      expect(find.byType(ThemeToggle), findsOneWidget);
    });

    testWidgets('a phone on its side has one bar only', (tester) async {
      await pumpStage(tester, size: const Size(700, 360));
      expect(_bottomBar, findsNothing);
      expect(_inBar(_topBar, 'Services'), findsOneWidget);
    });

    testWidgets('the bottom bar makes room for the on-screen keyboard', (
      tester,
    ) async {
      await pumpStage(tester, size: _phone);
      expect(_bottomBar, findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(_bottomBar, findsNothing);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(_bottomBar, findsOneWidget);
    });

    testWidgets('it stands above the home line of an iPhone, within its room', (
      tester,
    ) async {
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetPadding);
      await pumpStage(tester, size: _phone);
      final pane = tester.getRect(_bottomPane);
      expect(pane.bottom, lessThanOrEqualTo(844 - 20));
      expect(pane.top, greaterThanOrEqualTo(844 - 34 - 68 - 16));
    });
  });

  group('Words on the glass of a bar', () {
    final grounds = <String, Color?>{
      'paper': null,
      'hero in light': SiteColors.light.heroGround,
      'hero in dark': SiteColors.dark.heroGround,
      'navy': SiteColors.ink,
      for (final project in projects) project.slug: projectGround(project),
    };

    for (final theme in <SiteColors>[SiteColors.light, SiteColors.dark]) {
      for (final MapEntry(key: name, value: ground) in grounds.entries) {
        testWidgets(
          'pass 4.5 on $name, ${theme.isDark ? 'dark' : 'light'} theme, over white and over black',
          (tester) async {
            // Real pixels, so this holds whatever the glass is made of.
            for (final behind in <Color>[
              const Color(0xFFFFFFFF),
              const Color(0xFF000000),
            ]) {
              late SiteColors c;
              const shot = ValueKey<String>('shot');
              await tester.pumpWidget(
                MaterialApp(
                  theme: buildTheme(theme),
                  home: Center(
                    child: RepaintBoundary(
                      key: shot,
                      child: ColoredBox(
                        color: behind,
                        child: SizedBox(
                          width: 300,
                          height: 120,
                          child: Center(
                            child: BarGlass(
                              ground: ground,
                              blend: Duration.zero,
                              child: SizedBox(
                                width: 240,
                                height: 60,
                                child: Builder(
                                  builder: (context) {
                                    c = context.colors;
                                    return const SizedBox.shrink();
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();
              final picture = tester.renderObject<RenderRepaintBoundary>(
                find.byKey(shot),
              );
              late ByteData bytes;
              await tester.runAsync(() async {
                final image = await picture.toImage();
                bytes = (await image.toByteData(
                  format: ui.ImageByteFormat.rawStraightRgba,
                ))!;
                image.dispose();
              });
              for (final at in const <Offset>[
                Offset(60, 60),
                Offset(150, 45),
                Offset(150, 60),
                Offset(150, 75),
                Offset(240, 60),
              ]) {
                final i = (at.dy.toInt() * 300 + at.dx.toInt()) * 4;
                final glass = Color.fromARGB(
                  255,
                  bytes.getUint8(i),
                  bytes.getUint8(i + 1),
                  bytes.getUint8(i + 2),
                );
                expect(
                  _contrast(c.text, glass),
                  greaterThanOrEqualTo(4.5),
                  reason: 'words on $glass, with $behind behind it',
                );
              }

              // The marker and the button are solid.
              for (final active in <bool>[false, true]) {
                final quiet = quietFill(c, active: active);
                expect(quiet.a, 1);
                expect(_contrast(c.text, quiet), greaterThanOrEqualTo(4.5));
                expect(_contrast(c.accent, quiet), greaterThanOrEqualTo(4.5));
                final main = PrimaryButton.fill(c, active: active);
                expect(main.a, 1);
                expect(_contrast(c.onButton, main), greaterThanOrEqualTo(4.5));
              }
              // The main button and the focus ring can be found on the bar.
              expect(_contrast(c.button, c.bg), greaterThanOrEqualTo(3));
              expect(_contrast(c.accent, c.bg), greaterThanOrEqualTo(3));
            }
          },
        );
      }
    }
  });

  group('The bars wear the ground under them', () {
    for (final size in <Size>[
      const Size(320, 568),
      _phone,
      const Size(844, 390),
      const Size(1180, 820),
      _laptop,
    ]) {
      testWidgets(
        '${size.width.toInt()} by ${size.height.toInt()}: all the way down the page',
        (tester) async {
          await pumpStage(tester, size: size);
          final page = _page(tester);
          final seen = <Color?>{};
          for (var at = 0.0; at < page.maxScrollExtent; at += 97) {
            page.jumpTo(at);
            await tester.pump();
            await tester.pump();
            for (final (bar, pane, ground) in <(String, Finder, Color?)>[
              ('top', _topPane, tester.widget<TopBar>(_topBar).ground),
              if (_bottomBar.evaluate().isNotEmpty)
                (
                  'bottom',
                  _bottomPane,
                  tester.widget<BottomBar>(_bottomBar).ground,
                ),
            ]) {
              final here = _blockAt(tester, tester.getCenter(pane).dy);
              // On the strip between two blocks it has the colour of the next one.
              final wanted =
                  here ?? _blockAt(tester, tester.getRect(pane).bottom);
              expect(ground, wanted, reason: '$bar bar at $at');
              seen.add(ground);
            }
          }
          // Five blocks. The paper at the end reaches a bar only in a low window.
          expect(seen.whereType<Color>(), hasLength(5), reason: '$seen');
          await tester.pumpAndSettle();
        },
      );
    }

    testWidgets('the strip of paper between two blocks never shows in a bar', (
      tester,
    ) async {
      await pumpStage(tester, size: _phone);
      final page = _page(tester);
      final second = tester.getRect(find.byType(Ground).at(1)).top;
      final paneAt = tester.getCenter(_topPane).dy;
      for (var by = -60.0; by <= 60; by++) {
        page.jumpTo(second - paneAt + by);
        await tester.pump();
        await tester.pump();
        expect(tester.widget<TopBar>(_topBar).ground, isNotNull);
      }
      await tester.pumpAndSettle();
    });

    testWidgets('the glass blends to the next ground in 200 ms', (
      tester,
    ) async {
      await pumpStage(tester, size: _laptop);
      Color tint() => tester.widget<Glass>(_topPane).tint!;
      final hero = SiteColors.light.heroGround;
      final next = projectGroundOf(kStageBlocks.first);
      expect(tint(), hero);

      _page(tester).jumpTo(tester.getRect(find.byType(Ground).at(1)).top);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tint(), isNot(hero));
      expect(tint(), isNot(next));
      await tester.pump(const Duration(milliseconds: 110));
      expect(tint(), next);
      // The words are the ones for that ground.
      final words = tester.element(_inBar(_topBar, 'Work'));
      expect(words.colors.text, SiteColors.on(next).text);
    });

    testWidgets('reduced motion changes the colour at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpStage(tester, size: _laptop);
      _page(tester).jumpTo(tester.getRect(find.byType(Ground).at(1)).top);
      await tester.pump();
      await tester.pump();
      expect(
        tester.widget<Glass>(_topPane).tint,
        projectGroundOf(kStageBlocks.first),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('it changes together with a block that changes its colour', (
      tester,
    ) async {
      await pumpStage(tester, size: _laptop);
      final red = projectGroundOf('we-preach');
      await tester.pump(const Duration(seconds: 1));
      stageHero.value = red;
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      // The block takes 420 ms, so a bar that is done after 200 ms would stand out.
      expect(tester.widget<Glass>(_topPane).tint, isNot(red));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.widget<Glass>(_topPane).tint, red);
    });

    testWidgets('a theme switch shows the new glass at once', (tester) async {
      await pumpStage(tester, size: _laptop, location: '/about/');
      expect(
        tester.widget<Glass>(_topPane).tint,
        Glass.onPage(SiteColors.light).bg,
      );
      await tapThemeToggle(tester);
      expect(tester.widget<Glass>(_topPane).tint, SiteColors.dark.surface);
      await tester.pumpAndSettle();
    });

    testWidgets('a page that is on its way out no longer colours the bar', (
      tester,
    ) async {
      final router = await pumpStage(tester, size: _phone);
      expect(tester.widget<TopBar>(_topBar).ground, isNotNull);
      router.go('/about/');
      await tester.pump();
      await tester.pump(_frame);
      await tester.pump(_frame);
      // The bar takes the colour that is growing over the window, not the one of the old page.
      expect(
        tester.widget<TopBar>(_topBar).ground,
        pageGround(SiteColors.light, '/about/'),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<TopBar>(_topBar).ground, isNull);
    });

    testWidgets("the browser's own bar has the colour at the very top", (
      tester,
    ) async {
      int rgb(Color colour) => colour.toARGB32() & 0xFFFFFF;
      final router = await pumpStage(tester, size: _phone);
      // The strip of paper over the first block.
      expect(debugBrowserBar, rgb(SiteColors.light.bg));
      _page(tester).jumpTo(100);
      await tester.pumpAndSettle();
      expect(debugBrowserBar, rgb(SiteColors.light.heroGround));
      router.go('/about/');
      await tester.pumpAndSettle();
      expect(debugBrowserBar, rgb(SiteColors.light.bg));
      await tapThemeToggle(tester);
      await tester.pumpAndSettle();
      expect(debugBrowserBar, rgb(SiteColors.dark.bg));
    });

    testWidgets('his name is the logo on every page, without a picture', (
      tester,
    ) async {
      final router = await pumpStage(tester, size: _phone);
      final name = find.descendant(
        of: _topBar,
        matching: find.text(ShellCopy.name),
      );
      expect(name, findsOneWidget);
      router.go('/about/');
      await tester.pumpAndSettle();
      expect(name, findsOneWidget);
      expect(
        find.descendant(of: _topBar, matching: find.byType(Image)),
        findsNothing,
      );
    });
  });

  group('Nothing works while nothing changes', () {
    testWidgets('a scroll inside one block rebuilds nothing in the shell', (
      tester,
    ) async {
      await pumpStage(tester, size: _phone);
      final page = _page(tester)..jumpTo(40);
      await tester.pumpAndSettle();

      final rebuilt = <String>[];
      void note(Element element, bool builtOnce) =>
          rebuilt.add(element.widget.runtimeType.toString());
      try {
        debugOnRebuildDirtyWidget = note;
        for (var i = 0; i < 20; i++) {
          page.jumpTo(page.pixels + 4);
          await tester.pump(_frame);
        }
        expect(rebuilt, isEmpty);

        // The same check does see the bar when it reaches the next block.
        page.jumpTo(tester.getRect(find.byType(Ground).at(1)).top + 130);
        await tester.pump(_frame);
        await tester.pump(_frame);
        expect(rebuilt, contains('ValueListenableBuilder<Color?>'));
      } finally {
        debugOnRebuildDirtyWidget = null;
      }
      await tester.pumpAndSettle();
    });

    testWidgets('no frame is asked for once everything stands still', (
      tester,
    ) async {
      final router = await pumpStage(tester, size: _phone, location: '/work/');
      router.go('/cv/');
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('The marker behind the open page', () {
    RenderMarkedFlex row(WidgetTester tester) =>
        tester.renderObject<RenderMarkedFlex>(
          find.byElementPredicate(
            (element) =>
                element is RenderObjectElement &&
                element.renderObject is RenderMarkedFlex,
          ),
        );
    double markerAt(WidgetTester tester) =>
        row(tester).localToGlobal(row(tester).marker!.center).dx;
    double tabAt(WidgetTester tester, String label) =>
        tester.getCenter(_inBar(_bottomBar, label)).dx;

    testWidgets('slides to the new page and rests softly', (tester) async {
      final router = await pumpStage(tester, size: _phone, location: '/work/');
      final from = tabAt(tester, 'Work');
      final to = tabAt(tester, 'CV');
      expect(markerAt(tester), closeTo(from, 0.5));

      router.go('/cv/');
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(markerAt(tester), greaterThan(from + 10));
      expect(markerAt(tester), lessThan(to - 10));

      var farthest = 0.0;
      for (var i = 0; i < 60; i++) {
        await tester.pump(_frame);
        farthest = markerAt(tester) > farthest ? markerAt(tester) : farthest;
      }
      expect(farthest, lessThan(to + 1), reason: 'no swing past the button');
      await tester.pumpAndSettle();
      expect(markerAt(tester), closeTo(to, 0.5));
    });

    testWidgets('is there at once with reduced motion', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final router = await pumpStage(tester, size: _phone, location: '/work/');
      router.go('/cv/');
      await tester.pump();
      await tester.pump();
      expect(markerAt(tester), closeTo(tabAt(tester, 'CV'), 0.5));
      await tester.pumpAndSettle();
    });

    testWidgets('at the top it goes to the page under the mouse, and back', (
      tester,
    ) async {
      await pumpStage(
        tester,
        size: const Size(1440, 900),
        location: '/services/',
      );
      double link(String label) => tester.getCenter(_inBar(_topBar, label)).dx;
      expect(markerAt(tester), closeTo(link('Services'), 0.5));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      for (final label in <String>['CV', 'Work', 'About']) {
        await mouse.moveTo(tester.getCenter(_inBar(_topBar, label)));
        await tester.pumpAndSettle();
        expect(markerAt(tester), closeTo(link(label), 0.5), reason: label);
      }
      await mouse.moveTo(const Offset(700, 600));
      await tester.pumpAndSettle();
      expect(markerAt(tester), closeTo(link('Services'), 0.5));
      await mouse.removePointer();
    });

    testWidgets('fades away on a page that is not in the bar', (tester) async {
      final router = await pumpStage(tester, size: _phone, location: '/work/');
      expect(row(tester).shown.value, 1);
      router.go('/contact/');
      await tester.pumpAndSettle();
      expect(row(tester).shown.value, 0);
    });
  });

  group('For a screen reader', () {
    testWidgets('the bar is a navigation with the open page selected', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpStage(tester, size: _phone, location: '/work/');
      expect(
        find.semantics.byPredicate(
          (node) =>
              node.role == ui.SemanticsRole.navigation &&
              node.label == ShellCopy.pages,
        ),
        findsOne,
      );
      for (final item in mainNav) {
        final node = tester.getSemantics(_inBar(_bottomBar, item.label));
        expect(node.label, item.label);
        expect(node.flagsCollection.isLink, isTrue);
        expect(
          node.flagsCollection.isSelected == ui.Tristate.isTrue,
          item.path == '/work/',
          reason: item.label,
        );
      }
      handle.dispose();
    });

    testWidgets('the order is the top bar, the page, the bottom bar', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpStage(tester, size: _phone, location: '/work/');
      final order = <String>[
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          if (node.label.isNotEmpty) node.label,
      ];
      expect(order.first, 'Sajon Shrestha, home');
      expect(order[1], 'Switch to dark theme');
      expect(order.indexOf('Main button'), greaterThan(1));
      expect(order.sublist(order.length - 5), <String>[
        for (final item in mainNav) item.label,
        ShellCopy.start,
      ]);
      handle.dispose();
    });
  });

  group('Nothing hides behind a bar', () {
    for (final size in <Size>[
      const Size(320, 568),
      _phone,
      const Size(844, 390),
      _laptop,
    ]) {
      testWidgets(
        'Tab at ${size.width.toInt()} by ${size.height.toInt()}: every stop is in full view',
        (tester) async {
          await pumpStage(tester, size: size);
          var checked = 0;
          for (var press = 0; press < 34; press++) {
            await tester.sendKeyEvent(LogicalKeyboardKey.tab);
            await tester.pumpAndSettle();
            final node = FocusManager.instance.primaryFocus!;
            if (node.context!.findAncestorWidgetOfExactType<Scrollable>() ==
                null) {
              continue;
            }
            checked++;
            expect(
              node.rect.top,
              greaterThan(tester.getRect(_topPane).bottom),
              reason: 'press $press',
            );
            final floor = _bottomPane.evaluate().isEmpty
                ? size.height
                : tester.getRect(_bottomPane).top;
            expect(node.rect.bottom, lessThan(floor), reason: 'press $press');
          }
          expect(checked, greaterThan(20));
        },
      );
    }

    for (final size in <Size>[
      const Size(320, 568),
      _phone,
      const Size(430, 932),
      const Size(673, 841),
    ]) {
      testWidgets(
        'the last line of the real footer clears the bar at ${size.width.toInt()}',
        (tester) async {
          await pumpSite(tester, size: size, location: '/about/', light: true);
          await scrollToBottom(tester);
          final last = find
              .descendant(of: find.byType(Footer), matching: find.byType(Text))
              .last;
          expect(
            tester.getRect(last).bottom,
            lessThan(tester.getRect(_bottomPane).top),
          );
        },
      );
    }

    testWidgets('a toast and the x-ray numbers stand above the bar', (
      tester,
    ) async {
      await pumpStage(tester, size: _phone);
      Future<void> run(String words) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), words);
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      await run('x-ray');
      final bar = tester.getRect(_bottomPane);
      expect(
        tester.getRect(find.byType(XrayFrameTime)).bottom,
        lessThan(bar.top),
      );
      await run('copy email');
      expect(
        tester.getRect(find.byType(PaletteToast)).bottom,
        lessThan(bar.top),
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    });
  });

  group('A button moves', () {
    Future<void> pumpButton(WidgetTester tester, {bool still = false}) =>
        tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(SiteColors.light),
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: still),
              child: Center(
                child: PrimaryButton(label: 'Go', onPressed: () {}),
              ),
            ),
          ),
        );

    testWidgets('up a little under the pointer, and it sinks under a press', (
      tester,
    ) async {
      await pumpButton(tester);
      final words = find.text('Go');
      final area = tester.getRect(find.byType(Pressable));
      final rest = tester.getRect(words);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(area.center);
      await tester.pumpAndSettle();
      expect(tester.getRect(words).top, closeTo(rest.top - 2, 0.01));

      await mouse.down(area.center);
      await tester.pumpAndSettle();
      expect(tester.getRect(words).width, lessThan(rest.width));
      // The area that can be pressed stays where it was, so the pointer cannot fall off it.
      expect(tester.getRect(find.byType(Pressable)), area);

      await mouse.up();
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(tester.getRect(words), rest);
    }, variant: desktop);

    testWidgets('and stands still with reduced motion', (tester) async {
      await pumpButton(tester, still: true);
      final rest = tester.getRect(find.text('Go'));
      final finger = await tester.startGesture(
        tester.getCenter(find.byType(Pressable)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getRect(find.text('Go')), rest);
      await finger.up();
      await tester.pumpAndSettle();
    });
  });
}
