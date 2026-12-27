import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/site.dart';
import '../../design/breakpoints.dart';
import '../../design/typography.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/copy_button.dart';
import '../../widgets/glass.dart';
import '../../widgets/heading.dart';
import '../../widgets/text_link.dart';
import 'brief_plan.dart';

/// Under the form, for a visitor who would rather write or call: the email with a copy button,
/// WhatsApp, and the profiles where I can be hired.
class DirectWays extends StatelessWidget {
  const DirectWays({super.key});

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final layout = context.layout;
    final large = type.h3.copyWith(
      fontSize: layout.isCompact ? 19 : 21,
      height: 1.3,
    );
    final links = profileLinks.where(
      (link) =>
          const <String>{'LinkedIn', 'Fiverr', 'Upwork'}.contains(link.label),
    );

    final ways = <Widget>[
      _Way(
        label: ContactCopy.emailLabel,
        children: <Widget>[
          // On one line where both fit.
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              children: <Widget>[
                TextLink(
                  label: site.email,
                  href: 'mailto:${site.email}',
                  style: large,
                ),
                CopyButton(
                  text: site.email,
                  label: HomeCopy.copyEmail,
                  doneLabel: HomeCopy.emailCopied,
                ),
              ],
            ),
          ),
        ],
      ),
      _Way(
        label: ContactCopy.whatsappLabel,
        children: <Widget>[
          TextLink(
            label: site.whatsappNumber,
            href: site.whatsappUrl,
            arrow: true,
            style: large,
          ),
        ],
      ),
      _Way(
        label: ContactCopy.linksLabel,
        children: <Widget>[
          Wrap(
            spacing: 24,
            children: <Widget>[
              for (final link in links)
                TextLink(
                  label: link.label,
                  href: link.url,
                  arrow: true,
                  style: large,
                ),
            ],
          ),
        ],
      ),
    ];

    // The tiles end on the same lines as the answers over them. The words without a tile stand on the
    // line of the page.
    final side = BriefPlan.paperSide(layout);
    final words = EdgeInsets.symmetric(horizontal: layout.sidePadding - side);
    final content = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: SiteLayout.contentMaxWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: words,
            child: Heading(
              level: 2,
              child: Text(ContactCopy.sideTitle, style: type.h2),
            ),
          ),
          SizedBox(height: layout.isCompact ? 20 : 28),
          if (layout.isWide)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final (i, way) in ways.indexed) ...<Widget>[
                    if (i > 0) const SizedBox(width: 16),
                    Expanded(flex: i == 0 ? 5 : 4, child: way),
                  ],
                ],
              ),
            )
          else
            for (final (i, way) in ways.indexed) ...<Widget>[
              if (i > 0) const SizedBox(height: 12),
              way,
            ],
          if (ContactCopy.replyTime.isNotEmpty) ...<Widget>[
            const SizedBox(height: 20),
            Padding(
              padding: words,
              child: Text(ContactCopy.replyTime, style: type.small),
            ),
          ],
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        side,
        layout.sectionPadding / 2,
        side,
        // The footer is a block with a colour of its own, so it needs less air over it.
        layout.isWide ? 48 : layout.sectionPadding / 2,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: XrayLabel(entry: Xray.contactDirect, child: content),
      ),
    );
  }
}

/// One way to reach me, on a pane of glass.
class _Way extends StatelessWidget {
  const _Way({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Glass.still(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label, style: context.type.label),
            ...children,
          ],
        ),
      ),
    );
  }
}
