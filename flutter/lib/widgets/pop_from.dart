import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// The shape something new grows out of: the button that was pressed.
///
/// It gets larger by the same amount on every side, so it is the button itself that opens, and it
/// stays round. [PopShadow] draws the soft shadow of the same shape.
class PopFrom extends CustomClipper<RRect> {
  const PopFrom(this.grow, {required this.origin}) : super(reclip: grow);

  /// From 0, the size of the button, to 1, everything is covered.
  final Animation<double> grow;

  /// Where it starts, in the place of the clipped box. Null is a point in its middle.
  final RRect? origin;

  /// It starts and slows down softly. It does not come to a full stop at the end: the edge is
  /// outside the window by then, and nobody should wait for it.
  static const Curve curve = Cubic(0.44, 0, 0.56, 0.94);

  @override
  RRect getClip(Size size) {
    final from =
        origin ??
        RRect.fromRectAndRadius(
          size.center(Offset.zero) & Size.zero,
          Radius.zero,
        );
    return from.inflate(reachOf(from, size) * curve.transform(grow.value));
  }

  /// How much [from] has to grow until all of [size] is inside it.
  static double reachOf(RRect from, Size size) {
    final radius = from.tlRadiusX;
    // The corners of the shape are round, so what counts is the way from the middle of its corners.
    final core = from.outerRect.deflate(radius);
    var furthest = 0.0;
    for (final corner in <Offset>[
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ]) {
      final x = math.max(
        0.0,
        math.max(core.left - corner.dx, corner.dx - core.right),
      );
      final y = math.max(
        0.0,
        math.max(core.top - corner.dy, corner.dy - core.bottom),
      );
      furthest = math.max(furthest, Offset(x, y).distance);
    }
    return furthest - radius + 2;
  }

  @override
  bool shouldReclip(PopFrom oldClipper) =>
      oldClipper.grow != grow || oldClipper.origin != origin;
}

/// The soft shadow under the growing shape of a [PopFrom], so it lies over the old page like a sheet.
/// It is what shows the edge when both pages have the same colour.
///
/// The shape is new on every frame, and a real blur of something as large as the window is worked
/// out anew each time. That took longer than a frame has. So the shadow is made of thin rings around
/// the shape, each a little fainter than the one before it. Under the shape nobody sees it anyway.
class PopShadow extends CustomPainter {
  PopShadow(this.shape, {required this.color}) : super(repaint: shape.grow);

  final PopFrom shape;
  final Color color;

  /// How far it reaches, in pixels, and the width of one ring.
  static const double _reach = 48;
  static const double _ring = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final edge = shape.getClip(size);
    final paint = Paint();
    // One pixel under the shape, so no line of the old page shows at its soft edge.
    var inner = edge.deflate(1);
    for (var far = _ring; far <= _reach; far += _ring) {
      final outer = edge.inflate(far);
      // Half as strong as [color] at the edge and nothing at the end, the way a blur falls off.
      final left = 1 - (far - _ring / 2) / _reach;
      paint.color = color.withValues(alpha: color.a * 0.5 * left * left);
      canvas.drawDRRect(outer, inner, paint);
      inner = outer;
    }
  }

  @override
  bool shouldRepaint(PopShadow oldDelegate) =>
      oldDelegate.color != color || shape.shouldReclip(oldDelegate.shape);
}

/// Remembers which button was pressed last, so what it opens can grow out of it.
///
/// `Pressable` tells it, with a click, a tap, a key or a screen reader. So a new page comes out of
/// its button every time and never out of the middle of nowhere.
abstract final class LastPressed {
  static RRect? _shape;
  static Offset? _point;

  // Not the time of the last frame: a page that stands still draws none, and a press on it would
  // look old.
  static final Stopwatch _since = Stopwatch();
  static bool _following = false;

  /// Larger things, such as the phones of a project, open from the spot that was touched.
  static const double _largest = 380;

  /// Follows where the visitor touches the page. Asked for once, by the router.
  static void followTouches() {
    if (_following) {
      return;
    }
    _following = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute((event) {
      if (event is PointerDownEvent) {
        _note(null, event.position);
      }
    });
  }

  /// [context] was pressed just now. [radius] is how round its corners are.
  static void note(BuildContext context, double radius) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) {
      return;
    }
    final rect = MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
    if (rect.longestSide > _largest) {
      // A key or a screen reader has no spot, so take the middle.
      _note(null, _fresh ? (_point ?? rect.center) : rect.center);
      return;
    }
    _note(
      RRect.fromRectAndRadius(
        rect,
        Radius.circular(math.min(radius, rect.shortestSide / 2)),
      ),
      rect.center,
    );
  }

  static void _note(RRect? shape, Offset point) {
    _shape = shape;
    _point = point;
    _since
      ..reset()
      ..start();
  }

  static bool get _fresh =>
      _since.isRunning && _since.elapsedMilliseconds < 1500;

  /// The button pressed just now, in the window, or null when there was none, for example after the
  /// browser's own Back button. It is given out once.
  static RRect? take() {
    final shape = _shape;
    final point = _point;
    final fresh = _fresh;
    _shape = null;
    _point = null;
    if (!fresh || point == null) {
      return null;
    }
    return shape ??
        RRect.fromRectAndRadius(
          Rect.fromCircle(center: point, radius: 6),
          const Radius.circular(6),
        );
  }
}
