import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/heading.dart';
import '../../widgets/responsive.dart';
import '../../widgets/stretch_title.dart';
import '../../widgets/text_link.dart';

/// Two short paragraphs about the person behind the work, and under them the places he worked at
/// since 2022, newest first. A round block in the palest blue of the site.
class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    return Padding(
      padding: EdgeInsets.only(top: layout.sectionPadding / 2),
      child: XrayLabel(
        entry: Xray.homeAbout,
        child: GroundBlock(
          color: context.colors.surfaceHigh,
          child: SiteContainer(
            child: Padding(
              padding: EdgeInsets.symmetric(
                vertical: layout.isCompact || layout.isShort ? 48 : 88,
              ),
              child: const _Content(),
            ),
          ),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final layout = context.layout;

    final title = Heading(
      level: 2,
      child: BalancedText(HomeCopy.aboutTitle, style: type.h2),
    );
    final words = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: kMeasure),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final (i, paragraph) in HomeCopy.about.indexed) ...<Widget>[
            if (i > 0) const SizedBox(height: 18),
            BalancedText(paragraph, style: type.lede.copyWith(color: c.text)),
          ],
          const SizedBox(height: 12),
          TextLink(
            label: HomeCopy.aboutLink,
            href: '/about/',
            arrow: true,
            style: type.button,
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (layout.isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(flex: 5, child: title),
              const SizedBox(width: 40),
              Expanded(flex: 7, child: words),
            ],
          )
        else ...<Widget>[title, const SizedBox(height: 20), words],
        SizedBox(height: layout.isCompact || layout.isShort ? 36 : 72),
        const _Path(),
      ],
    );
  }
}

/// The four places in a row on a wide window, two by two on a tablet, one under the other on a
/// phone.
class _Path extends StatelessWidget {
  const _Path();

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final scale = math.max<double>(
      1,
      MediaQuery.textScalerOf(context).scale(16) / 16,
    );
    final columns = layout.isWide
        ? 4
        : (layout.contentWidth / scale >= 480 ? 2 : 1);
    return Column(
      children: <Widget>[
        for (var start = 0; start < experience.length; start += columns)
          Padding(
            padding: EdgeInsets.only(top: start == 0 ? 0 : 32),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (var i = start; i < start + columns; i++) ...<Widget>[
                  if (i > start) SizedBox(width: layout.isWide ? 32 : 40),
                  Expanded(
                    child: i < experience.length
                        ? _Place(job: experience[i])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// One place: its name as wide as the column, then what he was there and when.
class _Place extends StatelessWidget {
  const _Place({required this.job});

  final Experience job;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Divider(height: 1, thickness: 1, color: c.line),
        const SizedBox(height: 18),
        StretchTitle(
          level: 3,
          lines: <String>[job.company],
          size: 38,
          weight: 700,
          lineHeight: 1,
        ),
        const SizedBox(height: 10),
        Text(
          job.role,
          style: type.body.copyWith(
            fontVariations: const <FontVariation>[FontVariation('wght', 650)],
          ),
        ),
        const SizedBox(height: 2),
        Text(job.period, style: type.small),
      ],
    );
  }
}
