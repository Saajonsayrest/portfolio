import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../design/motion.dart';

/// Moves the screens inside the phone of the hero. The hero owns one and hands it to the phone, to
/// the arrows and to the card with the app icons, which stand in different places.
///
/// Nothing moves by itself. While the page scrolls the screens go with the finger, and when it lets go
/// they come to rest on one screen. The top of the page is always the first screen, the call, and the
/// end of the way is always the last app, also after the arrows or an icon have shown another one.
///
/// For the arrows the screens are a ring: after the last one comes the first one again.
class ReelMotion {
  ReelMotion({required TickerProvider vsync, required this.count})
    : place = AnimationController.unbounded(vsync: vsync),
      fade = AnimationController(
        vsync: vsync,
        duration: Motion.fast,
        value: 1,
        // Flutter cuts every animation to a twentieth when the visitor asks for less motion. This
        // fade is what takes the place of the movement, so it keeps its time.
        animationBehavior: AnimationBehavior.preserve,
      );

  final int count;

  /// Which screen is shown, counted on without end: 1.5 is half way from screen 1 to screen 2, and
  /// [count] is the first screen again.
  final AnimationController place;

  /// Only for a visitor who asked for less motion: the new screen fades in at its place.
  final AnimationController fade;

  /// The screen that is shown, 0 to [count] - 1. It changes as soon as it is clear where the
  /// screens go, so the colour and the words do not wait for them to stand still.
  final ValueNotifier<int> front = ValueNotifier<int>(0);

  /// Whether the last change came from a button or a key. Only then a screen reader hears it.
  bool byHand = false;

  bool reduced = false;

  /// Where the screens stand or are on their way to.
  int _target = 0;

  /// Where the page is, counted in screens, and how far the arrows or an icon have brought the screens
  /// ahead of it. The rest of the way takes that back, see [follow].
  double _page = 0;
  double _ahead = 0;

  /// Whether the page went down last.
  bool _down = true;

  /// Calm: no bounce at the end.
  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 150,
    ratio: 1,
  );
  static const Tolerance _still = Tolerance(distance: 0.0005, velocity: 0.005);

  /// The arrows: one screen on, or one back.
  void step(int by) {
    byHand = true;
    _ahead += by;
    _goTo(_target + by);
  }

  /// Straight to [screen], the shorter way round.
  void show(int screen) {
    var by = (screen - _target) % count;
    if (by > count / 2) {
      by -= count;
    }
    if (by != 0) {
      step(by);
    }
  }

  /// The screens are not where the page says after they came to rest. They catch up while the finger
  /// moves, by this share of its way. So they always go where it goes.
  static const double _catchUp = 0.6;

  /// A screen is the one that is shown a little after the half, and gives that up a little before
  /// it. Without that, fingers that rest on a trackpad there would push it to and fro.
  static const double _over = 0.56;

  /// The page has scrolled to [at], counted in screens, which is [by] more than before.
  void follow(double at, double by) {
    byHand = false;
    _comeRound();
    // What the arrows are ahead gets less with the way that is left: nothing of it is there any more
    // at the top, and nothing at the end.
    final last = count - 1.0;
    final before = by > 0 ? last - _page : _page;
    final left = by > 0 ? last - at : at;
    _ahead = before <= 0
        ? 0
        : _ahead.clamp(-_page, last - _page) * (left / before);
    _page = at;
    // A finger that lets go slips back by a hair. That is no change of mind.
    if (by.abs() > 0.01) {
      _down = by > 0;
    }
    if (reduced) {
      final goal = (_ahead + at).round();
      if (goal != _target) {
        _goTo(goal);
      }
      return;
    }
    final goal = _ahead + at;
    final lag = place.value + by - goal;
    final rest = lag.sign * math.max(0, lag.abs() - by.abs() * _catchUp);
    place.value = rest.abs() < 1e-6 ? goal : goal + rest;
    if ((place.value - _target).abs() > _over) {
      _aim(place.value.round());
    }
  }

  /// The arrows may have gone round the ring. The page counts from the first round again, and the
  /// same screen is shown.
  void _comeRound() {
    final rounds = (_target / count).floor() * count;
    if (rounds != 0) {
      _target -= rounds;
      _ahead -= rounds;
      place.value -= rounds;
    }
  }

  /// This share of a screen in the direction of the finger is enough to go on to the next one.
  static const double _enough = 0.26;

  /// Less than this since the page last stood still is no wish for another screen.
  static const double _slip = 0.12;
  double _restedAt = 0;

  /// The finger has let go and the page stands still.
  void rest() {
    if (reduced) {
      return;
    }
    var goal = _target;
    if (_page == 0) {
      goal = 0;
      _restedAt = 0;
    } else if ((_page - _restedAt).abs() >= _slip) {
      const lean = 0.5 - _enough;
      goal = (_ahead + _page + (_down ? lean : -lean)).round().clamp(
        0,
        count - 1,
      );
      _restedAt = _page;
    }
    if (goal != place.value) {
      _goTo(goal);
    } else {
      _aim(goal);
    }
  }

  /// The page opened with the screens already scrolled to [at].
  void startAt(double at) {
    _page = at;
    _restedAt = at;
    _aim((_ahead + at).round());
    place.value = _target.toDouble();
  }

  void _aim(int target) {
    _target = target;
    front.value = target % count;
  }

  void _goTo(int target) {
    final changed = target != place.value.round();
    _aim(target);
    if (reduced) {
      place.value = target.toDouble();
      if (changed) {
        fade.forward(from: 0);
      }
      return;
    }
    place.animateWith(
      SpringSimulation(
        _spring,
        place.value,
        target.toDouble(),
        // Screens on their way keep their speed.
        place.isAnimating ? place.velocity : 0,
        snapToEnd: true,
        tolerance: _still,
      ),
    );
  }

  void dispose() {
    place.dispose();
    fade.dispose();
    front.dispose();
  }
}
