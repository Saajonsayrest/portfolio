import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Tests hold the phone still: the clock never starts, so `pumpAndSettle` settles and golden
/// images do not depend on the time. A test of motion sets this to false and pumps by hand.
/// Set to true in `test/flutter_test_config.dart`.
bool studioHoldStill = false;

/// One clock for everything that moves by itself inside the phone: the picture, the waveform and
/// the scan line.
///
/// It ticks only while something asks for it with [need], so a paused player costs nothing. It is
/// a [Ticker], so it also stops while the phone is off screen (the surrounding `TickerMode` is
/// off), and it does not start at all with reduced motion.
class StudioClock extends ChangeNotifier {
  StudioClock(TickerProvider vsync) {
    _ticker = vsync.createTicker(_onTick);
  }

  late final Ticker _ticker;
  final Set<Object> _needs = <Object>{};
  bool _reduced = false;
  double _seconds = 0;
  Duration _last = Duration.zero;

  /// Seconds the clock has run. Frozen while it is stopped.
  double get seconds => _seconds;

  /// Seconds since the last tick. Zero at the start.
  double lastDelta = 0;

  /// True while the clock really ticks. A started clock under a muted `TickerMode` (the phone is
  /// off screen) is not ticking.
  bool get running => _ticker.isTicking;

  /// [who] needs the clock from now on, or no longer.
  void need(Object who, {required bool wanted}) {
    if (wanted ? _needs.add(who) : _needs.remove(who)) {
      _sync();
    }
  }

  /// Follows the visitor's setting for less motion.
  void update({required bool reducedMotion}) {
    _reduced = reducedMotion;
    _sync();
  }

  void _sync() {
    final shouldRun = _needs.isNotEmpty && !_reduced && !studioHoldStill;
    if (shouldRun && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
      lastDelta = 0;
    }
  }

  void _onTick(Duration elapsed) {
    final step =
        (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;
    // The ticker's own time goes on while the phone is off screen. Without a limit everything
    // would jump when it comes back.
    lastDelta = math.min(step, 0.1);
    _seconds += lastDelta;
    notifyListeners();
  }

  /// Moves time on by hand. Used by tests, because a held phone never ticks.
  @visibleForTesting
  void advance(double seconds) {
    lastDelta = seconds;
    _seconds += seconds;
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

class StudioClockScope extends InheritedWidget {
  const StudioClockScope({
    required this.clock,
    required super.child,
    super.key,
  });

  final StudioClock clock;

  static StudioClock of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<StudioClockScope>();
    assert(scope != null, 'StudioClockScope is missing above this widget');
    return scope!.clock;
  }

  @override
  bool updateShouldNotify(StudioClockScope oldWidget) =>
      oldWidget.clock != clock;
}
