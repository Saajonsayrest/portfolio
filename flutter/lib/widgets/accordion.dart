import 'package:flutter/material.dart';

import '../design/motion.dart';
import '../design/shape.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import 'glass.dart';
import 'icons.dart';
import 'pressable.dart';

class AccordionItem {
  const AccordionItem({required this.title, required this.body});

  final String title;
  final String body;
}

/// A list of questions on soft white rows, one open at a time. The height animates with
/// [AnimatedSize], and changes at once when the visitor asked for less motion.
class Accordion extends StatefulWidget {
  const Accordion({required this.items, this.initiallyOpen, super.key});

  final List<AccordionItem> items;

  /// Index of the item that starts open. Null starts them all closed.
  final int? initiallyOpen;

  @override
  State<Accordion> createState() => _AccordionState();
}

class _AccordionState extends State<Accordion> {
  late int? _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        for (final (i, item) in widget.items.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
            child: _Row(
              item: item,
              open: _open == i,
              onToggle: () => setState(() => _open = _open == i ? null : i),
            ),
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.item, required this.open, required this.onToggle});

  final AccordionItem item;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final reduced = Motion.reduced(context);
    final time = reduced ? Duration.zero : Motion.base;
    final answer = open
        ? Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: kMeasure),
                child: Text(
                  item.body,
                  style: type.body.copyWith(color: c.textMuted),
                ),
              ),
            ),
          )
        : const SizedBox(width: double.infinity);

    return Glass.still(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Pressable(
            onPressed: onToggle,
            focusRadius: Corners.tile,
            minSize: const Size(48, 56),
            builder: (context, states) {
              return Semantics(
                expanded: open,
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            item.title,
                            style: type.h3.copyWith(
                              color: states.active ? c.accent : c.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: time,
                          curve: Motion.standard,
                          child: SiteIcon(
                            SiteIconKind.chevronDown,
                            strokeWidth: 2.25,
                            color: states.active ? c.accent : c.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          // An AnimatedSize with no duration throws, so it is left out.
          if (reduced)
            answer
          else
            AnimatedSize(
              duration: time,
              curve: Motion.standard,
              alignment: Alignment.topCenter,
              child: answer,
            ),
        ],
      ),
    );
  }
}
