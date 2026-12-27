import 'dart:math' as math;

import 'package:flutter/widgets.dart';

enum SiteSize { compact, medium, expanded, large }

/// Layout facts for one viewport width. Values come from plan/02-design.md, Layout.
@immutable
class SiteLayout {
  const SiteLayout._(this.size, this.width, this.height, this._room);

  /// [textScale] is the visitor's text size setting (1 is normal). Larger text leaves less room
  /// in a line, so the size class comes from the width divided by it, the same as a browser
  /// does for breakpoints in `rem`. At 200 per cent a 1280px window gets the medium layout:
  /// the pages in the bottom bar (the links would not fit on top) and one column pages.
  factory SiteLayout.fromWidth(
    double width, {
    double textScale = 1,
    double height = 900,
  }) {
    final room = width / math.max(1, textScale);
    final size = room < 600
        ? SiteSize.compact
        : room < 1024
        ? SiteSize.medium
        : room < 1440
        ? SiteSize.expanded
        : SiteSize.large;
    return SiteLayout._(size, width, height, room);
  }

  final SiteSize size;
  final double width;

  /// Height of the window. Only [isShort] is decided by it.
  final double height;
  final double _room;

  /// The widest the content ever gets. Applied to expanded too, so nothing jumps at 1440.
  /// Coloured grounds always run from edge to edge.
  static const double contentMaxWidth = 1320;

  /// A phone on its side, or a very flat window. Nothing may be pinned here, and a phone picture
  /// is sized by the height.
  bool get isShort => height < 520;

  /// The pages stand in the top bar. Narrower than this they move to a bar at the bottom, where a
  /// thumb reaches them. A tablet held upright (744 and up) still gets the top bar.
  bool get pagesOnTop => _room >= 720;

  bool get isCompact => size == SiteSize.compact;
  bool get isMedium => size == SiteSize.medium;

  /// Expanded and large: the links in the top bar, the two column layouts.
  bool get isWide => size == SiteSize.expanded || size == SiteSize.large;

  int get columns => switch (size) {
    SiteSize.compact => 4,
    SiteSize.medium => 8,
    SiteSize.expanded || SiteSize.large => 12,
  };

  double get sidePadding => switch (size) {
    SiteSize.compact => 20,
    SiteSize.medium => 32,
    SiteSize.expanded || SiteSize.large => 48,
  };

  double get gutter => switch (size) {
    SiteSize.compact => 16,
    SiteSize.medium || SiteSize.expanded => 24,
    SiteSize.large => 32,
  };

  /// The space between two sections. `Section` pads half of it on each side.
  double get sectionPadding => switch (size) {
    SiteSize.compact => 64,
    SiteSize.medium => 96,
    SiteSize.expanded => 128,
    SiteSize.large => 160,
  };

  /// Width the page content may use.
  double get contentWidth => math.min(width - sidePadding * 2, contentMaxWidth);

  /// Height of the top bar. The first ground of a page runs behind it, up to the window's edge.
  double get topBarHeight => isShort ? 56 : (isWide ? 76 : 64);

  /// Space the first section of a page leaves at its top, so its words start below the top bar.
  double get topBarClearance => topBarHeight + (isShort ? 8 : 16);

  /// Height of the bar with the pages at the bottom, without the phone's own safe area.
  double get bottomBarHeight => pagesOnTop ? 0 : 68;

  @override
  bool operator ==(Object other) =>
      other is SiteLayout &&
      other.size == size &&
      other.width == width &&
      other.height == height &&
      other._room == _room;

  @override
  int get hashCode => Object.hash(size, width, height, _room);
}

extension SiteLayoutContext on BuildContext {
  /// The layout for the current window width and text size. Rebuilds when either changes.
  SiteLayout get layout => SiteLayout.fromWidth(
    MediaQuery.sizeOf(this).width,
    height: MediaQuery.sizeOf(this).height,
    textScale: MediaQuery.textScalerOf(this).scale(16) / 16,
  );
}
