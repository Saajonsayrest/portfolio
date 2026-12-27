import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/design/typography.dart';
import 'package:sajon_portfolio/platform/dom_stub.dart';
import 'package:sajon_portfolio/widgets/stretch_title.dart';

// The two ideas the whole design stands on: a block of colour that the top bar can follow, and a
// title whose lines are all as wide as the window.
void main() {
  Widget app(Widget child, {double textScale = 1, bool still = false}) {
    return MaterialApp(
      theme: buildTheme(SiteColors.light),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(1000, 800),
          textScaler: TextScaler.linear(textScale),
          disableAnimations: still,
        ),
        child: Material(child: child),
      ),
    );
  }

  group('Ground', () {
    testWidgets('gives its words a colour that can be read on it', (
      tester,
    ) async {
      late Color onDeep;
      late Color onBright;
      await tester.pumpWidget(
        app(
          Column(
            children: <Widget>[
              Ground(
                color: SiteColors.popInk,
                child: Builder(
                  builder: (context) {
                    onDeep = context.colors.text;
                    return const SizedBox(height: 40);
                  },
                ),
              ),
              Ground(
                color: SiteColors.popFill,
                child: Builder(
                  builder: (context) {
                    onBright = context.colors.text;
                    return const SizedBox(height: 40);
                  },
                ),
              ),
            ],
          ),
        ),
      );
      expect(onDeep, const Color(0xFFFFFFFF));
      expect(onBright, SiteColors.ink);
    });

    testWidgets('the tracker names the ground under the bar while scrolling', (
      tester,
    ) async {
      final tracker = GroundTracker();
      addTearDown(tracker.dispose);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      controller.addListener(tracker.schedule);
      await tester.pumpWidget(
        app(
          GroundScope(
            tracker: tracker,
            child: ListView(
              controller: controller,
              children: const <Widget>[
                Ground(color: Color(0xFF111111), child: SizedBox(height: 500)),
                SizedBox(height: 300),
                Ground(color: Color(0xFF222222), child: SizedBox(height: 900)),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tracker.value, const Color(0xFF111111));

      controller.jumpTo(600);
      await tester.pump();
      await tester.pump();
      expect(tracker.value, isNull, reason: 'plain paper is under the bar');

      controller.jumpTo(850);
      await tester.pump();
      await tester.pump();
      expect(tracker.value, const Color(0xFF222222));
    });

    testWidgets('a ground that leaves the page is forgotten', (tester) async {
      final tracker = GroundTracker();
      addTearDown(tracker.dispose);
      Widget page({required bool shown}) => app(
        GroundScope(
          tracker: tracker,
          child: Column(
            children: <Widget>[
              if (shown)
                const Ground(
                  color: Color(0xFF111111),
                  child: SizedBox(height: 200),
                ),
            ],
          ),
        ),
      );
      await tester.pumpWidget(page(shown: true));
      await tester.pump();
      expect(tracker.value, const Color(0xFF111111));
      await tester.pumpWidget(page(shown: false));
      await tester.pump();
      expect(tracker.value, isNull);
    });
  });

  group('StretchTitle', () {
    const lines = <String>[
      'I build your app,',
      'from first call to app store.',
    ];

    // The test window is 800 wide unless told otherwise, and these titles are wider.
    setUp(() {
      final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views
          .cast<TestFlutterView>()
          .first;
      view.physicalSize = const Size(1000, 800);
      view.devicePixelRatio = 1;
      addTearDown(view.reset);
    });

    double widthOf(WidgetTester tester, String line) =>
        tester.getSize(find.text(line)).width;

    testWidgets('both lines end at the same edge, at any width', (
      tester,
    ) async {
      for (final room in <double>[760, 980]) {
        await tester.pumpWidget(
          app(
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: room,
                child: StretchTitle(lines: lines, size: room * 0.106),
              ),
            ),
          ),
        );
        for (final line in lines) {
          expect(
            widthOf(tester, line),
            closeTo(room, room * 0.012),
            reason: '"$line" in $room',
          );
        }
      }
    });

    test('a line too long at its narrowest gets smaller, never cut', () {
      final fit = fitLine('A very long line of words', room: 200, size: 100);
      expect(fit.stretch, kNarrowest);
      expect(fit.size, lessThan(100));
    });

    test('a line too short at its widest grows, but only a little', () {
      final fit = fitLine('CV', room: 2000, size: 100);
      expect(fit.stretch, kWidest);
      expect(fit.size, closeTo(100 * kMostGrowth, 0.01));
    });

    testWidgets('is read as one heading, not as two pieces', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(app(const StretchTitle(lines: lines, size: 80)));
      expect(
        find.bySemanticsLabel(
          'I build your app, from first call to app store.',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('with large text it wraps like ordinary text', (tester) async {
      await tester.pumpWidget(
        app(
          const SizedBox(
            width: 320,
            child: StretchTitle(lines: lines, size: 60),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text(lines.join(' ')), findsOneWidget);
    });

    testWidgets('opens only once the visitor can see it', (tester) async {
      debugSetShellCovers(covers: true);
      addTearDown(() => debugSetShellCovers(covers: false));
      await tester.pumpWidget(
        app(
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 900,
              child: StretchTitle(lines: lines, size: 96, opens: true),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      final closed = widthOf(tester, lines.first);
      expect(closed, lessThan(700), reason: 'it waits under the static page');

      debugFireAppShown();
      await tester.pumpAndSettle();
      expect(widthOf(tester, lines.first), greaterThan(closed + 150));
    });

    testWidgets('with reduced motion it stands open from the start', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 900,
              child: StretchTitle(lines: lines, size: 96, opens: true),
            ),
          ),
          still: true,
        ),
      );
      expect(widthOf(tester, lines.first), closeTo(900, 12));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
