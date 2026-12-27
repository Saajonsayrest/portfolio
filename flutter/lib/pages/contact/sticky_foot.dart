import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Keeps [child] at the bottom of the window while the form behind it is longer than the window,
/// like CSS `position: sticky` with a `bottom`.
///
/// Put it in a cell that is as tall as the form (`Positioned.fill` in a `Stack`). The child belongs
/// at the end of the cell. While that place is under the window's edge it is lifted, so it stands
/// [gap] pixels over the edge. It never leaves the cell, so it scrolls away with the form.
///
/// The place is worked out while painting, the same as in `StickyBox`: a scroll asks for a repaint
/// and never for a new layout.
class StickyFoot extends StatefulWidget {
  const StickyFoot({
    required this.gap,
    required this.pinned,
    required this.child,
    super.key,
  });

  /// From the bottom of the window to the child.
  final double gap;

  /// False leaves the child at the end of the cell.
  final bool pinned;
  final Widget child;

  @override
  State<StickyFoot> createState() => _StickyFootState();
}

class _StickyFootState extends State<StickyFoot> {
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position = Scrollable.maybeOf(context)?.position;
  }

  @override
  Widget build(BuildContext context) {
    return _Foot(
      edge: widget.pinned
          ? MediaQuery.sizeOf(context).height - widget.gap
          : null,
      moves: _position,
      // Its own layer, so a scroll moves it and paints nothing of it again.
      child: RepaintBoundary(child: widget.child),
    );
  }
}

class _Foot extends SingleChildRenderObjectWidget {
  const _Foot({required this.edge, required this.moves, super.child});

  final double? edge;
  final Listenable? moves;

  @override
  RenderStickyFoot createRenderObject(BuildContext context) =>
      RenderStickyFoot(edge, moves);

  @override
  void updateRenderObject(BuildContext context, RenderStickyFoot renderObject) {
    renderObject
      ..edge = edge
      ..moves = moves;
  }
}

/// The render object of [StickyFoot].
class RenderStickyFoot extends RenderBox
    with RenderObjectWithChildMixin<RenderBox> {
  RenderStickyFoot(this._edge, this._moves);

  /// The line in the window the child may not go under. Null means it is never lifted.
  double? _edge;
  Listenable? _moves;

  set edge(double? value) {
    if (value != _edge) {
      _edge = value;
      _moved();
    }
  }

  set moves(Listenable? value) {
    if (value == _moves) {
      return;
    }
    if (attached) {
      _moves?.removeListener(_moved);
      value?.addListener(_moved);
    }
    _moves = value;
    _moved();
  }

  // It is painted again on every scroll. Without this the whole form would be, too.
  @override
  bool get isRepaintBoundary => true;

  void _moved() {
    markNeedsPaint();
    // A screen reader taps where it is told the button is, so it has to follow too.
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _moves?.addListener(_moved);
  }

  @override
  void detach() {
    _moves?.removeListener(_moved);
    super.detach();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    size = constraints.biggest;
    child?.layout(
      BoxConstraints(maxWidth: size.width, maxHeight: size.height),
      parentUsesSize: true,
    );
  }

  Offset _childOffset() {
    final box = child!.size;
    final dx = (size.width - box.width) / 2;
    final end = size.height - box.height;
    final edge = _edge;
    if (edge == null || end <= 0) {
      return Offset(dx, end);
    }
    final top = localToGlobal(Offset.zero).dy;
    return Offset(dx, (edge - box.height - top).clamp(0.0, end).toDouble());
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final box = child;
    if (box != null) {
      context.paintChild(box, offset + _childOffset());
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final at = _childOffset();
    transform.translateByDouble(at.dx, at.dy, 0, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final box = child;
    if (box == null) {
      return false;
    }
    return result.addWithPaintOffset(
      offset: _childOffset(),
      position: position,
      hitTest: (result, transformed) =>
          box.hitTest(result, position: transformed),
    );
  }
}
