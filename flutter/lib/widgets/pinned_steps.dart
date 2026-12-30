import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../design/breakpoints.dart';

/// The scroll of a page that can stop at each step of a [PinnedSteps] (lib/shell/glide.dart).
abstract interface class StepScroll {
  /// Where the page stops, from top to bottom. Null or empty is nowhere.
  abstract List<double> Function()? stops;
}

/// Holds [child] still on the window while the page scrolls on, and turns that way into [steps]:
/// the hero shows the next app, the Services stage the next service. On a page with a [StepScroll]
/// one swipe is one step, however hard it is.
///
/// There are two ways to use it. With [onPlace] the child follows the finger: it hears every bit of
/// the scroll, and [onRest] when the finger has let go. With [onStep] the scroll only says when a step
/// comes, and the child plays the change by itself.
///
/// It has to be the first thing on its page. A child as high as the window is held from the start,
/// a higher one as soon as its lower edge is on the window. One that does not fill the window is not
/// held, because an empty strip would stand under it.
class PinnedSteps extends StatefulWidget {
  const PinnedSteps({
    required this.steps,
    required this.child,
    this.onStep,
    this.onPlace,
    this.onRest,
    this.onStart,
    this.holdAt = double.infinity,
    this.picked,
    super.key,
  }) : assert(
         (onStep == null) != (onPlace == null),
         'Either the steps or the places, not both',
       );

  /// How many steps there are. With 0 nothing is held.
  final int steps;

  /// How far the page scrolls at most before the child is held, for a child that is higher than the
  /// window and has its best part in the middle.
  final double holdAt;

  /// The step the child shows, when it can change by itself or by a tap. The page then takes the
  /// place of that step, so the next swipe goes on from what is shown (Sajon, 2026-12-30).
  final ValueListenable<int>? picked;

  /// The page was scrolled by this many steps, down (1) or up (-1).
  final ValueChanged<int>? onStep;

  /// The page is `at` this place, counted in steps, which is `by` more than before.
  final void Function(double at, double by)? onPlace;

  /// Nobody scrolls any more.
  final VoidCallback? onRest;

  /// The page opened in the middle, at this place, after the Back button.
  final ValueChanged<double>? onStart;
  final Widget child;

  /// How far the page scrolls for one step, in a window of that [height]. Short, so the page does not
  /// feel stuck under a thumb.
  static double eachFor(double height) =>
      (height * 0.28).clamp(170, 300).toDouble();

  /// The part of a step that the last one stays longer.
  static const double tail = 0.35;

  @override
  State<PinnedSteps> createState() => _PinnedStepsState();
}

class _PinnedStepsState extends State<PinnedSteps> {
  final GlobalKey _box = GlobalKey(debugLabel: 'Pinned');
  ScrollPosition? _position;
  int _step = 0;
  double _place = 0;
  bool _started = false;
  Timer? _rest;

  /// A mouse wheel stops and starts again between two notches. That is no rest.
  static const Duration _pause = Duration(milliseconds: 90);

  /// A step comes a little after the half, and goes back a little before it. Without that, fingers
  /// that rest on a trackpad there would push it to and fro.
  static const double _over = 0.56;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context)?.position;
    if (next != _position) {
      _leave();
      _position = next;
      _position?.addListener(_onScroll);
      if (next case final StepScroll page) {
        page.stops = _stops;
      }
    }
    _settle();
  }

  void _leave() {
    _position?.removeListener(_onScroll);
    if (_position case final StepScroll page when page.stops == _stops) {
      page.stops = null;
    }
  }

  /// Where the page has to be for each step, and for the section after them.
  List<double> _stops() {
    final box = _box.currentContext?.findRenderObject();
    if (box is! RenderPinned || !box.hasSize || !box.holds) {
      return const <double>[];
    }
    final layout = context.layout;
    final each = PinnedSteps.eachFor(layout.height);
    // The words of the next section stand right under the top bar.
    final bar = math.max(
      0,
      layout.topBarClearance + 16 - layout.sectionPadding / 2,
    );
    return <double>[
      for (var i = 0; i <= widget.steps; i++) box.heldFrom + i * each,
      // One more, where the child has left the window. Without it the page could rest with only a
      // strip of the next section under the child (Sajon, 2026-12-30).
      math.min(box.size.height - bar, _position!.maxScrollExtent),
    ];
  }

  @override
  void initState() {
    super.initState();
    widget.picked?.addListener(_onPicked);
  }

  /// The child is held, so the page can move to another step and nothing moves on the window.
  void _onPicked() {
    final position = _position;
    final box = _box.currentContext?.findRenderObject();
    // While the page scrolls, the scroll itself brought the step.
    if (!_started ||
        position == null ||
        position.isScrollingNotifier.value ||
        box is! RenderPinned ||
        !box.holds) {
      return;
    }
    final to = widget.picked!.value;
    final each = PinnedSteps.eachFor(MediaQuery.sizeOf(context).height);
    final last = box.heldFrom + widget.steps * each + each * PinnedSteps.tail;
    if (position.pixels < box.heldFrom - 1 ||
        position.pixels > last + 1 ||
        to == _at.round()) {
      return;
    }
    _step = to;
    _place = to.toDouble();
    position.jumpTo(box.heldFrom + to * each);
  }

  @override
  void didUpdateWidget(PinnedSteps oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.picked != widget.picked) {
      oldWidget.picked?.removeListener(_onPicked);
      widget.picked?.addListener(_onPicked);
    }
    if (oldWidget.steps != widget.steps) {
      _settle();
    }
  }

  /// Another window size gives the same place another step. That is no step of the visitor.
  void _settle() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _place = _at;
      _step = _place.round();
      if (!_started) {
        _started = true;
        if (_place > 0) {
          widget.onStart?.call(_place);
        }
      }
    });
  }

  void _waitForRest() {
    _rest?.cancel();
    _rest = Timer(_pause, () {
      if (_position?.isScrollingNotifier.value ?? false) {
        _waitForRest();
      } else {
        widget.onRest?.call();
      }
    });
  }

  /// Where the page is, in steps.
  double get _at {
    final box = _box.currentContext?.findRenderObject();
    if (box is! RenderPinned || !box.hasSize) {
      return 0;
    }
    final each = PinnedSteps.eachFor(MediaQuery.sizeOf(context).height);
    return (box.shift / each).clamp(0, widget.steps).toDouble();
  }

  void _onScroll() {
    if (!_started || !mounted) {
      return;
    }
    // Not in the middle of a layout, where nothing may be built.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
      return;
    }
    final at = _at;
    if (widget.onPlace case final tell?) {
      final by = at - _place;
      if (by != 0) {
        _place = at;
        tell(at, by);
        _waitForRest();
      }
      return;
    }
    if ((at - _step).abs() < _over) {
      return;
    }
    final by = at.round() - _step;
    _step += by;
    widget.onStep!(by);
  }

  @override
  void dispose() {
    _rest?.cancel();
    widget.picked?.removeListener(_onPicked);
    _leave();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final window = MediaQuery.sizeOf(context).height;
    return _Pinned(
      key: _box,
      position: _position,
      window: window,
      holdAt: widget.holdAt,
      way: widget.steps == 0
          ? 0
          : PinnedSteps.eachFor(window) * (widget.steps + PinnedSteps.tail),
      // Its own layer, so a scroll moves it and paints nothing of it again.
      child: RepaintBoundary(child: widget.child),
    );
  }
}

