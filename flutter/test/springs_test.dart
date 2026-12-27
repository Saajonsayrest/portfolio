import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/motion/springs.dart';

/// One frame of a 120 Hz screen.
const Duration kFrame = Duration(microseconds: 8333);

/// Nothing runs any more, so a page that stands still costs nothing.
void expectAsleep(WidgetTester tester) {
  expect(tester.binding.transientCallbackCount, 0, reason: 'a clock is on');
  expect(tester.binding.hasScheduledFrame, isFalse, reason: 'a frame waits');
}

void main() {
  testWidgets('a value goes to its target, lands exactly on it and sleeps', (
    tester,
  ) async {
    final value = SpringValue(0, vsync: tester, spring: Springs.soft);
    addTearDown(value.dispose);
    expectAsleep(tester);

    value.target = 100;
    await tester.pump();
    await tester.pump(kFrame);
    expect(value.value, greaterThan(0));
    expect(value.isMoving, isTrue);

    final frames = await tester.pumpAndSettle(kFrame);
    expect(value.value, 100);
    expect(value.velocity, 0);
    expect(value.isMoving, isFalse);
    expect(frames * 8.333, lessThan(1500), reason: 'it takes too long');
    expectAsleep(tester);

    // The same target again is no reason to wake up.
    value.target = 100;
    expectAsleep(tester);
  });

  // Sajon asked for calm motion, so no spring of the site may swing in a way that can be seen.
  testWidgets('no spring goes past its target by more than one per cent', (
    tester,
  ) async {
    for (final spring in <SpringDescription>[
      Springs.snappy,
      Springs.soft,
      Springs.heavy,
    ]) {
      final run = Springs.run(spring, from: 0, to: 100);
      var most = 0.0;
      for (var time = 0.0; time < 3; time += 1 / 120) {
        most = run.x(time) > most ? run.x(time) : most;
      }
      expect(most, lessThan(101));
    }
  });

  testWidgets('a new target on the way keeps the place and the speed', (
    tester,
  ) async {
    for (final spring in <SpringDescription>[
      Springs.snappy,
      Springs.soft,
      Springs.heavy,
    ]) {
      final value = SpringValue(0, vsync: tester, spring: spring);
      value.target = 100;
      await tester.pump();
      for (var i = 0; i < 8; i++) {
        await tester.pump(kFrame);
      }
      final place = value.value;
      final speed = value.velocity;
      expect(speed, greaterThan(50));

      // Back to where it came from. It has to brake first, so it still goes on for a moment.
      value.target = 0;
      expect(value.value, place);
      expect(value.velocity, speed);
      await tester.pump(const Duration(milliseconds: 1));
      expect(value.value, greaterThan(place));
      expect(value.velocity, closeTo(speed, speed * 0.25));

      await tester.pumpAndSettle();
      expect(value.value, 0);
      value.dispose();
    }
  });

  testWidgets('the way is the same at 60 and at 120 frames per second', (
    tester,
  ) async {
    final values = <double>[];
    for (final frame in <int>[16000, 8000]) {
      final value = SpringValue(0, vsync: tester, spring: Springs.soft);
      value.target = 100;
      await tester.pump();
      for (var time = 0; time < 160000; time += frame) {
        await tester.pump(Duration(microseconds: frame));
      }
      values.add(value.value);
      value.dispose();
    }
    expect(values.first, closeTo(values.last, 1e-9));
    expect(values.first, isNot(closeTo(100, 0.5)));
  });

  test('a run ends on its target', () {
    final run = Springs.run(Springs.soft, from: 0, to: 1, velocity: 3);
    expect(run.x(0), 0);
    expect(run.dx(0), closeTo(3, 1e-9));
    expect(run.isDone(3), isTrue);
    expect(run.x(3), 1);
  });
}
