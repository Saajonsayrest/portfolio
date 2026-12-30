import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../widgets/pinned_steps.dart';

/// The scroll controller of a page. It does two things that the scroll of Flutter does not:
///
/// * A mouse wheel moves the page a whole notch at once, which looks like a jump. Here the page glides
///   to the next notch. A trackpad and a finger send small steps of their own and go straight through.
/// * Where a [PinnedSteps] holds the page, one swipe is one step, however hard it is. The page also
///   stops where such a part begins or ends, so nobody flies past it.
class GlideController extends ScrollController {
  GlideController({super.initialScrollOffset});

  /// Whether the last scroll came from a mouse wheel and may glide, and when it came. Set them with
  /// [note], before the page handles the event.
  bool _wheel = false;
  Duration _time = Duration.zero;

  void note(PointerSignalEvent event, {required bool still}) {
    _wheel = !still && event.kind == PointerDeviceKind.mouse;
    _time = event.timeStamp;
  }

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _GlidePosition(
    owner: this,
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
  );
}

class _GlidePosition extends ScrollPositionWithSingleContext
    implements StepScroll {
  _GlidePosition({
    required this.owner,
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
  });

  final GlideController owner;

  @override
  List<double> Function()? stops;

  List<double> get _stops => stops?.call() ?? const <double>[];

  /// Where the page is on its way to, while it is in a [_Glide].
  double _goal = 0;

  /// Where the page stands, or will stand in a moment.
  double get _base => activity is _Glide ? _goal : pixels;

  /// How far one movement may bring the page that begins at [from]: to the stop before it and to the
  /// one after it. Outside the held part there is no end.
  (double, double) _room(double from) {
    var low = double.negativeInfinity;
    var high = double.infinity;
    for (final stop in _stops) {
      if (stop < from - 1) {
        low = stop;
      } else if (stop > from + 1) {
        high = stop;
        break;
      }
    }
    return (low, high);
  }

  /// Whether the page is held at [place].
  bool _held(double place) {
    final all = _stops;
    return all.length > 1 && place > all.first - 1 && place < all.last + 1;
  }

  // ---- One step -------------------------------------------------------------------------------

  /// Quick, and it comes to rest softly.
  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 180,
    ratio: 1,
  );

  /// Goes to [stop], with the speed the finger has given the page.
  void _stepTo(double stop, [double velocity = 0]) {
    final way = stop - pixels;
    if (way.abs() < 0.5) {
      super.goBallistic(0);
      return;
    }
    // Any faster, and the spring would swing past the stop.
    final most = way.abs() * math.sqrt(_spring.stiffness);
    _goal = stop;
    beginActivity(
      _Glide.simulation(
        this,
        SpringSimulation(
          _spring,
          pixels,
          stop,
          velocity.clamp(-most, most).toDouble(),
          snapToEnd: true,
        ),
        vsync: context.vsync,
      ),
    );
  }

  // ---- A finger -------------------------------------------------------------------------------

  /// Where the page stood when the finger came down, and how far this finger may bring it. Null
  /// without a finger.
  (double base, double low, double high)? _hand;

  /// Where the page was when the finger began to move. Null while it only rests.
  double? _pulledFrom;

  /// A finger this fast wants the next step, in pixels per second.
  static const double _fling = 120;

  /// And so does a slower one that has pulled the page this share of the way.
  static const double _enough = 0.2;

  @override
  ScrollHoldController hold(VoidCallback holdCancelCallback) {
    final base = _base;
    final (low, high) = _room(base);
    _hand = (base, low, high);
    _pulledFrom = null;
    return super.hold(holdCancelCallback);
  }

  @override
  Drag drag(DragStartDetails details, VoidCallback dragCancelCallback) {
    // The scroll bar has no kind. It goes wherever it is pulled.
    if (details.kind == null) {
      _hand = null;
    }
    _pulledFrom = pixels;
    return super.drag(details, dragCancelCallback);
  }

  @override
  double setPixels(double newPixels) {
    final hand = _hand;
    return super.setPixels(
      hand != null && activity is DragScrollActivity
          ? newPixels.clamp(hand.$2, hand.$3).toDouble()
          : newPixels,
    );
  }

  @override
  void goBallistic(double velocity) {
    final hand = _hand;
    final from = _pulledFrom;
    _hand = null;
    _pulledFrom = null;
    if (hand == null || outOfRange) {
      super.goBallistic(velocity);
      return;
    }
    final (base, low, high) = hand;
    if (_held(pixels)) {
      final to = from == null
          ? base
          : _choose(velocity, from: from, base: base, low: low, high: high);
      if (to.isFinite) {
        _stepTo(to, velocity);
        return;
      }
    } else if (physics.createBallisticSimulation(this, velocity)
        case final flight?) {
      // It flies over a free part of the page. If that would end in the held part, it stops there.
      final end = flight.x(60);
      if (end > high || end < low) {
        _stepTo(end > high ? high : low, velocity);
        return;
      }
    }
    super.goBallistic(velocity);
  }

  /// Where a finger that has let go wants the page.
  double _choose(
    double velocity, {
    required double from,
    required double base,
    required double low,
    required double high,
  }) {
    final pulled = pixels - from;
    final least = PinnedSteps.eachFor(viewportDimension) * _enough;
    final down = velocity.abs() > _fling
        ? velocity > 0
        : (pulled.abs() > least ? pulled > 0 : null);
    return switch (down) {
      null => _held(base) ? base : pixels,
      // It has only taken back a part of the step that was on its way.
      true when pixels < base - 1 => base,
      false when pixels > base + 1 => base,
      true => high,
      false => low,
    };
  }

  // ---- A wheel or a trackpad ------------------------------------------------------------------

  /// One movement of the hand is many events in a row. This is the pause after which a new one begins.
  static const Duration _pause = Duration(milliseconds: 170);

  /// Less than this is only a finger that rests.
  static const double _touch = 8;

  Timer? _end;
  bool _down = true;
  double _sum = 0;

  /// This movement has had its step. What still comes is the page running out.
  bool _spent = false;
  Duration _spentAt = Duration.zero;

  /// The strongest event of this movement, and the weakest since its step.
  double _peak = 0;
  double _calm = double.infinity;

  void _begin({required bool down}) {
    _down = down;
    _sum = 0;
    _spent = false;
    _peak = 0;
    _calm = double.infinity;
  }

  void _spend() {
    _spent = true;
    _spentAt = owner._time;
    _calm = double.infinity;
  }

  /// A trackpad goes on for a second after the fingers have left it, always a little weaker. When it
  /// gets clearly stronger again, or stays strong, the hand is there and wants more.
  bool _wantsMore(double strength) {
    final since = owner._time - _spentAt;
    if (since < const Duration(milliseconds: 380)) {
      return false;
    }
    return strength > _calm * 2 + 6 ||
        (since > const Duration(milliseconds: 700) && strength >= _peak * 0.8);
  }

  @override
  void pointerScroll(double delta) {
    if (_stops.isEmpty || delta == 0) {
      _scrollFree(delta);
      return;
    }
    _hand = null;
    final down = delta > 0;
    final strength = delta.abs();
    if (_end == null || down != _down || (_spent && _wantsMore(strength))) {
      _begin(down: down);
    }
    _end?.cancel();
    _end = Timer(_pause, () => _end = null);
    _peak = math.max(_peak, strength);
    if (_spent) {
      _calm = math.min(_calm, strength);
      return;
    }

    final base = _base;
    final (low, high) = _room(base);
    final stop = down ? high : low;
    if (stop.isFinite && _held(base)) {
      _sum += strength;
      if (_sum >= _touch) {
        _spend();
        _stepTo(stop);
      }
      return;
    }
    // A free part of the page, up to the place where it is held.
    final passes = down ? base + delta >= stop : base + delta <= stop;
    if (passes) {
      _spend();
      _stepTo(stop);
    } else {
      _scrollFree(delta);
    }
  }

  /// Long enough to run into the next notch of a turning wheel.
  static const Duration _notch = Duration(milliseconds: 240);

  void _scrollFree(double delta) {
    // A wheel that reports small steps is smooth already.
    if (!owner._wheel || delta.abs() < 20) {
      super.pointerScroll(delta);
      return;
    }
    final goal = (_base + delta)
        .clamp(minScrollExtent, maxScrollExtent)
        .toDouble();
    if (goal == pixels) {
      return;
    }
    _goal = goal;
    beginActivity(
      _Glide(
        this,
        from: pixels,
        to: goal,
        duration: _notch,
        // Starts at full speed, so a new notch never brakes the page.
        curve: Curves.easeOutCubic,
        vsync: context.vsync,
      ),
    );
  }

  // ---- The keyboard ---------------------------------------------------------------------------

  /// The arrow keys, Space, Page Up and Page Down. A key that is held down waits for each step.
  @override
  Future<void> moveTo(
    double to, {
    Duration? duration,
    Curve? curve,
    bool? clamp = true,
  }) {
    final base = _base;
    final (low, high) = _room(base);
    final stop = to > pixels ? high : low;
    if (stop.isFinite && _held(base)) {
      if (activity is! _Glide) {
        _stepTo(stop);
      }
      return Future<void>.value();
    }
    return super.moveTo(
      to.clamp(low, high).toDouble(),
      duration: duration,
      curve: curve,
      clamp: clamp,
    );
  }

  @override
  void dispose() {
    _end?.cancel();
    super.dispose();
  }
}

/// Links and buttons stay awake under the mouse while the page glides.
class _Glide extends DrivenScrollActivity {
  _Glide(
    super.delegate, {
    required super.from,
    required super.to,
    required super.duration,
    required super.curve,
    required super.vsync,
  });

  _Glide.simulation(super.delegate, super.simulation, {required super.vsync})
    : super.simulation();

  @override
  bool get shouldIgnorePointer => false;
}
