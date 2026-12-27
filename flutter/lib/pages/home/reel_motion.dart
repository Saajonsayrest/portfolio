import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../design/motion.dart';
import '../../showcase/studio_clock.dart' show studioHoldStill;

/// Moves the screens inside the phone of the hero. The hero owns one and hands it to the phone, to
/// the arrows and to the caption, which stand in different places.
///
/// The screens are a ring: after the last one comes the first one again. The page moves them while
/// it scrolls, and they go on by themselves while it rests. A scroll goes on from the screen that is
/// shown, wherever the ring is.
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

  /// How long a screen stays before the next one comes.
  static const Duration each = Duration(milliseconds: 4600);

  /// The same after the visitor has moved the screens: time to look at the one they chose.
  static const Duration afterHand = Duration(seconds: 9);

  /// Which screen is shown, counted on without end: 1.5 is half way from screen 1 to screen 2, and
  /// [count] is the first screen again.
  final AnimationController place;

  /// Only for a visitor who asked for less motion: the new screen fades in at its place.
  final AnimationController fade;

  /// The screen that is shown, 0 to [count] - 1. It changes as soon as it is clear where the
  /// screens go, so the colour and the words do not wait for them to stand still.
  final ValueNotifier<int> front = ValueNotifier<int>(0);

  /// The switch of the visitor: whether the screens may go on by themselves.
  final ValueNotifier<bool> plays = ValueNotifier<bool>(true);

  /// Whether the last change came from a button or a key. Only then a screen reader hears it.
  bool byHand = false;

  bool _reduced = false;
  bool _awake = false;
  bool _gone = false;
  Timer? _next;
  final Set<Object> _busy = <Object>{};

  bool get reduced => _reduced;
  set reduced(bool value) {
    _reduced = value;
    _wait(each);
  }

  /// False while the phone is off screen or the browser tab is hidden.
  set awake(bool value) {
    if (value != _awake) {
      _awake = value;
      _wait(each);
    }
  }

  /// Whether the screens ever move by themselves for this visitor.
  bool get canPlay => !_reduced && !studioHoldStill;

  void togglePlay() {
    plays.value = !plays.value;
    // The hand is still on the button. That does not count, or nothing would start.
    _busy.clear();
    _wait(const Duration(milliseconds: 900));
  }

  /// The mouse or the keyboard focus is on [who], a control. The screens wait, so a link does not
  /// change under the hand that reaches for it.
  void use(Object who, {required bool on}) {
    if (on ? _busy.add(who) : _busy.remove(who)) {
      _wait(each);
    }
  }

  void _wait(Duration time) {
    _next?.cancel();
    _next = null;
    if (_gone || !_awake || !canPlay || !plays.value || _busy.isNotEmpty) {
      return;
    }
    _next = Timer(time, () {
      byHand = false;
      _goTo(_target + 1);
      _wait(each);
    });
  }

  /// Where the screens stand or are on their way to.
  int _target = 0;

  /// Calm: no bounce at the end.
  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 130,
    ratio: 1,
  );
  static const Tolerance _still = Tolerance(distance: 0.0005, velocity: 0.005);

  /// The arrows: one screen on, or one back.
  void step(int by) {
    byHand = true;
    _goTo(_target + by);
    _wait(afterHand);
  }

  /// The page has scrolled by that many screens.
  void scrolled(int by) {
    byHand = false;
    _goTo(_target + by);
    _wait(afterHand);
  }

  /// The page opened with the screens already scrolled that far.
  void startAt(int screen) {
    _aim(screen);
    place.value = screen.toDouble();
  }

  void _aim(int target) {
    _target = target;
    front.value = target % count;
  }

  void _goTo(int target) {
    final changed = target != place.value.round();
    _aim(target);
    if (_reduced) {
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
        // Screens on their way keep their speed, so a long scroll is one movement.
        place.isAnimating ? place.velocity : 0,
        snapToEnd: true,
        tolerance: _still,
      ),
    );
  }

  void dispose() {
    _gone = true;
    _next?.cancel();
    place.dispose();
    fade.dispose();
    front.dispose();
    plays.dispose();
  }
}
