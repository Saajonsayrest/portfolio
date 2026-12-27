import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../design/breakpoints.dart';
import '../../design/typography.dart';
import '../../widgets/accordion.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/heading.dart';
import '../../widgets/section.dart';

/// "Questions clients ask": the title, and the questions beside it on a wide window. Draws nothing
/// while [items] is empty.
class FaqBlock extends StatelessWidget {
  const FaqBlock({this.items = FaqCopy.items, super.key});

  final List<QaItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }
    final title = Heading(
      level: 2,
      child: BalancedText(FaqCopy.title, style: context.type.h2),
    );
    final questions = Accordion(
      items: <AccordionItem>[
        for (final item in items)
          AccordionItem(title: item.question, body: item.answer),
      ],
    );
    return Section(
      child: context.layout.isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(flex: 5, child: title),
                const SizedBox(width: 40),
                Expanded(flex: 7, child: questions),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[title, const SizedBox(height: 28), questions],
            ),
    );
  }
}
