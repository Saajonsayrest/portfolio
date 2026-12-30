import 'dart:collection';
import 'dart:ui' show FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../platform/touch.dart';

/// True once this device has shown that clear glass is too much for it. Every pane then stops looking
/// at the page behind it and becomes a plain pane of the same colour (see `Glass`). A phone starts so.
final ValueNotifier<bool> calmGlass = ValueNotifier<bool>(drawsLight);

/// Watches how long the frames take while the page scrolls, and turns [calmGlass] on when too many of
/// them are late. A visitor with a slow phone gets a simpler bar and not a page that stutters.
///
/// It only ever goes one way in a visit, so the glass never flips to and fro.
class FrameWatch {
  bool _listening = false;
  Duration _scrolledAt = Duration.zero;
  int _seen = 0;

  /// The last frames of a scroll, true for each that was late.
  final Queue<bool> _late = Queue<bool>();

  /// The first frames load pictures and letters. They say nothing about the glass.
  static const int _warmUp = 60;
  static const int _window = 90;
  static const int _tooMany = 32;

  /// Longer than one frame at 60 per second, with a little air.
  static const Duration _limit = Duration(milliseconds: 20);

  static Duration get _now =>
      SchedulerBinding.instance.currentSystemFrameTimeStamp;

  void start() {
    if (kIsWeb && !_listening && !calmGlass.value) {
      _listening = true;
      SchedulerBinding.instance.addTimingsCallback(_onTimings);
    }
  }

  void stop() {
    if (_listening) {
      _listening = false;
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    }
  }

  /// The page has just moved.
  void scrolled() => _scrolledAt = _now;

  void _onTimings(List<FrameTiming> timings) {
    if (_now - _scrolledAt > const Duration(milliseconds: 250)) {
      return;
    }
    for (final timing in timings) {
      _seen++;
      if (_seen <= _warmUp) {
        continue;
      }
      _late.add(
        timing.buildDuration > _limit || timing.rasterDuration > _limit,
      );
      if (_late.length > _window) {
        _late.removeFirst();
      }
    }
    if (_late.where((late) => late).length >= _tooMany) {
      calmGlass.value = true;
      stop();
    }
  }
}
