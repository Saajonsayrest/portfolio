import 'package:flutter/material.dart';

import '../design/tokens.dart';
import '../design/typography.dart';

/// A word of a project's stack. Plain text: a box around it would look like a button.
class StackChip extends StatelessWidget {
  const StackChip(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: context.type.body.copyWith(
        color: context.colors.textMuted,
        height: 1.4,
        fontVariations: const <FontVariation>[FontVariation('wght', 550)],
      ),
    );
  }
}

/// The words of a stack in a row that wraps, with enough air between them to read each one alone.
class StackChips extends StatelessWidget {
  const StackChips(this.labels, {super.key});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 28,
      runSpacing: 8,
      children: <Widget>[for (final label in labels) StackChip(label)],
    );
  }
}