class _Pinned extends SingleChildRenderObjectWidget {
  const _Pinned({
    required this.position,
    required this.window,
    required this.holdAt,
    required this.way,
    super.child,
    super.key,
  });

  final ScrollPosition? position;
  final double window;
  final double holdAt;
  final double way;

  @override
  RenderPinned createRenderObject(BuildContext context) =>
      RenderPinned(position, window, holdAt, way);

  @override
  void updateRenderObject(BuildContext context, RenderPinned renderObject) {
    renderObject
      ..position = position
      ..window = window
      ..holdAt = holdAt
      ..way = way;
  }
}

/// The render object of [PinnedSteps]: as high as its child and the [way] it is held, and the child
/// goes down in it as far as the page has scrolled. That is worked out while painting, so the child
/// is never one frame behind the page.
class RenderPinned extends RenderProxyBox {
  RenderPinned(this._position, this._window, this._holdAt, this._way);

  ScrollPosition? _position;
  double _window;
  double _holdAt;
  double _way;

  set window(double value) {
    if (value != _window) {
      _window = value;
      markNeedsLayout();
    }
  }

  set holdAt(double value) {
    if (value != _holdAt) {
      _holdAt = value;
      _onMove();
    }
  }

  set position(ScrollPosition? value) {
    if (value == _position) {
      return;
    }
    if (attached) {
      _position?.removeListener(_onMove);
      value?.addListener(_onMove);
    }
    _position = value;
    _onMove();
  }

  // It is painted again on every scroll. Without this the page around it would be, too.
  @override
  bool get isRepaintBoundary => true;

  /// The child has another place. A screen reader needs to know that, too.
  void _onMove() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  set way(double value) {
    if (value != _way) {
      _way = value;
      markNeedsLayout();
    }
  }

  /// How far the page scrolls while a child of that [height] is held.
  double _wayFor(double height) => height < _window - 1 ? 0 : _way;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position?.addListener(_onMove);
  }

  @override
  void detach() {
    _position?.removeListener(_onMove);
    super.detach();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final inner = child?.getDryLayout(constraints) ?? Size.zero;
    return constraints.constrain(
      Size(inner.width, inner.height + _wayFor(inner.height)),
    );
  }

  @override
  void performLayout() {
    child?.layout(constraints, parentUsesSize: true);
    final inner = child?.size ?? Size.zero;
    size = constraints.constrain(
      Size(inner.width, inner.height + _wayFor(inner.height)),
    );
  }

  /// Whether the child is held at all.
  bool get holds => _wayFor(child?.size.height ?? 0) > 0;

  /// Where the page has to be for the child to be held.
  double get heldFrom =>
      math.max(0, math.min((child?.size.height ?? 0) - _window, _holdAt));

  /// How far the child stands under its first place right now.
  double get shift {
    final position = _position;
    final inner = child;
    return position == null || inner == null || !position.hasPixels
        ? 0
        : (position.pixels - heldFrom)
              .clamp(0, _wayFor(inner.size.height))
              .toDouble();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child case final inner?) {
      context.paintChild(inner, offset + Offset(0, shift));
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(0, shift, 0, 1);

  /// A page tells a screen reader nothing about parts that are far off the window. The held child
  /// can be far off while this box still touches the window, and then a list in it would be left
  /// without its entries. So the child is told of as a whole, with its unseen parts as hidden.
  @override
  Rect describeSemanticsClip(RenderObject? child) => Offset.zero & size;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: Offset(0, shift),
        position: position,
        hitTest: (result, transformed) =>
            child?.hitTest(result, position: transformed) ?? false,
      );
}
