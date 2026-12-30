import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../motion/moved.dart';

/// Where a phone of [size] is drawn, from its own place: the one movement of every project
/// (Sajon, 2026-12-30). [away] is 0 in the middle of the window, 1 when it just comes in at the
/// bottom and -1 when it leaves at the top. [fromFront] is 0 for the first phone.
///
/// Coming in, a phone rises from below and stands up from a lean, like a card being set upright.
/// Leaving, it leans the other way and goes on upward. Each one follows the one before it, so a
/// group moves like a wave. In the middle it stands flat and still.
Matrix4 phonePlace(double away, int fromFront, Size size) {
  if (away == 0) {
    return Matrix4.identity();
  }
  final far = math.min(1.0, away.abs() * (1 + 0.3 * fromFront));
  final lean = away.sign * far;
  final scale = 1 - 0.1 * far;
  // It turns around the edge it comes in or leaves by.
  final hinge = Offset(size.width / 2, away > 0 ? size.height : 0);
  return Matrix4.identity()
    ..translateByDouble(hinge.dx, hinge.dy + lean * size.height * 0.09, 0, 1)
    ..multiply(
      Matrix4.identity()
        ..setEntry(3, 2, 0.45 / size.height)
        ..rotateX(-lean * 0.55),
    )
    ..scaleByDouble(scale, scale, 1, 1)
    ..translateByDouble(-hinge.dx, -hinge.dy, 0, 1);
}

/// One phone of a group. It is drawn once and then only moved, by the scroll and by nothing else.
///
/// All phones of a group look at the same place, the middle of the group, so they stand straight
/// together. The group is [room] high and this phone stands [top] under its upper edge.
class MovingPhone extends SingleChildRenderObjectWidget {
  const MovingPhone({
    required this.fromFront,
    required this.top,
    required this.room,
    required super.child,
    super.key,
  });

  final int fromFront;
  final double top;
  final double room;

  @override
  RenderMovingPhone createRenderObject(BuildContext context) =>
      RenderMovingPhone(fromFront, top, room)
        ..follow(pageAround(context), MediaQuery.sizeOf(context));

  @override
  void updateRenderObject(
    BuildContext context,
    RenderMovingPhone renderObject,
  ) {
    renderObject
      ..setPlace(fromFront, top, room)
      ..follow(pageAround(context), MediaQuery.sizeOf(context));
  }
}

class RenderMovingPhone extends RenderMoved with FollowsScroll {
  RenderMovingPhone(this._fromFront, this._above, this._room);

  int _fromFront;
  double _above;
  double _room;

  /// Around the middle of the window nothing moves, this share of the way to each side.
  static const double _calm = 0.25;

  void setPlace(int fromFront, double top, double room) {
    if (fromFront != _fromFront || top != _above || room != _room) {
      _fromFront = fromFront;
      _above = top;
      _room = room;
      markMoved();
    }
  }

  /// How far the group is from the middle of the window.
  @override
  double progressAt(double place, double pixels, ScrollPosition position) {
    final window = position.viewportDimension;
    final middle = place - pixels - _above + _room / 2;
    final reach = (window + _room) / 2;
    final share = ((middle - window / 2) / reach).clamp(-1.0, 1.0);
    final outside = math.max(0, (share.abs() - _calm) / (1 - _calm));
    // Softly out of the calm middle, so nothing starts with a jerk.
    return share.sign * outside * outside * (3 - 2 * outside);
  }

  @override
  double get finished => 0;

  @override
  void markProgress() => markMoved();

  @override
  OffsetLayer updateCompositedLayer({required OffsetLayer? oldLayer}) {
    readProgress();
    return super.updateCompositedLayer(oldLayer: oldLayer);
  }

  @override
  Matrix4 get transformNow => phonePlace(progressNow(), _fromFront, size);
}
