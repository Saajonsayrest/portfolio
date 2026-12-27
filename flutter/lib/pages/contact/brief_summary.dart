import 'package:flutter/material.dart';

import '../../content/brief.dart';
import '../../content/copy.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/motion.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/glass.dart';
import '../../widgets/heading.dart';
import '../../widgets/pressable.dart';
import '../../widgets/smooth_size.dart';

/// One line of the brief: its name, the answer or null, and the step that asks for it.
typedef BriefRow = ({String label, String? value, int step});

/// Every answer in the order it is asked. The link only when there is one, because it is optional.
List<BriefRow> briefRows(Brief brief) {
  String? words(String text) => text.trim().isEmpty ? null : text.trim();
  return <BriefRow>[
    (
      label: ContactCopy.briefNeeds,
      value: words(brief.typeLabels.join(', ')),
      step: 0,
    ),
    (label: ContactCopy.briefPlatform, value: brief.platform, step: 1),
    (label: ContactCopy.briefTimeline, value: brief.timeline, step: 2),
    (label: ContactCopy.briefBudget, value: brief.budget, step: 3),
    (label: ContactCopy.briefName, value: words(brief.name), step: 3),
    (label: ContactCopy.briefAbout, value: words(brief.message), step: 3),
    if (words(brief.link) != null)
      (label: ContactCopy.briefLink, value: words(brief.link), step: 3),
  ];
}

/// The live brief beside the form on a wide window. It is a quiet block in a pale blue, and each
/// answer comes in as it is given.
class BriefSummary extends StatelessWidget {
  const BriefSummary({required this.brief, this.minHeight = 0, super.key});

  final Brief brief;

  /// Lets the block end on the same line as the bar with Back and Next.
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final rows = briefRows(brief);
    final started = rows.any((row) => row.value != null);
    // The lines share the height, so the block looks filled from the start. 290 is everything else
    // in it: the padding, the title, and the words with the longest answers on three lines.
    final air = ((minHeight - 290) / 12).clamp(
      minHeight > 0 ? 7.0 : 11.0,
      20.0,
    );
    final content = Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 22),
      child: Builder(
        builder: (context) {
          final type = context.type;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Heading(
                    level: 2,
                    child: Text(ContactCopy.yourBrief, style: type.h3),
                  ),
                  const SizedBox(height: 14),
                  for (final (i, row) in rows.indexed)
                    _SummaryRow(row: row, first: i == 0, air: air),
                ],
              ),
              if (!started)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(ContactCopy.reviewEmpty, style: type.small),
                ),
            ],
          );
        },
      ),
    );
    final corners = BorderRadius.circular(Corners.tile);
    final c = context.colors;
    // At night a `Ground` gets a strong light of its own, which is too much for a quiet block.
    return c.isDark
        ? DecoratedBox(
            decoration: BoxDecoration(color: c.surface, borderRadius: corners),
            child: content,
          )
        : Ground(color: c.surfaceHigh, borderRadius: corners, child: content);
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.row,
    required this.first,
    required this.air,
  });

  final BriefRow row;
  final bool first;

  /// Space over and under the words.
  final double air;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final value = row.value;
    final reduced = Motion.reduced(context);
    return Semantics(
      container: true,
      label: '${row.label}, ${value ?? ContactCopy.reviewNotYet}',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: c.line)),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: air),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                flex: 6,
                child: Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(row.label, style: type.label),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 7,
                child: SmoothSize(
                  duration: Motion.base,
                  child: AnimatedOpacity(
                    duration: reduced ? Motion.fast : Motion.base,
                    curve: Motion.standard,
                    opacity: value == null ? 0 : 1,
                    child: SizedBox(
                      width: double.infinity,
                      child: Text(
                        // A line without words keeps its height, so the block does not grow
                        // when the answer comes.
                        value ?? ' ',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: type.small.copyWith(
                          color: c.text,
                          height: 1.36,
                          fontVariations: const <FontVariation>[
                            FontVariation('wght', 600),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The whole brief before it is sent, on a white sheet. A tap on an answer goes back to its
/// question.
class BriefReview extends StatelessWidget {
  const BriefReview({required this.brief, required this.onChange, super.key});

  final Brief brief;

  /// Called with the step that asks for the answer.
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    final rows = briefRows(brief);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: ContactCopy.yourBrief,
      child: Glass.still(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: <Widget>[
              for (final (i, row) in rows.indexed)
                _ReviewRow(
                  row: row,
                  first: i == 0,
                  onPressed: () => onChange(row.step),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.row,
    required this.first,
    required this.onPressed,
  });

  final BriefRow row;
  final bool first;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final layout = context.layout;
    final value = row.value ?? ContactCopy.reviewNotYet;
    final stacked = layout.isCompact;
    final side = stacked ? 20.0 : 28.0;

    final label = Text(row.label, style: type.label);
    final words = Text(value, style: type.body.copyWith(height: 1.45));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Pressable(
        onPressed: onPressed,
        // Read as one line.
        semanticLabel: '${row.label}, $value, ${ContactCopy.change}',
        focusRadius: Corners.small,
        builder: (context, states) => AnimatedContainer(
          duration: Motion.fast,
          curve: Motion.standard,
          width: double.infinity,
          decoration: BoxDecoration(
            color: c.accent.withValues(alpha: states.active ? 0.07 : 0),
            borderRadius: BorderRadius.circular(Corners.small),
          ),
          padding: EdgeInsets.symmetric(horizontal: side - 6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: first ? null : Border(top: BorderSide(color: c.line)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                crossAxisAlignment: stacked
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: stacked
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              label,
                              const SizedBox(height: 2),
                              words,
                            ],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              SizedBox(
                                width: 156,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: label,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(child: words),
                            ],
                          ),
                  ),
                  const SizedBox(width: 16),
                  Padding(
                    padding: EdgeInsets.only(top: stacked ? 0 : 3),
                    child: Text(
                      ContactCopy.change,
                      style: type.label.copyWith(
                        color: c.accent,
                        decoration: states.active
                            ? TextDecoration.underline
                            : TextDecoration.none,
                        decorationColor: c.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
