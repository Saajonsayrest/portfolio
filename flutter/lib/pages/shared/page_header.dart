import 'package:flutter/material.dart';

import '../../design/breakpoints.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/fitted_title.dart';
import '../../widgets/reveal.dart';
import '../../widgets/section.dart';

/// The top of every page except Home and the case studies: the page title in the large type of
/// the hero, a lede, and then [below], the first block of the page, in the same section.
///
/// On a wide window the title takes the left half and the words stand beside it. Narrower, the
/// title gets the whole line and the words stand under it. The section starts at the top edge of
/// the window and leaves room for the top bar itself.
class PageHeader extends StatelessWidget {
  const PageHeader({
    required this.title,
    this.eyebrow,
    this.lede,
    this.ledeWidget,
    this.below,
    this.gap = 48,
    this.xray,
    super.key,
  });

  final String title;

  /// One quiet line under the title, for example a place.
  final String? eyebrow;
  final String? lede;

  /// Used instead of [lede] when the intro is more than one plain paragraph.
  final Widget? ledeWidget;
  final Widget? below;

  /// Space between the header and [below].
  final double gap;

  /// The x-ray mode label for the whole block.
  final XrayEntry? xray;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final type = context.type;
    // A phone on its side has the width for two columns and no height to waste.
    final beside = layout.isWide || (layout.isShort && !layout.isCompact);
    final air = layout.isShort || layout.isCompact
        ? 24.0
        : (layout.isMedium ? 40.0 : 56.0);

    final head = FittedTitle(title, size: _titleSize(layout));
    final line = eyebrow == null
        ? null
        : Text(
            eyebrow!,
            style: type.lede.copyWith(color: context.colors.textFaint),
          );
    final words =
        ledeWidget ??
        (lede == null ? null : BalancedText(lede!, style: type.lede));

    return Section(
      padTop: false,
      xray: xray,
      child: Padding(
        padding: EdgeInsets.only(top: layout.topBarClearance + air),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Reveal(
              child: beside
                  ? _Beside(title: head, line: line, words: words)
                  : _Stacked(title: head, line: line, words: words),
            ),
            if (below != null) ...<Widget>[SizedBox(height: gap), below!],
          ],
        ),
      ),
    );
  }

  static double _titleSize(SiteLayout layout) {
    if (layout.isShort) {
      return layout.isCompact ? 56 : 80;
    }
    return switch (layout.size) {
      SiteSize.compact => (layout.width * 0.235).clamp(74, 116).toDouble(),
      SiteSize.medium => 132,
      SiteSize.expanded ||
      SiteSize.large => (layout.width * 0.103).clamp(104, 148).toDouble(),
    };
  }
}

class _Beside extends StatelessWidget {
  const _Beside({required this.title, this.line, this.words});

  final Widget title;
  final Widget? line;
  final Widget? words;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              title,
              if (line != null) ...<Widget>[const SizedBox(height: 16), line!],
            ],
          ),
        ),
        SizedBox(width: context.layout.isShort ? 32 : 72),
        Expanded(
          child: Align(
            alignment: Alignment.topLeft,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: words ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}

class _Stacked extends StatelessWidget {
  const _Stacked({required this.title, this.line, this.words});

  final Widget title;
  final Widget? line;
  final Widget? words;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        title,
        if (line != null) ...<Widget>[const SizedBox(height: 10), line!],
        if (words != null) ...<Widget>[
          const SizedBox(height: 20),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMeasure),
            child: words,
          ),
        ],
      ],
    );
  }
}
