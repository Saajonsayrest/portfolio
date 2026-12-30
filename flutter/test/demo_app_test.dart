// The live phone of /services/ (lib/main_demo.dart), the way the page uses it.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/main_demo.dart';
import 'package:sajon_portfolio/platform/demo_line.dart';
import 'package:sajon_portfolio/showcase/studio_clock.dart';
import 'package:sajon_portfolio/showcase/studio_phone.dart';
import 'package:sajon_portfolio/showcase/studio_screen.dart';
import 'package:sajon_portfolio/showcase/studio_widgets.dart';

void main() {
  /// The size of the screen on a phone, on a laptop and on a small phone.
  const sizes = <Size>[Size(316, 686), Size(330, 717), Size(250, 543)];

  Future<ValueNotifier<DemoState>> start(WidgetTester tester, Size size) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = ValueNotifier<DemoState>(const DemoState());
    addTearDown(state.dispose);
    await tester.pumpWidget(DemoApp(state));
    return state;
  }

  Future<void> live(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 40) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  for (final size in sizes) {
    testWidgets('every demo runs at $size, with and without the tray', (
      tester,
    ) async {
      studioHoldStill = false;
      addTearDown(() => studioHoldStill = true);
      final state = await start(tester, size);
      for (final covered in <double>[0, 180, 240, 400]) {
        for (final scene in DemoScene.values) {
          for (final night in <bool>[false, true]) {
            state.value = DemoState(
              scene: scene.index,
              covered: covered,
              night: night,
              runs: true,
            );
            await live(tester, 2400);
            expect(tester.takeException(), isNull, reason: '$scene $covered');
          }
        }
      }
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('every button of every demo can be tapped', (tester) async {
    studioHoldStill = false;
    addTearDown(() => studioHoldStill = true);
    final state = await start(tester, sizes.first);
    for (final scene in DemoScene.values) {
      state.value = DemoState(scene: scene.index, covered: 180, runs: true);
      await live(tester, 2000);
      final count = find.byType(StudioTap).evaluate().length;
      // The one that moves an app to Flutter has a handle that is dragged.
      expect(count, scene == DemoScene.move ? 0 : isPositive, reason: '$scene');
      for (var i = 0; i < count; i++) {
        final taps = find.byType(StudioTap).hitTestable();
        if (i < taps.evaluate().length) {
          await tester.tap(taps.at(i), warnIfMissed: false);
          await live(tester, 600);
        }
        expect(tester.takeException(), isNull, reason: '$scene $i');
      }
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Pay tells the page when its screen turns light, and deep', (
    tester,
  ) async {
    studioHoldStill = false;
    addTearDown(() => studioHoldStill = true);
    final state = await start(tester, sizes.first);
    final pay = DemoScene.pay.index;
    state.value = DemoState(scene: pay, covered: 180, runs: true);
    await live(tester, 400);
    expect(debugTone, isTrue, reason: 'the code on the brand colour');
    await tester.tap(find.byType(StudioTap).first);
    await live(tester, 800);
    expect(debugTone, isFalse, reason: 'the keys on a light page');
    state.value = DemoState(scene: pay, night: true, covered: 180, runs: true);
    await live(tester, 400);
    expect(debugTone, isTrue, reason: 'at night everything is dark');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('nothing moves while the page shows its picture', (tester) async {
    studioHoldStill = false;
    addTearDown(() => studioHoldStill = true);
    final state = await start(tester, sizes.first);
    state.value = const DemoState(scene: 2, runs: true);
    await live(tester, 1200);
    expect(tester.binding.transientCallbackCount, isPositive);
    state.value = state.value.resting();
    await live(tester, 1200);
    expect(tester.binding.transientCallbackCount, 0);
    expect(find.byType(StudioScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
