import 'package:flutter/material.dart';

import '../design/shape.dart';

/// A real app icon the way a phone shows it: round corners and a soft shadow under it.
///
/// The files are 192 pixels wide, so keep [size] at 96 or less and it stays sharp.
class AppIcon extends StatelessWidget {
  const AppIcon(this.asset, {this.size = 72, this.ground, super.key});

  /// Asset path of the launcher icon.
  final String asset;
  final double size;

  /// The colour it stands on, for the tint of the shadow. The page itself when null.
  final Color? ground;

  static BorderRadius cornersFor(double size) =>
      BorderRadius.circular(size * 0.23);

  @override
  Widget build(BuildContext context) {
    final corners = cornersFor(size);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: Shadows.soft(ground),
      ),
      child: ClipRRect(
        borderRadius: corners,
        // White under the picture, for the icons whose own background is clear.
        child: ColoredBox(
          color: Colors.white,
          child: Image.asset(
            asset,
            width: size,
            height: size,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}
