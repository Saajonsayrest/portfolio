import 'package:flutter/material.dart';

import '../../design/motion.dart';
import '../../widgets/smooth_size.dart';

/// Changes from one step to the next: the old one leaves and the new one comes in from the side the
/// visitor is going to, and the height follows without a jump. With reduced motion it only fades.
class StepSlide extends StatelessWidget {
  const StepSlide({
    required this.step,
    required this.forward,
    required this.child,
    super.key,
  });

  /// Which step [child] belongs to. A new value starts the change.
  final int step;
  final bool forward;
  final Widget child;

  static const double _distance = 36;

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    final current = ValueKey<int>(step);
    final way = forward ? 1.0 : -1.0;
    return SmoothSize(
      duration: Motion.base,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: reduced ? Motion.fast : Motion.base,
        reverseDuration: Motion.fast,
        switchInCurve: Motion.standard,
        switchOutCurve: Motion.exit,
        transitionBuilder: (child, animation) {
          final side = child.key == current ? way : -way;
          return FadeTransition(
            opacity: animation,
            child: AnimatedBuilder(
              animation: animation,
              child: child,
              builder: (context, child) => Transform.translate(
                offset: Offset(
                  reduced ? 0 : side * _distance * (1 - animation.value),
                  0,
                ),
                child: child,
              ),
            ),
          );
        },
        // Only the new step counts for the height, and only it can be used. The old one fades out
        // on top of the same place.
        layoutBuilder: (entering, leaving) => Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            for (final old in leaving) _slot(old, leaving: true),
            if (entering != null) _slot(entering, leaving: false),
          ],
        ),
        child: SizedBox(key: current, width: double.infinity, child: child),
      ),
    );
  }

  /// The same widgets around a step while it is there and while it leaves, so it keeps its state.
  Widget _slot(Widget child, {required bool leaving}) {
    final edge = leaving ? 0.0 : null;
    return Positioned(
      key: child.key,
      left: edge,
      right: edge,
      top: edge,
      child: IgnorePointer(
        ignoring: leaving,
        child: ExcludeFocus(
          excluding: leaving,
          child: ExcludeSemantics(excluding: leaving, child: child),
        ),
      ),
    );
  }
}
