import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// How far down the page the visitor is, 0 at its top and 1 at its end, for the line in the border of
/// the name.
///
/// * It only goes the way the page goes. The end of a page moves while its lower parts are built, so a
///   plain share of the page would jump to and fro. Here each bit of the scroll takes its share of the
///   way that is left, and the line is full at the end and empty at the top.
/// * It glides. A wheel moves the page in jerks, and the line runs after it.
class ScrollWay extends ValueNotifier<double> {
  ScrollWay() : super(0);

  late final Ticker _ticker = Ticker(_glide);
  double _goal = 0;
  double? _at;
  Duration _last = Duration.zero;

  /// How quickly the line comes after the page.
  static const double _pull = 12;

  /// A new page.
  void reset() {
    _ticker.stop();
    _goal = 0;
    _at = null;
    value = 0;
  }

  /// The page has moved. With [still] the line is there at once.
  void follow(ScrollMetrics page, {required bool still}) {
    final end = page.maxScrollExtent;
    final at = math.max(0.0, math.min(page.pixels, end));
    final was = _at;
    _at = at;
    if (at <= 0) {
      _goal = 0;
    } else if (at >= end - 0.5) {
      _goal = 1;
    } else if (was == null || was >= end) {
      _goal = at / end;
    } else if (at > was) {
      _goal += (1 - _goal) * (at - was) / (end - was);
    } else {
      _goal *= at / was;
    }
    if (still) {
      _ticker.stop();
      value = _goal;
    } else if (value != _goal && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _glide(Duration now) {
    // A frame that came late does not make the line jump.
    final time = math.min((now - _last).inMicroseconds / 1e6, 0.04);
    _last = now;
    final left = (value - _goal) * math.exp(-time * _pull);
    if (left.abs() < 0.0006) {
      _ticker.stop();
      value = _goal;
    } else {
      value = _goal + left;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
