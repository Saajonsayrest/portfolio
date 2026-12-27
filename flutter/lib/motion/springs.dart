import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

/// The three springs of the site. A spring has no duration: it goes to a place and carries its speed
/// over when that place changes on the way, which a curve cannot do.
abstract final class Springs {
  /// Answers at once and hardly swings: a press, a button, the drop at the mouse.
  static final SpringDescription snappy = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 900,
    ratio: 0.86,
  );

  /// Comes to rest softly: a phone that follows the mouse, a swipe that settles.
  static final SpringDescription soft = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 170,
    ratio: 0.92,
  );

  /// Slow and without any swing: a large pane.
  static final SpringDescription heavy = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 110,
  );

  /// One run of a [spring], for an `AnimationController.animateWith` or a scroll position. It ends
  /// exactly on [to]. [precision] is how close counts as arrived, in the unit of the value.
  static SpringSimulation run(
    SpringDescription spring, {
    required double from,
    required double to,
    double velocity = 0,
    double precision = 0.001,
  }) => SpringSimulation(
    spring,
    from,
    to,
    velocity,
    snapToEnd: true,
    // Twenty times per second is about how fast these springs still move at that distance.
    tolerance: Tolerance(distance: precision, velocity: precision * 20),
  );
}

/// Some numbers that follow their goals with one [spring], on one clock.
///
/// A new goal never starts again from rest: every number keeps its place and its speed. The movement
/// is worked out from the time, so it is the same at 60 and at 120 frames per second. The clock stops
/// when all of them have arrived, and then nothing runs until the next goal.
///
/// The owner calls [dispose], before `super.dispose()` of its `State`.
class SpringVector extends ChangeNotifier {
  SpringVector(
    List<double> start, {
    required TickerProvider vsync,
    required this.spring,
    this.precision = 0.001,
  }) : _at = Float64List.fromList(start),
       _speed = Float64List(start.length),
       _goal = Float64List.fromList(start),
       _runs = List<SpringSimulation?>.filled(start.length, null) {
    _ticker = vsync.createTicker(_tick);
  }

  /// Used from the next goal on. It may be changed at any time.
  SpringDescription spring;

  /// How close to the goal counts as arrived.
  final double precision;

  final Float64List _at;
  final Float64List _speed;
  final Float64List _goal;
  final List<SpringSimulation?> _runs;
  late final Ticker _ticker;

  /// Seconds on the clock at the last frame, and when the present run began.
  double _now = 0;
  double _began = 0;

  double operator [](int index) => _at[index];

  /// Units per second.
  double speedOf(int index) => _speed[index];

  double goalOf(int index) => _goal[index];

  bool get isMoving => _ticker.isActive;

  /// New goals, one for each number.
  void goTo(List<double> goals) {
    assert(goals.length == _at.length);
    if (listEquals(goals, _goal)) {
      return;
    }
    _goal.setAll(0, goals);
    if (!_ticker.isActive) {
      _now = 0;
      _ticker.start();
    }
    // From the last frame, not from this moment, so the next frame shows a full step.
    _began = _now;
    for (var i = 0; i < _at.length; i++) {
      _runs[i] = Springs.run(
        spring,
        from: _at[i],
        to: _goal[i],
        velocity: _speed[i],
        precision: precision,
      );
    }
  }

  /// Stands at these numbers at once, at rest.
  void jumpTo(List<double> places) {
    assert(places.length == _at.length);
    _ticker.stop();
    final same = listEquals(places, _at);
    _at.setAll(0, places);
    _goal.setAll(0, places);
    _speed.fillRange(0, _speed.length, 0);
    if (!same) {
      notifyListeners();
    }
  }

  void _tick(Duration elapsed) {
    _now = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    final time = _now - _began;
    var arrived = true;
    for (var i = 0; i < _at.length; i++) {
      final run = _runs[i]!;
      _at[i] = run.x(time);
      _speed[i] = run.dx(time);
      arrived = arrived && run.isDone(time);
    }
    if (arrived) {
      // Before the listeners hear of it, because one of them may set a new goal.
      _ticker.stop();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

/// One number on a spring.
class SpringValue extends SpringVector implements ValueListenable<double> {
  SpringValue(
    double start, {
    required super.vsync,
    required super.spring,
    super.precision,
  }) : super(<double>[start]);

  @override
  double get value => _at[0];
  double get velocity => _speed[0];

  double get target => _goal[0];
  set target(double goal) => goTo(<double>[goal]);

  void jump(double place) => jumpTo(<double>[place]);
}

/// A place in the plane on a spring.
class SpringPoint extends SpringVector implements ValueListenable<Offset> {
  SpringPoint(
    Offset start, {
    required super.vsync,
    required super.spring,
    super.precision,
  }) : super(<double>[start.dx, start.dy]);

  @override
  Offset get value => Offset(_at[0], _at[1]);

  /// Units per second.
  Offset get velocity => Offset(_speed[0], _speed[1]);

  Offset get target => Offset(_goal[0], _goal[1]);
  set target(Offset goal) => goTo(<double>[goal.dx, goal.dy]);

  void jump(Offset place) => jumpTo(<double>[place.dx, place.dy]);
}
