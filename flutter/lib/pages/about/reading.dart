import 'package:flutter/material.dart';

import '../../design/breakpoints.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/responsive.dart';
import '../../widgets/reveal.dart';
import '../../widgets/stretch_title.dart';

/// [text] with its last two words held together by a no-break space, so a paragraph never ends with
/// one lonely word on a line. Two long words stay apart: together they would leave a hole in the line
/// before, and a long word on its own does not look lost.
String heldTogether(String text) {
  final last = text.lastIndexOf(' ');
  if (last < 1 || text.length - text.lastIndexOf(' ', last - 1) > 20) {
    return text;
  }
  return text.replaceRange(last, last + 1, '\u00A0');
}

/// One part of a long page to read: the space above it, its x-ray label and the page's margins.
class ReadingPart extends StatelessWidget {
  const ReadingPart({required this.xray, required this.child, super.key});

  final XrayEntry xray;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final top = switch (context.layout.size) {
      SiteSize.compact => 56.0,
      SiteSize.medium => 72.0,
      SiteSize.expanded => 88.0,
      SiteSize.large => 104.0,
    };
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: XrayLabel(
        entry: xray,
        child: SiteContainer(child: child),
      ),
    );
  }
}

/// The title of a part, level 2. Letters as wide as every other section title, or a little
/// narrower when the line would not fit.
class PartTitle extends StatelessWidget {
  const PartTitle(this.title, {this.lines, this.size, super.key});

  final String title;

  /// The same words split over more lines.
  final List<String>? lines;

  /// Font size, the section title size when null.
  final double? size;

  @override
  Widget build(BuildContext context) {
    return StretchTitle(
      lines: lines ?? <String>[title],
      size: size ?? context.type.h2.fontSize!,
      level: 2,
      lineHeight: 1.02,
      widest: fluid(context.layout.width, 84, 118),
    );
  }
}

/// The two columns of a wide page: what it is about on the left (a period, an area), the text on
/// the right. Every row of a page uses the same two, so the eye can run down either of them.
abstract final class ReadingColumns {
  static const double gap = 32;

  /// Width of the left column.
  static double leadOf(SiteLayout layout) => layout.isWide
      ? (layout.contentWidth - gap) * 5 / 12
      : (layout.contentWidth - gap) * 0.34;
}

/// [lead] on the left and [child] on the right, under a thin line. On a phone one under the other.
class ReadingRow extends StatelessWidget {
  const ReadingRow({
    required this.child,
    this.lead,
    this.line = true,
    this.space = 32,
    this.stackedGap = 8,
    this.onOneLine = false,
    super.key,
  });

  final Widget? lead;
  final Widget child;

  /// The thin line above.
  final bool line;

  /// Space above and below.
  final double space;

  /// Space between the two on a phone.
  final double stackedGap;

  /// Sets the first line of both columns on the same line of writing, for two sizes of text.
  final bool onOneLine;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final lead = this.lead;
    final Widget body;
    if (layout.isCompact) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (lead != null) ...<Widget>[lead, SizedBox(height: stackedGap)],
          child,
        ],
      );
    } else {
      body = Row(
        crossAxisAlignment: onOneLine
            ? CrossAxisAlignment.baseline
            : CrossAxisAlignment.start,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          SizedBox(width: ReadingColumns.leadOf(layout), child: lead),
          const SizedBox(width: ReadingColumns.gap),
          Expanded(
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: kMeasure),
                child: child,
              ),
            ),
          ),
        ],
      );
    }
    return Reveal(
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: line
              ? Border(top: BorderSide(color: context.colors.line))
              : null,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: space),
          child: body,
        ),
      ),
    );
  }
}

/// Points of a list. On wide windows the dots hang in the free space, so the text keeps the line of
/// the title above it.
class Points extends StatelessWidget {
  const Points(this.points, {super.key});

  final List<String> points;

  @override
  Widget build(BuildContext context) {
    final style = context.type.body.copyWith(color: context.colors.textMuted);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final dot = 18 * scale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final (i, point) in points.indexed)
          Padding(
            padding: EdgeInsets.only(
              top: i == 0 ? 0 : 12,
              left: context.layout.isCompact ? dot : 0,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Positioned(
                  left: -dot,
                  child: ExcludeSemantics(child: Text('•', style: style)),
                ),
                Text(heldTogether(point), style: style),
              ],
            ),
          ),
      ],
    );
  }
}
