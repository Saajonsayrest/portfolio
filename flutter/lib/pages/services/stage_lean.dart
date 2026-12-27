import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../motion/moved.dart';
import '../../motion/springs.dart';

/// Leans the phone a little toward the mouse.
///
/// Not `Tilt`: that one also sinks with every press and lays a light over its child, and this phone
/// is full of controls that are pressed all the time. Taps are measured on the phone at rest, so
/// nothing slips away from under the mouse.
class StageLean extends StatefulWidget {
  const StageLean({required this.child, super.key});

  final Widget child;

  /// The most it leans, in degrees.
  static const double most = 3;

  @override
  State<StageLean> createState() => _StageLeanState();
}

class _StageLeanState extends State<StageLean> with TickerProviderStateMixin {
  /// Where the mouse is: -1 to 1 to each side.
  late final SpringPoint _look = SpringPoint(
    Offset.zero,
    vsync: this,
    spring: Springs.heavy,
    precision: 0.002,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (holdStill(context)) {
      _look.jump(Offset.zero);
    }
  }

  void _follow(PointerEvent event) {
    final box = context.findRenderObject();
    if (holdStill(context) || box is! RenderBox || box.size.isEmpty) {
      return;
    }
    final at = Offset(
      event.localPosition.dx / box.size.width * 2 - 1,
      event.localPosition.dy / box.size.height * 2 - 1,
    );
    _look.target = at.distance > 1 ? at / at.distance : at;
  }

  @override
  void dispose() {
    _look.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    opaque: false,
    hitTestBehavior: HitTestBehavior.deferToChild,
    onHover: _follow,
    onExit: (_) => _look.target = Offset.zero,
    child: AnimatedBuilder(
      animation: _look,
      // Its own layer, so leaning never paints it again.
      child: RepaintBoundary(child: widget.child),
      builder: (context, child) {
        const angle = StageLean.most * math.pi / 180;
        final look = _look.value;
        return Transform(
          alignment: Alignment.center,
          transformHitTests: false,
          transform: look == Offset.zero
              ? Matrix4.identity()
              : (Matrix4.identity()
                  ..setEntry(3, 2, 0.0006)
                  ..rotateX(look.dy * angle)
                  ..rotateY(-look.dx * angle)),
          child: child,
        );
      },
    ),
  );
}
