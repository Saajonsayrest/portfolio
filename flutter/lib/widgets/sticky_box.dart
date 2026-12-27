import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Keeps [child] on screen while the row that holds it scrolls past, like CSS `position: sticky`.
///
/// Put it in a cell that is as tall as its neighbour (a `Positioned` with `top: 0, bottom: 0`
/// in a `Stack`, say). The child sits at the top of the cell and slides down as the page
/// scrolls, so its top edge stays [top] pixels under the top of the window, and it stops at the
/// bottom of the cell.
///
/// The slide is worked out while painting, from where the cell really is in that frame, and a
/// scroll only asks for a repaint. So it is never one frame behind the page, which a listener
/// that sets state would be, and it changes nothing in the layout.
class StickyBox extends StatefulWidget {
  const StickyBox({required this.top, required this.child, super.key});

  /// Distance from the top of the window where the child stops.
  final double top;
  final Widget child;

  @override
  State<StickyBox> createState() => _StickyBoxState();
}

class _StickyBoxState extends State<StickyBox> {
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position = Scrollable.maybeOf(context)?.position;
  }

  @override
  Widget build(BuildContext context) {
    return _Sticky(top: widget.top, repaint: _position, child: widget.child);
  }
}

class _Sticky extends SingleChildRenderObjectWidget {
  const _Sticky({required this.top, required this.repaint, super.child});

  final double top;
  final Listenable? repaint;

  @override
  RenderStickyBox createRenderObject(BuildContext context) =>
      RenderStickyBox(top, repaint);

  @override
  void updateRenderObject(BuildContext context, RenderStickyBox renderObject) {
    renderObject
      ..top = top
      ..repaint = repaint;
  }
}

/// The render object of [StickyBox].
class RenderStickyBox extends RenderBox
    with RenderObjectWithChildMixin<RenderBox> {
  RenderStickyBox(this._top, this._repaint);

  double _top;
  Listenable? _repaint;

  /// How far down the child was painted the last time, from the top of the cell.
  @visibleForTesting
  double shift = 0;

  set top(double value) {
    if (value != _top) {
      _top = value;
      markNeedsPaint();
    }
  }

  set repaint(Listenable? value) {
    if (value == _repaint) {
      return;
    }
    if (attached) {
      _repaint?.removeListener(markNeedsPaint);
    }
    _repaint = value;
    if (attached) {
      _repaint?.addListener(markNeedsPaint);
    }
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _repaint?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _repaint?.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final c = child;
    final loose = BoxConstraints(maxWidth: constraints.maxWidth);
    final childSize = c?.getDryLayout(loose) ?? Size.zero;
    return Size(
      constraints.maxWidth,
      constraints.hasBoundedHeight ? constraints.maxHeight : childSize.height,
    );
  }

  @override
  void performLayout() {
    final c = child;
    // The child takes its own height. The cell takes the height it is given.
    c?.layout(
      BoxConstraints(maxWidth: constraints.maxWidth),
      parentUsesSize: true,
    );
    size = Size(
      constraints.maxWidth,
      constraints.hasBoundedHeight
          ? constraints.maxHeight
          : (c?.size.height ?? 0),
    );
  }

  /// Where the child sits inside the cell right now.
  Offset _childOffset() {
    final c = child!;
    final dx = (size.width - c.size.width) / 2;
    final room = size.height - c.size.height;
    if (room <= 0) {
      return Offset(dx, 0);
    }
    final cellTop = localToGlobal(Offset.zero).dy;
    return Offset(dx, (_top - cellTop).clamp(0.0, room).toDouble());
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) {
      return;
    }
    final at = _childOffset();
    shift = at.dy;
    context.paintChild(c, offset + at);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final at = _childOffset();
    transform.translateByDouble(at.dx, at.dy, 0, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final c = child;
    if (c == null) {
      return false;
    }
    return result.addWithPaintOffset(
      offset: _childOffset(),
      position: position,
      hitTest: (result, transformed) =>
          c.hitTest(result, position: transformed),
    );
  }
}
