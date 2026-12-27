import 'package:flutter/widgets.dart';

/// Durations and curves from plan/02-design.md, Motion.
abstract final class Motion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration base = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 520);
  static const Duration hero = Duration(milliseconds: 900);
  static const Duration stagger = Duration(milliseconds: 60);

  static const Curve standard = Cubic(0.2, 0, 0, 1);
  static const Curve exit = Cubic(0.3, 0, 1, 1);

  /// True when the visitor asked for less motion. Flutter 3.47 web feeds this from the browser's
  /// `prefers-reduced-motion` setting.
  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);
}
