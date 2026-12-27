import 'package:flutter/material.dart';

import '../design/tokens.dart';

/// The Flutter logo, whole and untouched, on a small white rounded tile like an app icon, beside
/// "Made with love and Flutter" in the footer. Decoration only, so screen readers skip it.
///
/// Flutter's brand rules ask for the logo to stay whole and clear, so nothing covers it and the
/// tile gives it a plain white ground.
class FlutterTile extends StatelessWidget {
  const FlutterTile({required this.size, this.shadow = false, super.key});

  final double size;

  /// A soft shadow under the tile, for a tile that sits on a picture.
  final bool shadow;

  /// The logo as a share of the tile.
  static const double logo = 0.58;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.26),
          boxShadow: shadow
              ? <BoxShadow>[
                  BoxShadow(
                    color: SiteColors.ink.withValues(alpha: 0.2),
                    blurRadius: size * 0.2,
                    offset: Offset(0, size * 0.06),
                  ),
                ]
              : null,
        ),
        child: FlutterLogo(size: size * logo),
      ),
    );
  }
}
