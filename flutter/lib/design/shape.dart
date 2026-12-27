import 'package:flutter/widgets.dart';

import 'breakpoints.dart';

/// Every corner on the site is round. The larger the thing, the rounder it is.
abstract final class Corners {
  /// Buttons, chips and the two bars: half of their own height.
  static const double full = 999;

  /// Fields, rows and small pictures.
  static const double small = 18;

  /// A tile or a card inside a block.
  static const double tile = 28;

  /// A full block of colour.
  static double block(SiteLayout layout) => switch (layout.size) {
    SiteSize.compact => 30,
    SiteSize.medium => 40,
    SiteSize.expanded || SiteSize.large => 48,
  };
}

/// The thin strip of paper around a block, so its round corners can be seen on every side.
double blockInset(SiteLayout layout) => switch (layout.size) {
  SiteSize.compact => 8,
  SiteSize.medium => 12,
  SiteSize.expanded || SiteSize.large => 16,
};

/// Soft shadows in two layers: a wide one for the height and a close one for the contact. They are
/// tinted with the colour they fall on, because a grey shadow looks dirty on a coloured ground.
abstract final class Shadows {
  static const Color _ink = Color(0xFF06182A);

  static Color _tint(Color? on) =>
      on == null ? _ink : Color.lerp(on, const Color(0xFF000000), 0.72)!;

  /// A tile, a card, a field that is being used.
  static List<BoxShadow> soft([Color? on]) => <BoxShadow>[
    BoxShadow(
      color: _tint(on).withValues(alpha: 0.10),
      blurRadius: 32,
      offset: const Offset(0, 14),
    ),
    BoxShadow(
      color: _tint(on).withValues(alpha: 0.07),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];

  /// A phone, or anything that is lifted by a hand or a pointer.
  static List<BoxShadow> lifted([Color? on]) => <BoxShadow>[
    BoxShadow(
      color: _tint(on).withValues(alpha: 0.26),
      blurRadius: 56,
      spreadRadius: -8,
      offset: const Offset(0, 30),
    ),
    BoxShadow(
      color: _tint(on).withValues(alpha: 0.14),
      blurRadius: 12,
      offset: const Offset(0, 5),
    ),
  ];
}
