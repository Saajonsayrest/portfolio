import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../design/motion.dart';
import '../platform/quiet_semantics.dart';
import '../widgets/reveal.dart';

/// True when nothing here may move: the visitor asked for less motion, or a test wants the finished
/// page at once.
bool holdStill(BuildContext context) =>
    Motion.reduced(context) || RevealScope.showAllOf(context);

/// Draws its child moved, turned or scaled.
///
/// The child is not built, laid out or painted again. It keeps its own layer, and only the transform
/// of that layer changes. That is the least work a movement can cost.
abstract class RenderMoved extends RenderProxyBox {
  /// Where the child is drawn right now, from its own top left corner.
  Matrix4 get transformNow;

  /// Asks for the next frame with a new [transformNow].
  void markMoved() {
    holdSemantics();
    markNeedsCompositedLayerUpdate();
    markNeedsSemanticsUpdate();
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  OffsetLayer updateCompositedLayer({
    required covariant OffsetLayer? oldLayer,
  }) =>
      (oldLayer as TransformLayer? ?? TransformLayer())
        ..transform = transformNow;

  // The child is hit where it is drawn, also outside the box it had at first.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      hitTestChildren(result, position: position);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: transformNow,
        position: position,
        hitTest: (result, position) =>
            super.hitTestChildren(result, position: position),
      );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(transformNow);
}

/// For a render object whose look depends on where it is in the window while the page scrolls.
///
/// The look is a number, [progressAt], worked out only from the place on the page and how far the
/// page is scrolled. So it is the same at the same place, on the way down and on the way up, and a
/// fast jump cannot skip anything. It is read while painting, when the page already stands at its new
/// place, so it is never a frame behind.
///
/// A scroll that would not change the number asks for nothing. That is so while the box is off
/// screen, and also while it stands there finished.
mixin FollowsScroll on RenderBox {
  ScrollableState? _scroll;
  ScrollPosition? _position;
  Size _window = Size.zero;

  /// The number at the last paint.
  double? _shown;

  /// Top of the box at the last layout, and how far the page was scrolled then.
  double _top = double.nan;
  double _from = 0;
  double _last = 0;

  /// The number for a box that starts [place] pixels down the page, when the page is scrolled to
  /// [pixels]. While the page scrolls one way it must only ever rise or only ever fall.
  double progressAt(double place, double pixels, ScrollPosition position);

  /// The number of the finished look: with reduced motion, and where nothing scrolls.
  double get finished;

  /// Ask for a new paint or a new transform.
  void markProgress();

  /// Listens to the page around it. [scroll] is null when there is none or when nothing may move.
  void follow(ScrollableState? scroll, Size window) {
    final position = scroll?.position;
    if (scroll == _scroll && position == _position && window == _window) {
      return;
    }
    if (attached) {
      _position?.removeListener(_scrolled);
      position?.addListener(_scrolled);
    }
    _scroll = scroll;
    _position = position;
    _window = window;
    _forget();
    markProgress();
  }

  void _forget() {
    _top = double.nan;
    final position = _position;
    _last = position != null && position.hasPixels ? position.pixels : 0;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position?.addListener(_scrolled);
    _forget();
  }

  @override
  void detach() {
    _position?.removeListener(_scrolled);
    super.detach();
  }

  /// Where the box is now, or null before the page has been laid out.
  double? _topNow(ScrollPosition position) {
    final frame = _scroll?.context.findRenderObject();
    if (frame is! RenderBox ||
        !attached ||
        !hasSize ||
        !position.hasContentDimensions) {
      return null;
    }
    return localToGlobal(Offset.zero, ancestor: frame).dy;
  }

  /// The number for this very frame. Call it while painting.
  double readProgress() => _shown = progressNow();

  /// The same without taking note of it, for hit tests and measuring.
  double progressNow() {
    final position = _position;
    final top = position == null ? null : _topNow(position);
    if (position == null || top == null) {
      return finished;
    }
    return progressAt(top + position.pixels, position.pixels, position);
  }

  /// Runs before the layout of the new frame, so the box still has its old place.
  void _scrolled() {
    final position = _position!;
    final top = _topNow(position);
    final shown = _shown;
    if (top == null || shown == null) {
      markProgress();
      return;
    }
    if (top != _top) {
      // A layout has happened since the last call.
      _top = top;
      _from = _last;
    }
    _last = position.pixels;
    final place = top + _from;
    // A lazy list may move its content by a few pixels while it lays out, so look a little to both
    // sides. The number only goes one way, so what is the same at both ends is the same between.
    if (progressAt(place, _last - _slack, position) == shown &&
        progressAt(place, _last + _slack, position) == shown) {
      return;
    }
    markProgress();
  }

  static const double _slack = 64;
}

/// The vertical page around [context], or null when nothing may move or nothing scrolls. The widget
/// is built again when the page gets another scroll position.
ScrollableState? pageAround(BuildContext context) => holdStill(context)
    ? null
    : Scrollable.maybeOf(context, axis: Axis.vertical);
