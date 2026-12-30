import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/widgets/pinned_steps.dart';

import 'support/pump_site.dart';

// One swipe is one app on Home and one service on Services, however hard it is.

const Size _phone = Size(390, 844);
const Size _laptop = Size(1440, 900);

ScrollPosition _page(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

/// Which stop the page stands on. It fails when the page stands between two of them.
int _stop(WidgetTester tester) {
  final pinned = tester.renderObject<RenderPinned>(
    find
        .byElementPredicate((element) => element.renderObject is RenderPinned)
        .first,
  );
  final each = PinnedSteps.eachFor(tester.view.physicalSize.height);
  final at = (_page(tester).pixels - pinned.heldFrom) / each;
  expect(at, closeTo(at.roundToDouble(), 0.01), reason: 'between two stops');
  return at.round();
}

Future<void> _swipe(
  WidgetTester tester,
  double by, {
  double speed = 9000,
}) async {
  final size = tester.view.physicalSize;
  await tester.flingFrom(
    Offset(size.width * 0.5, size.height * (by < 0 ? 0.86 : 0.14)),
    Offset(0, by),
    speed,
  );
  await tester.pumpAndSettle();
}

void main() {
  final pages = <(String, int)>[
    ('/', heroApps.length),
    ('/services/', services.length - 1),
  ];

  for (final (page, last) in pages) {
    testWidgets('$page: a very hard swipe on a phone is one step', (
      tester,
    ) async {
      await pumpSite(tester, size: _phone, location: page);
      // First to the place where the phone is held, if that is not the top.
      if (_page(tester).pixels !=
          tester
              .renderObject<RenderPinned>(
                find
                    .byElementPredicate((e) => e.renderObject is RenderPinned)
                    .first,
              )
              .heldFrom) {
        await _swipe(tester, -600);
      }
      expect(_stop(tester), 0);
      for (var step = 1; step <= last; step++) {
        await _swipe(tester, -600);
        expect(_stop(tester), step);
      }
      final end = _page(tester).pixels;
      await _swipe(tester, -600);
      expect(_page(tester).pixels, greaterThan(end + 200), reason: 'and on');
      // Not with a strip of the next section under it: the held part has left the window.
      final pinned = tester.renderObject<RenderPinned>(
        find.byElementPredicate((e) => e.renderObject is RenderPinned).first,
      );
      expect(
        pinned.size.height - _page(tester).pixels,
        // No lower than the top bar, which is 64 high and stands 16 under the edge.
        inInclusiveRange(0, 80),
        reason: 'the next section is at the top of the window',
      );

      // Back up it stops at the last one first.
      while (_page(tester).pixels > end) {
        await _swipe(tester, 600);
        expect(_page(tester).pixels, greaterThanOrEqualTo(end - 0.01));
        if ((_page(tester).pixels - end).abs() < 0.01) {
          break;
        }
      }
      for (var step = last - 1; step >= 0; step--) {
        await _swipe(tester, 600);
        expect(_stop(tester), step);
      }
    });

    testWidgets('$page: a trackpad that runs out for a second is one step', (
      tester,
    ) async {
      await pumpSite(tester, size: _laptop, location: page);
      final pad = TestPointer(7, PointerDeviceKind.trackpad)
        ..hover(const Offset(700, 450));
      var now = Duration.zero;
      Future<void> flick(int way) async {
        var strength = 160.0;
        for (var i = 0; i < 70; i++) {
          await tester.sendEventToBinding(
            pad.scroll(Offset(0, strength * way), timeStamp: now),
          );
          now += const Duration(milliseconds: 16);
          await tester.pump(const Duration(milliseconds: 16));
          strength *= 0.94;
        }
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 300));
        now += const Duration(milliseconds: 300);
      }

      for (var step = 1; step <= last; step++) {
        await flick(1);
        expect(_stop(tester), step);
      }
      for (var step = last - 1; step >= 0; step--) {
        await flick(-1);
        expect(_stop(tester), step);
      }
    });
  }

  testWidgets('a second swipe does not wait for the first one to end', (
    tester,
  ) async {
    await pumpSite(tester, size: _laptop);
    final pad = TestPointer(7, PointerDeviceKind.trackpad)
      ..hover(const Offset(700, 450));
    var now = Duration.zero;
    for (var flick = 0; flick < 2; flick++) {
      var strength = 120.0;
      // Cut off by the next one, without any pause between them.
      for (var i = 0; i < 32; i++) {
        await tester.sendEventToBinding(
          pad.scroll(Offset(0, strength), timeStamp: now),
        );
        now += const Duration(milliseconds: 16);
        await tester.pump(const Duration(milliseconds: 16));
        strength *= 0.92;
      }
    }
    await tester.pumpAndSettle();
    expect(_stop(tester), 2);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('a finger that pulls only a little goes back', (tester) async {
    await pumpSite(tester, size: _laptop);
    await _swipe(tester, -600);
    expect(_stop(tester), 1);
    await tester.timedDragFrom(
      const Offset(300, 700),
      const Offset(0, -45),
      const Duration(milliseconds: 900),
    );
    await tester.pumpAndSettle();
    expect(_stop(tester), 1);
  });

  testWidgets('a tap in the middle of a step does not take it back', (
    tester,
  ) async {
    await pumpSite(tester, size: _laptop);
    await tester.flingFrom(const Offset(300, 700), const Offset(0, -300), 3000);
    await tester.pump(const Duration(milliseconds: 32));
    await tester.tapAt(const Offset(20, 450));
    await tester.pumpAndSettle();
    expect(_stop(tester), 1);
  });

  testWidgets('Page Down is one step', (tester) async {
    await pumpSite(tester, size: _laptop);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    expect(_stop(tester), 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    await tester.pumpAndSettle();
    expect(_stop(tester), 0);
  });
}
