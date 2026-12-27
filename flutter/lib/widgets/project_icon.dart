import 'package:flutter/material.dart';

import '../content/profile.dart';
import '../design/shape.dart';
import '../design/tokens.dart';
import '../design/typography.dart';

/// The real launcher icon of a project, rounded like a store icon. Falls back to the first letter.
class ProjectIcon extends StatelessWidget {
  const ProjectIcon({required this.project, this.size = 56, super.key});

  final Project project;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.24);
    final asset = project.icon;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: ClipRRect(
          borderRadius: radius,
          child: asset == null
              ? ColoredBox(
                  color: context.colors.surfaceHigh,
                  child: Center(
                    child: Text(
                      project.name.substring(0, 1),
                      style: context.type.h3,
                    ),
                  ),
                )
              : Image.asset(
                  asset,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                ),
        ),
      ),
    );
  }
}

/// A Play listing icon, same shape.
class ListingIcon extends StatelessWidget {
  const ListingIcon({
    required this.listing,
    this.size = 44,
    this.shadow = false,
    super.key,
  });

  final PlayListing listing;
  final double size;

  /// A soft shadow under a white base, so an icon that is white or partly clear keeps its shape
  /// on a white surface, the way a phone draws it.
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: shadow
            ? BoxDecoration(
                color: const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(size * 0.24),
                boxShadow: Shadows.soft(),
              )
            : null,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.24),
          child: Image.asset(
            listing.icon,
            width: size,
            height: size,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}
