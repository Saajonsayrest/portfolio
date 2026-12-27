import 'package:flutter/widgets.dart';

import '../design/motion.dart';

/// Follows the size of [child] without a jump, and changes at once with reduced motion.
///
/// It is an [AnimatedSize] that is left out when it may not move, because that widget throws when it
/// gets no duration.
class SmoothSize extends StatelessWidget {
  const SmoothSize({
    required this.child,
    this.duration = Motion.fast,
    this.alignment = Alignment.topLeft,
    super.key,
  });

  final Widget child;
  final Duration duration;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) {
      return child;
    }
    return AnimatedSize(
      duration: duration,
      curve: Motion.standard,
      alignment: alignment,
      // Shadows and focus rings reach over the edge.
      clipBehavior: Clip.none,
      child: child,
    );
  }
}
