import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../design/breakpoints.dart';
import '../../design/shape.dart';

/// Where everything of the brief stands in this window, worked out once per build.
///
/// The page is planned like a screen of an app: the question at the top, Back and Next at the
/// bottom, and the answers take the height that is left. So the first question and all its answers
/// are on the first screen of a phone, whatever its height, and nothing moves from step to step.
@immutable
class BriefPlan {
  const BriefPlan._({
    required this.layout,
    required this.largeText,
    required this.tight,
    required this.pinned,
    required this.footGap,
    required this.gap,
    required this.resting,
    required this.twoLines,
    required this.titleSize,
    required this.gridHeight,
    required this.paperTop,
    required this.note,
  });

  factory BriefPlan.of(BuildContext context) {
    final layout = context.layout;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final safe = MediaQuery.viewPaddingOf(context).bottom;
    final height = layout.height;
    final wide = layout.isWide;
    // On a very small phone the bar with Back and Next is full earlier.
    final largeText = scale > 1.3 || (scale > 1 && layout.width / scale < 300);
    final tight = layout.isShort || (layout.isCompact && height < 620);

    // The bar with the pages stands a little higher on a phone with a safe area.
    final double under = layout.bottomBarHeight == 0
        ? math.max(safe, wide ? 12.0 : 8.0)
        : layout.bottomBarHeight + math.max(4.0, safe - 12);
    final footGap = math.max(under, keyboard) + 8;
    final gap = tight ? 8.0 : 10.0;
    final overFoot = tight ? 4.0 : 14.0;
    // A tablet held upright is filled to its end too, so there the tiles may get high.
    final highest = wide
        ? 2 * 138 + gap
        : 4 * (layout.isCompact ? 118 : 150) + 3 * gap;

    // Room of one line of the title.
    final room = titleRoom(layout);
    double titleSize(bool twoLines) {
      if (layout.isShort) {
        return math.min(52, room * 0.09);
      }
      if (wide) {
        return math.min(height * 0.165, room * 0.13);
      }
      return twoLines ? math.min(room * 0.19, 132) : math.max(34, room * 0.125);
    }

    double top(bool twoLines) =>
        layout.topBarClearance +
        rowHeight(layout) +
        gapOf(tight) +
        titleSize(twoLines) * titleLine * (twoLines ? 2 : 1) +
        (layout.isShort ? 0 : gapOf(tight) + helpHeight) +
        headFoot(layout, tight: tight) +
        paperGap(layout, tight: tight);

    // A window that is much higher than the question needs does not get a hole in the middle. The
    // next section comes into view instead. A wide window keeps room for the words under the
    // answers and for the fields of the last step.
    double resting(bool twoLines) => math.min(
      height - under - 8,
      top(twoLines) + highest + overFoot + footHeight + (wide ? 148 : 8),
    );

    double free(bool twoLines) =>
        resting(twoLines) - footHeight - overFoot - top(twoLines);

    // Two lines of title when four rows of answers still get a good height.
    final twoLines = !wide && !tight && free(true) >= 4 * 57 + 3 * gap;
    final left = free(twoLines);
    final plain = layout.isShort || largeText;
    final gridHeight = plain ? 0.0 : left.clamp(0.0, highest).toDouble();

    return BriefPlan._(
      layout: layout,
      largeText: largeText,
      tight: tight,
      pinned: !layout.isShort && !largeText && height - keyboard >= 440,
      footGap: footGap,
      gap: gap,
      resting: plain ? 0 : resting(twoLines),
      twoLines: twoLines,
      titleSize: titleSize(twoLines),
      gridHeight: gridHeight,
      paperTop: top(twoLines),
      note: !plain && left - gridHeight > 84,
    );
  }

  /// Back and Next with the glass around them.
  static const double footHeight = 68;
  static const double titleLine = 0.98;

  /// One line of help under the title.
  static const double helpHeight = 24;

  /// Between two lines of the block with the question.
  static double gapOf(bool tight) => tight ? 6 : 12;

  /// The line with the page title, and with the email where there is room for it.
  static double rowHeight(SiteLayout layout) => layout.isCompact ? 28 : 48;

  /// Under the words of the block with the question.
  static double headFoot(SiteLayout layout, {required bool tight}) =>
      tight ? 12 : (layout.isWide ? 32 : 22);

  /// Between that block and what stands on the paper.
  static double paperGap(SiteLayout layout, {required bool tight}) =>
      layout.isWide ? 28 : blockInset(layout) + (tight ? 2 : 6);

  /// From the window's edge to the words in the block.
  static double headSide(SiteLayout layout) => layout.isWide
      ? layout.sidePadding
      : blockInset(layout) + (layout.isCompact ? 20 : 30);

  /// From the window's edge to the answers.
  static double paperSide(SiteLayout layout) =>
      layout.isWide ? layout.sidePadding : blockInset(layout) * 2;

  static double titleRoom(SiteLayout layout) =>
      math.min(layout.width - headSide(layout) * 2, SiteLayout.contentMaxWidth);

  final SiteLayout layout;

  /// The visitor's text setting is over 130 per cent, or too large for this window. The page is then
  /// one plain column, and everything takes the height it needs.
  final bool largeText;
  final bool tight;

  /// Back and Next stay at the bottom of the window while the step scrolls behind them.
  final bool pinned;

  /// From the bottom of the window to the bar with Back and Next: over the bar with the pages, and
  /// over the on-screen keyboard while it is open.
  final double footGap;

  /// Between two answers.
  final double gap;

  /// The least height of the form. Back and Next stand at the end of it.
  final double resting;
  final bool twoLines;
  final double titleSize;

  /// What the answers of a question may fill.
  final double gridHeight;

  /// Where the paper under the question begins, from the top of the page.
  final double paperTop;

  /// There is room for the words about how this works.
  final bool note;

  double? get titleHeight =>
      largeText ? null : titleSize * titleLine * (twoLines ? 2 : 1);

  double get sideWidth => layout.size == SiteSize.large ? 384 : 336;
  double get sideGap => layout.size == SiteSize.large ? 40 : 28;

  /// The block beside the form ends where the bar with Back and Next ends. On a very high window
  /// that would only make it empty, so there it takes its own height.
  double get sideHeight {
    final height = resting - paperTop;
    return height > 0 && height < 560 ? height : 0;
  }

  /// How many answers stand beside each other. [room] is the width of the whole grid.
  int columnsFor(int answers, double room, double textScale) {
    final int wanted;
    if (layout.isWide || (layout.isShort && room >= 700)) {
      // Always two rows, so every step has the same height.
      wanted = answers > 6 ? 4 : (answers > 4 ? 3 : 2);
    } else if (layout.isShort) {
      wanted = answers > 4 ? 3 : 2;
    } else {
      wanted = 2;
    }
    final least = 134 * math.max(1.0, textScale);
    final most = ((room + gap) / (least + gap)).floor();
    return wanted.clamp(1, math.max(1, most));
  }
}
