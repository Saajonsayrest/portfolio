import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../shell/page_scaffold.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/buttons.dart';
import '../../widgets/stretch_title.dart';

/// Shown for any path the router does not know. The words are in `NotFoundCopy`.
///
/// One block fills the window, and the number fills the block: as high as the window allows, with
/// letters as wide as they have to be. On a phone they stand tall and narrow, on a laptop wide.
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      children: <Widget>[
        XrayLabel(
          entry: Xray.notFound,
          corner: Alignment.bottomLeft,
          child: GroundBlock(
            color: context.colors.heroGround,
            child: Builder(builder: _content),
          ),
        ),
      ],
    );
  }

  Widget _content(BuildContext context) {
    final layout = context.layout;
    final type = context.type;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final inset = blockInset(layout);
    final side = layout.sidePadding;
    final compact = layout.isCompact;
    final safe = MediaQuery.viewPaddingOf(context).bottom;

    // What the block has to leave free at the bottom, for the bar with the pages.
    final under = layout.bottomBarHeight == 0 || layout.isShort
        ? inset
        : layout.bottomBarHeight + 4 + math.max(inset, safe - 12);
    final top = layout.topBarClearance - inset;
    final foot = layout.isShort ? 18.0 : (compact ? 28.0 : 40.0);
    final blockHeight = math.max(280.0, layout.height - inset - under);

    // The sentence and the buttons under the number, in one line where both fit.
    final line = layout.width - (inset + side) * 2;
    final stacked = line < 500;
    final gap = layout.isShort ? 8.0 : (stacked ? 24.0 : 32.0);
    final words = gap + (stacked ? 142.0 : (layout.isShort ? 58.0 : 76.0));

    // A digit this large has some air at its sides. The number gets that much more room, so its ink
    // ends on the same lines as the words.
    final large = scale > 1.3;
    final left = large ? 0.0 : line * 0.0085;
    final right = large ? 0.0 : line * 0.013;
    final room = line + left + right;
    final high = blockHeight - top - foot - words;
    final double size;
    if (large) {
      // `StretchTitle` is ordinary text then. This is the size at which "404" fills the line.
      size = math.min(high, room / 1.9 / 0.62 / scale);
    } else {
      // Digits have nothing under the line, so they may be larger than the room they get.
      final most = high / _digits;
      final fit = fitLine('404', room: room, size: most).size;
      // In a very flat window the widest digits do not reach the edge and `StretchTitle` lets them
      // grow. It starts smaller there, so they still end inside the block.
      size = fit > most ? most / kMostGrowth : fit;
    }

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: blockHeight),
      child: Padding(
        padding: EdgeInsets.only(top: top, bottom: foot),
        child: Column(
          // The number stands on the words. A high window leaves its free room above both.
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.only(left: side - left, right: side - right),
              child: StretchTitle(
                lines: const <String>['404'],
                size: size,
                lineHeight: _digits,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(side, gap, side, 0),
              child: Wrap(
                spacing: 32,
                runSpacing: 20,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    NotFoundCopy.line,
                    style: type.lede.copyWith(color: context.colors.text),
                  ),
                  const Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: <Widget>[
                      PrimaryButton(label: NotFoundCopy.home, href: '/'),
                      GhostButton(label: NotFoundCopy.work, href: '/work/'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Height of a line with digits only, as a share of the font size.
  static const double _digits = 0.8;
}
