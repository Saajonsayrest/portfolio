import 'package:flutter/material.dart';

import '../design/breakpoints.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import '../showcase/xray.dart';
import '../showcase/xray_labels.dart';
import 'heading.dart';
import 'responsive.dart';

/// A page section: the right vertical padding for the layout, content centred and capped.
///
/// `SiteLayout.sectionPadding` is the space between two sections, so each section pads half of
/// it on each side. Without that, two sections would stack their padding and the gap would
/// double (256px between sections at 1280, which reads as a page with holes in it).
class Section extends StatelessWidget {
  const Section({
    required this.child,
    this.padTop = true,
    this.padBottom = true,
    this.xray,
    super.key,
  });

  final Widget child;
  final bool padTop;
  final bool padBottom;

  /// The x-ray mode label for this section. Null for a section that has none.
  final XrayEntry? xray;

  @override
  Widget build(BuildContext context) {
    final pad = context.layout.sectionPadding / 2;
    final content = SiteContainer(child: child);
    final entry = xray;
    return Padding(
      padding: EdgeInsets.only(
        top: padTop ? pad : 0,
        bottom: padBottom ? pad : 0,
      ),
      child: entry == null ? content : XrayLabel(entry: entry, child: content),
    );
  }
}

/// Mono label eyebrow, section title, optional lede.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.eyebrow,
    this.lede,
    super.key,
  });

  final String title;
  final String? eyebrow;
  final String? lede;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (eyebrow != null) ...<Widget>[
          Text(eyebrow!, style: type.label.copyWith(color: c.accent)),
          const SizedBox(height: 16),
        ],
        Heading(level: 2, child: Text(title, style: type.h2)),
        if (lede != null) ...<Widget>[
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMeasure),
            child: Text(lede!, style: type.lede),
          ),
        ],
      ],
    );
  }
}
