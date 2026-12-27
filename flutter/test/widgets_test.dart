import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/platform/dom.dart';
import 'package:sajon_portfolio/widgets/accordion.dart';
import 'package:sajon_portfolio/widgets/buttons.dart';
import 'package:sajon_portfolio/widgets/pressable.dart';
import 'package:sajon_portfolio/widgets/reveal.dart';

Widget host(Widget child, {bool reducedMotion = false}) {
  return MaterialApp(
    theme: buildTheme(SiteColors.dark),
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
        child: Material(
          color: SiteColors.dark.bg,
          child: Align(alignment: Alignment.topLeft, child: child),
        ),
      ),
    ),
  );
}

void main() {
  group('buttons', () {
    testWidgets('a tap calls onPressed', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        host(PrimaryButton(label: 'Go', onPressed: () => taps++)),
      );
      await tester.tap(find.text('Go'));
      expect(taps, 1);
    });

    testWidgets(
      'the keyboard reaches a button with Tab and presses it with Enter and Space',
      (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          host(GhostButton(label: 'Go', onPressed: () => taps++)),
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(taps, 1);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(taps, 2);
      },
    );

    testWidgets('a button with no action is disabled and a tap does nothing', (
      tester,
    ) async {
      await tester.pumpWidget(host(const PrimaryButton(label: 'Go')));
      expect(
        tester.widget<Pressable>(find.byType(Pressable)).onPressed,
        isNull,
      );
      await tester.tap(find.text('Go'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the hit area is at least 48 by 48 even for a small button', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(PrimaryButton(label: 'Go', small: true, onPressed: () {})),
      );
      final size = tester.getSize(find.byType(PrimaryButton));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(size.width, greaterThanOrEqualTo(48));
    });
  });

  group('accordion', () {
    const items = <AccordionItem>[
      AccordionItem(title: 'First question', body: 'First answer.'),
      AccordionItem(title: 'Second question', body: 'Second answer.'),
    ];

    testWidgets('starts closed, opens one at a time', (tester) async {
      await tester.pumpWidget(
        host(const SizedBox(width: 600, child: Accordion(items: items))),
      );
      expect(find.text('First answer.'), findsNothing);

      await tester.tap(find.text('First question'));
      await tester.pumpAndSettle();
      expect(find.text('First answer.'), findsOneWidget);

      await tester.tap(find.text('Second question'));
      await tester.pumpAndSettle();
      expect(find.text('First answer.'), findsNothing);
      expect(find.text('Second answer.'), findsOneWidget);
    });

    testWidgets('a second tap closes the open item', (tester) async {
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 600,
            child: Accordion(items: items, initiallyOpen: 0),
          ),
        ),
      );
      expect(find.text('First answer.'), findsOneWidget);
      await tester.tap(find.text('First question'));
      await tester.pumpAndSettle();
      expect(find.text('First answer.'), findsNothing);
    });
  });

  group('reveal', () {
    Widget scroller({required Widget child}) => host(
      SizedBox(
        height: 600,
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            children: <Widget>[
              const SizedBox(height: 2400),
              child,
              const SizedBox(height: 600),
            ],
          ),
        ),
      ),
    );

    double opacityOfReveal(WidgetTester tester) => tester
        .widget<Opacity>(
          find.descendant(
            of: find.byType(Reveal),
            matching: find.byType(Opacity),
          ),
        )
        .opacity;

    testWidgets(
      'stays hidden below the fold, then appears when scrolled into view, once',
      (tester) async {
        await tester.pumpWidget(
          scroller(child: const Reveal(child: Text('Hello'))),
        );
        await tester.pumpAndSettle();
        expect(opacityOfReveal(tester), 0);

        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();
        expect(opacityOfReveal(tester), 1);

        // Scrolling away does not hide it again.
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, 2000),
        );
        await tester.pumpAndSettle();
        expect(opacityOfReveal(tester), 1);
      },
    );

    testWidgets('a delay holds the reveal back by that long', (tester) async {
      await tester.pumpWidget(
        host(
          const Reveal(
            delay: Duration(milliseconds: 120),
            child: Text('Hello'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(opacityOfReveal(tester), 0);
      await tester.pumpAndSettle();
      expect(opacityOfReveal(tester), 1);
    });

    testWidgets('reduced motion fades without lifting', (tester) async {
      await tester.pumpWidget(
        host(const Reveal(child: Text('Hello')), reducedMotion: true),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final shift = tester
          .widget<Transform>(
            find.descendant(
              of: find.byType(Reveal),
              matching: find.byType(Transform),
            ),
          )
          .transform
          .getTranslation()
          .y;
      expect(shift, 0);
    });

    testWidgets('RevealScope(showAll) shows everything at once', (
      tester,
    ) async {
      await tester.pumpWidget(
        RevealScope(
          showAll: true,
          child: scroller(child: const Reveal(child: Text('Hello'))),
        ),
      );
      await tester.pumpAndSettle();
      expect(opacityOfReveal(tester), 1);
    });

    group('while the static page covers the app', () {
      setUp(() => debugSetShellCovers(covers: true));
      tearDown(() => debugSetShellCovers(covers: false));

      testWidgets('what is in view shows at once, even with a delay', (
        tester,
      ) async {
        await tester.pumpWidget(
          host(
            const Reveal(
              delay: Duration(milliseconds: 120),
              child: Text('Hello'),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1));
        expect(opacityOfReveal(tester), 1);
      });

      testWidgets('what is below the fold keeps its fade for later', (
        tester,
      ) async {
        await tester.pumpWidget(
          scroller(child: const Reveal(child: Text('Hello'))),
        );
        await tester.pumpAndSettle();
        expect(opacityOfReveal(tester), 0);

        // The app is shown now, so the fade plays when the visitor gets there.
        debugSetShellCovers(covers: false);
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -2000),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(opacityOfReveal(tester), inExclusiveRange(0, 1));
        await tester.pumpAndSettle();
        expect(opacityOfReveal(tester), 1);
      });
    });
  });
}
