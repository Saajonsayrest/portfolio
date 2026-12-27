import 'package:flutter/widgets.dart';

/// A heading for screen readers and search: its own semantics node (`container`), marked as a
/// heading with its level, which Flutter web draws as `<h1>` to `<h6>`.
///
/// Without `container` Flutter merges a heading's text into the paragraph next to it, so a
/// screen reader would read the eyebrow, the title and the lede as one block and heading
/// navigation would skip it. Pass [label] when the visible text is split into pieces (a serif
/// accent), so it is still read as one sentence.
class Heading extends StatelessWidget {
  const Heading({
    required this.level,
    required this.child,
    this.label,
    super.key,
  });

  /// 1 for the page title, 2 for a section, 3 for a tile or a step.
  final int level;
  final Widget child;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      header: true,
      headingLevel: level,
      label: label,
      excludeSemantics: label != null,
      child: child,
    );
  }
}
