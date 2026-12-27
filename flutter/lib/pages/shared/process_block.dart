import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../design/breakpoints.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/heading.dart';
import '../../widgets/section.dart';

/// "How a project runs with me": the steps in reading order, each under a thin line. Draws nothing
/// while [steps] is empty, because the answers in plan/07-questions.md are promises to clients and
/// are his to write.
class ProcessBlock extends StatelessWidget {
  const ProcessBlock({this.steps = ProcessCopy.steps, super.key});

  final List<ProcessStep> steps;

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) {
      return const SizedBox.shrink();
    }
    final layout = context.layout;
    final columns = layout.isCompact
        ? 1
        : (steps.length >= 4 && layout.isWide ? 4 : 2);

    return Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Heading(
            level: 2,
            child: BalancedText(ProcessCopy.title, style: context.type.h2),
          ),
          SizedBox(height: layout.isCompact ? 28 : 48),
          for (var start = 0; start < steps.length; start += columns)
            Padding(
              padding: EdgeInsets.only(top: start == 0 ? 0 : 32),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (var i = start; i < start + columns; i++) ...<Widget>[
                    if (i > start) const SizedBox(width: 32),
                    Expanded(
                      child: i < steps.length
                          ? _Step(step: steps[i])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.step});

  final ProcessStep step;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Divider(height: 1, thickness: 1, color: c.line),
        const SizedBox(height: 20),
        Heading(level: 3, child: Text(step.title, style: type.h3)),
        const SizedBox(height: 8),
        BalancedText(step.body, style: type.body.copyWith(color: c.textMuted)),
      ],
    );
  }
}
