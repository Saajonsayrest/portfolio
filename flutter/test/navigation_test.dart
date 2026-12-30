import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/design/project_colour.dart';
import 'package:sajon_portfolio/platform/dom_stub.dart'
    show debugFireHistoryMove;
import 'package:sajon_portfolio/shell/bottom_bar.dart';
import 'package:sajon_portfolio/shell/command_palette.dart';
import 'package:sajon_portfolio/shell/marked_row.dart';
import 'package:sajon_portfolio/shell/scroll_memory.dart';
import 'package:sajon_portfolio/shell/top_bar.dart';

import 'support/pump_site.dart';
import 'support/shell_stage.dart';

// Phase 9: the browser behaviours of interaction rule 6 (Back restores the scroll place), the bar
// at the bottom of a phone, and the scroll keys. The browser's own Back button cannot be pressed in
// a test on the VM, so `debugFireHistoryMove` stands in for the `popstate` event it sends.

double _offset(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .pixels;

Future<void> _scrollTo(WidgetTester tester, double offset) async {
  tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position
      .jumpTo(offset);
  await tester.pumpAndSettle();
}

/// Goes to [path] the way a link click does, then waits for the page change to finish.
Future<void> _go(WidgetTester tester, GoRouter router, String path) async {
  router.go(path);
  await tester.pumpAndSettle();
}

void main() {
  group('Back restores the scroll place (rule 6)', () {
    testWidgets('a page opened by Back returns to where it was left', (
      tester,
    ) async {
      final router = await pumpSite(
        tester,
        size: kSizes['1280']!,
        location: '/work/',
      );
      await _scrollTo(tester, 600);
      expect(_offset(tester), 600);

      await _go(tester, router, '/about/');
      expect(_offset(tester), 0);

      debugFireHistoryMove();
      await _go(tester, router, '/work/');
      expect(_offset(tester), 600);
    });

    testWidgets('a click on a link always opens a page at the top', (
      tester,
    ) async {
      final router = await pumpSite(
        tester,
        size: kSizes['1280']!,
        location: '/work/',
      );
      await _scrollTo(tester, 600);
      await _go(tester, router, '/about/');
      // No Back button: the same page again opens at the top.
      await _go(tester, router, '/work/');
      expect(_offset(tester), 0);
    });

    testWidgets('a Back that changed nothing does not mark a later click', (
      tester,
    ) async {
      final router = await pumpSite(
        tester,
        size: kSizes['1280']!,
        location: '/work/',
      );
      await _scrollTo(tester, 600);
      await _go(tester, router, '/about/');
      await _scrollTo(tester, 300);

      // Back on the same page: nothing changes, and the mark must not wait for a later click.
      debugFireHistoryMove();
      await tester.pumpAndSettle();
      await _go(tester, router, '/work/');
      expect(_offset(tester), 0);
    });

    testWidgets('each page keeps its own place, Back twice', (tester) async {
      final router = await pumpSite(
        tester,
        size: kSizes['1280']!,
        location: '/work/',
      );
      await _scrollTo(tester, 500);
      await _go(tester, router, '/about/');
      await _scrollTo(tester, 900);
      await _go(tester, router, '/cv/');

      debugFireHistoryMove();
      await _go(tester, router, '/about/');
      expect(_offset(tester), 900);
      debugFireHistoryMove();
      await _go(tester, router, '/work/');
      expect(_offset(tester), 500);
    });

    testWidgets('both bars wear the colours of the restored place', (
      tester,
    ) async {
      Color? top() => tester.widget<TopBar>(find.byType(TopBar)).ground;
      Color? bottom() =>
          tester.widget<BottomBar>(find.byType(BottomBar)).ground;

      final router = await pumpStage(tester, size: const Size(390, 844));
      await _scrollTo(tester, 1000);
      final before = (top(), bottom());
      expect(before.$1, projectGroundOf(kStageBlocks[0]));
      expect(before.$2, projectGroundOf(kStageBlocks[1]));

      await _go(tester, router, '/about/');
      expect((top(), bottom()), (null, null));
      // A page that came back already scrolled has its colours without waiting for a scroll.
      debugFireHistoryMove();
      await _go(tester, router, '/');
      expect(_offset(tester), 1000);
      expect((top(), bottom()), before);
    });
  });

  group('ScrollMemory', () {
    testWidgets('a page keeps the scroll view that registered last', (
      tester,
    ) async {
      final memory = ScrollMemory();
      final first = ScrollController();
      final second = ScrollController();
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      memory.attach(first);
      memory.attach(second);
      expect(memory.page, second);
      // The page that is fading out ends after the new one started: it must not unregister it.
      memory.detach(first);
      expect(memory.page, second);
      memory.detach(second);
      expect(memory.page, isNull);
    });

    testWidgets('the start place is handed out once', (tester) async {
      final memory = ScrollMemory()..leave('/work', 420);
      memory.markHistoryMove();
      expect(memory.arrive('/work'), 420);
      expect(memory.takeStartOffset(), 420);
      expect(memory.takeStartOffset(), 0);
      await tester.pump();
      // The mark is gone after a frame.
      expect(memory.arrive('/work'), 0);
    });
  });

  group('The bar at the bottom of a phone', () {
    Finder inBar(String text) =>
        find.descendant(of: find.byType(BottomBar), matching: find.text(text));

    /// Which page has the marker, or null.
    int? marked(WidgetTester tester) => tester
        .widget<MarkedRow>(
          find.descendant(
            of: find.byType(BottomBar),
            matching: find.byType(MarkedRow),
          ),
        )
        .selected;

    testWidgets('one tap opens each page, and the marker goes with it', (
      tester,
    ) async {
      final router = await pumpSite(tester, size: kSizes['360']!);
      expect(marked(tester), isNull);
      for (var i = 0; i < mainNav.length; i++) {
        await tester.tap(inBar(mainNav[i].label));
        await settleAfterLink(tester);
        expect('${locationOf(router)}/', mainNav[i].path);
        expect(marked(tester), i);
      }
    });

    testWidgets('Start opens the contact page', (tester) async {
      // Not from Work: over the block of a project the kind of app comes along, see startAddress.
      final router = await pumpSite(
        tester,
        size: kSizes['360']!,
        location: '/about/',
      );
      await tester.tap(inBar(ShellCopy.startShort));
      await settleAfterLink(tester);
      expect('${locationOf(router)}/', contactPath);
      expect(marked(tester), isNull);
    });

    testWidgets('a case study belongs to Work', (tester) async {
      await pumpSite(tester, size: kSizes['360']!, location: '/work/wipray/');
      expect(marked(tester), 0);
    });

    testWidgets('Back moves the marker back', (tester) async {
      final router = await pumpSite(
        tester,
        size: kSizes['360']!,
        location: '/work/',
      );
      await _go(tester, router, '/cv/');
      expect(marked(tester), 3);
      debugFireHistoryMove();
      await _go(tester, router, '/work/');
      expect(marked(tester), 0);
    });

    testWidgets('a tap on the page you are on scrolls it to the top', (
      tester,
    ) async {
      final router = await pumpSite(
        tester,
        size: kSizes['360']!,
        location: '/work/',
      );
      await _scrollTo(tester, 900);
      await tester.tap(inBar('Work'));
      await settleAfterLink(tester);
      expect(locationOf(router), '/work');
      expect(_offset(tester), 0);
    });
  });

  group('Scroll keys', () {
    // The focus rests at the start of the page. Before the shell handled these keys, Space and
    // Page Down did nothing until something inside the page had been focused.
    testWidgets('Page Down scrolls the page on a fresh load', (tester) async {
      await pumpSite(tester, size: kSizes['1280']!, location: '/work/');
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle();
      expect(_offset(tester), 640);
    });

    // In a browser the arrow keys and Space send these two intents. The test platform is not the
    // web, so it does not bind those keys, and the intents are sent directly.
    testWidgets('a line down and a page down intent both scroll the page', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!, location: '/work/');
      final focus = FocusManager.instance.primaryFocus!.context!;
      Actions.invoke(focus, const ScrollIntent(direction: AxisDirection.down));
      await tester.pumpAndSettle();
      expect(_offset(tester), 50);
      Actions.invoke(
        focus,
        const ScrollIntent(
          direction: AxisDirection.down,
          type: ScrollIncrementType.page,
        ),
      );
      await tester.pumpAndSettle();
      expect(_offset(tester), 690);
    });

    testWidgets('Page Up scrolls back, and stops at the top', (tester) async {
      await pumpSite(tester, size: kSizes['1280']!, location: '/work/');
      await _scrollTo(tester, 300);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.pumpAndSettle();
      expect(_offset(tester), 0);
    });

    testWidgets('the keys work while the focus is on the top bar', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!, location: '/work/');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle();
      expect(_offset(tester), 640);
    });

    testWidgets('the page behind an open search window does not scroll', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['360']!, location: '/work/');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byType(CommandPalette), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_offset(tester), 0);
    });
  });
}
