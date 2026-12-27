import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../design/motion.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/glass.dart';
import '../../widgets/pressable.dart';
import 'brief_plan.dart';

/// The answers of one question as big tiles that fill the grid. The last tile takes what is left of
/// its row, so the grid always ends in a straight edge.
class AnswerGrid extends StatelessWidget {
  const AnswerGrid({
    required this.question,
    required this.answers,
    required this.chosen,
    required this.onTap,
    this.many = false,
    this.rowHeight,
    super.key,
  });

  /// Names the group for a screen reader.
  final String question;

  /// An id and the words on the tile.
  final List<(String, String)> answers;

  /// The ids that are chosen.
  final Set<String> chosen;
  final ValueChanged<String> onTap;

  /// More than one answer may be chosen: the tiles are checkboxes. Otherwise radio buttons.
  final bool many;

  /// The least height of a row. When null the rows share the height that is planned for the answers
  /// in this window.
  final double? rowHeight;

  @override
  Widget build(BuildContext context) {
    final plan = BriefPlan.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final gap = plan.gap;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: question,
      role: many ? SemanticsRole.none : SemanticsRole.radioGroup,
      child: LayoutBuilder(
        builder: (context, box) {
          final columns = plan.columnsFor(answers.length, box.maxWidth, scale);
          final rows = (answers.length / columns).ceil();
          final width = (box.maxWidth - gap * (columns - 1)) / columns;
          final least = math.max(
            48.0,
            rowHeight ?? (plan.gridHeight - gap * (rows - 1)) / rows,
          );

          return Column(
            children: <Widget>[
              for (var row = 0; row < rows; row++) ...<Widget>[
                if (row > 0) SizedBox(height: gap),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (
                        var i = row * columns;
                        i < math.min((row + 1) * columns, answers.length);
                        i++
                      ) ...<Widget>[
                        if (i % columns > 0) SizedBox(width: gap),
                        _tile(i, width, least),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _tile(int i, double width, double minHeight) {
    final (id, words) = answers[i];
    final tile = AnswerTile(
      label: words,
      chosen: chosen.contains(id),
      many: many,
      minHeight: minHeight,
      width: width,
      onPressed: () => onTap(id),
    );
    return i == answers.length - 1
        ? Expanded(child: tile)
        : SizedBox(width: width, child: tile);
  }
}

/// One answer: a white tile that sinks a little under the finger and fills with the accent when it
/// is chosen. The mark in it is square where many can be chosen and round where only one can, and a
/// check pops into it, so the choice is never told by colour alone.
class AnswerTile extends StatelessWidget {
  const AnswerTile({
    required this.label,
    required this.chosen,
    required this.many,
    required this.onPressed,
    this.minHeight = 56,
    this.width = 180,
    super.key,
  });

  final String label;
  final bool chosen;
  final bool many;
  final VoidCallback onPressed;
  final double minHeight;

  /// Width of a tile of this grid. It decides the size of the words, so all tiles agree.
  final double width;

  /// `Shadows.soft`, drawn in under the tile. Tiles stand close together, and the full shadow of
  /// one would fall on the face of the next and make the white look dirty.
  static List<BoxShadow> _shadow(Color? on) => <BoxShadow>[
    for (final layer in Shadows.soft(on))
      BoxShadow(
        color: layer.color,
        blurRadius: math.min(layer.blurRadius, 18),
        spreadRadius: layer.blurRadius > 18 ? -7 : 0,
        offset: Offset(0, math.min(layer.offset.dy, 9)),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduced = Motion.reduced(context);
    final duration = reduced ? Duration.zero : Motion.base;

    // A high tile has its mark above the words, a low one has it in front of them. A narrow tile
    // needs more height for it, because its words may take two lines.
    final high = minHeight >= (width < 260 ? 120 : 92);
    final huge = high && minHeight >= 170 && width >= 260;
    final radius = high ? Corners.tile : math.min(22.0, minHeight * 0.36);
    // Two answers beside each other on a phone. The longest answer still takes two lines there.
    final small = width < 172;
    final smallest = width < 150;
    final double size = huge
        ? 28
        : high
        ? (width >= 200 ? 20 : (minHeight >= 130 && !small ? 19 : 17))
        : (smallest ? 13.5 : (small ? 15 : (width >= 300 ? 18 : 16)));
    final style = context.type.button.copyWith(
      fontSize: size,
      height: 1.22,
      color: chosen ? c.onAccent : c.text,
    );
    final mark = _Mark(
      chosen: chosen,
      many: many,
      size: huge
          ? 34
          : (high || width >= 200 ? 24 : (smallest ? 17 : (small ? 20 : 22))),
    );

    return Pressable(
      onPressed: onPressed,
      minSize: Size(48, minHeight),
      focusRadius: radius,
      builder: (context, states) {
        final fill = Glass.stillFill(c);
        final lifted = states.hovered && !states.pressed && !reduced;
        return Semantics(
          checked: chosen,
          inMutuallyExclusiveGroup: many ? null : true,
          child: AnimatedScale(
            duration: Motion.fast,
            curve: Motion.standard,
            scale: states.pressed && !reduced ? 0.97 : 1,
            child: AnimatedContainer(
              duration: duration,
              curve: Motion.standard,
              width: double.infinity,
              height: double.infinity,
              transform: Matrix4.translationValues(0, lifted ? -3 : 0, 0),
              padding: high
                  ? (huge
                        ? const EdgeInsets.fromLTRB(26, 24, 24, 24)
                        : const EdgeInsets.fromLTRB(20, 18, 18, 18))
                  : EdgeInsets.fromLTRB(
                      smallest ? 9 : (width >= 200 ? 18 : (small ? 12 : 14)),
                      width >= 200 ? 9 : 5,
                      small ? 6 : 8,
                      width >= 200 ? 9 : 5,
                    ),
              decoration: BoxDecoration(
                color: chosen
                    ? c.accent
                    : (states.active
                          ? Color.alphaBlend(
                              c.accent.withValues(alpha: 0.05),
                              fill,
                            )
                          : fill),
                borderRadius: BorderRadius.circular(radius),
                boxShadow: _shadow(chosen ? c.accent : null),
              ),
              // The rim and the shine of all the glass on the site.
              foregroundDecoration: GlassLight(
                radius: radius,
                shine: GlassLight.of(c),
              ),
              child: high
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        mark,
                        const SizedBox(height: 10),
                        Text(label, style: style),
                      ],
                    )
                  : Row(
                      children: <Widget>[
                        mark,
                        SizedBox(
                          width: smallest
                              ? 6
                              : (small ? 8 : (width >= 200 ? 14 : 10)),
                        ),
                        Expanded(child: Text(label, style: style)),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

/// The checkbox or the radio button of a tile. The check pops in.
class _Mark extends StatelessWidget {
  const _Mark({required this.chosen, required this.many, required this.size});

  final bool chosen;
  final bool many;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduced = Motion.reduced(context);
    final corners = BorderRadius.circular(many ? size * 0.34 : size / 2);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: corners,
              border: Border.all(
                color: chosen
                    ? c.onAccent.withValues(alpha: 0)
                    : c.textFaint.withValues(alpha: 0.75),
                width: 2,
              ),
            ),
          ),
          AnimatedScale(
            duration: reduced ? Duration.zero : Motion.base,
            curve: chosen ? Curves.easeOutBack : Motion.standard,
            scale: chosen ? 1 : 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: corners,
                color: c.onAccent,
              ),
              child: CustomPaint(painter: CheckPainter(c.accent)),
            ),
          ),
        ],
      ),
    );
  }
}

/// A check with round ends, drawn to fit its box.
class CheckPainter extends CustomPainter {
  const CheckPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    canvas.drawPath(
      Path()
        ..moveTo(6.8 * u, 12.6 * u)
        ..lineTo(10.4 * u, 16.2 * u)
        ..lineTo(17.4 * u, 8.6 * u),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8 * u
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(CheckPainter old) => old.color != color;
}
