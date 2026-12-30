import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/glass_drop.dart';
import '../../widgets/heading.dart';
import '../../widgets/glass_pour.dart';
import '../../widgets/responsive.dart';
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

/// The four places as cards of one size, newest first: a row of four on a wide window, two by two on
/// a tablet, one under the other on a phone.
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
    const gap = 16.0;
    return Column(
      children: <Widget>[
        for (var start = 0; start < experience.length; start += columns)
          Padding(
            padding: EdgeInsets.only(top: start == 0 ? 0 : gap),
            // The cards of one row are equally high.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (var i = start; i < start + columns; i++) ...<Widget>[
                    if (i > start) const SizedBox(width: gap),
                    Expanded(
                      child: i < experience.length
                          ? _Place(job: experience[i], now: i == 0)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Each company's own colour, from its logo: webpoint.io, classic.com.np and ekbana.com, read on
/// 2026-12-30. Sulav Pay's site did not open, so it has the navy of its NCash icon.
const Map<String, Color> _companyColours = <String, Color>{
  'Webpoint Solutions': Color(0xFF145AFF),
  'Classic Tech': Color(0xFF0B6B35),
  'Sulav Pay Pvt. Ltd.': Color(0xFF102340),
  'EKbana Solutions': Color(0xFF8DBB45),
};

/// One place: when, its name, and what he was there. All names have the same letters and size. The
/// present one is marked. A plain card with a bead of the company's colour, which fills the card
/// with its glass under the pointer, the same as a row of the app list (see [GlassPour]).
class _Place extends StatelessWidget {
  const _Place({required this.job, required this.now});

  final Experience job;
  final bool now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final colour = _companyColours[job.company] ?? c.surfaceHigh;
    return GlassPour(
      colour: colour,
      radius: Corners.tile,
      lit: _Facts(job: job, now: now, colour: colour, lit: true),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(Corners.tile),
          boxShadow: Shadows.soft(),
        ),
        child: _Facts(job: job, now: now, colour: colour),
      ),
    );
  }
}

/// What a card says. [lit] is the copy on the coloured glass.
class _Facts extends StatelessWidget {
  const _Facts({
    required this.job,
    required this.now,
    required this.colour,
    this.lit = false,
  });

  final Experience job;
  final bool now;
  final Color colour;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    // The ink that can be read on the company's colour.
    final ink = lit ? SiteColors.on(colour).text : c.text;
    final white = lit ? Colors.white : null;
    return Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Room for the mark on every card, so the names stand on one line.
          SizedBox(
            height: 28 * MediaQuery.textScalerOf(context).scale(1),
            child: Row(
              children: <Widget>[
                GlassPill(
                  lit: false,
                  drop: GlassDrop.bead(white ?? colour),
                  child: const SizedBox.square(dimension: 16),
                ),
                if (now) ...<Widget>[
                  const SizedBox(width: 10),
                  GlassPill(
                    lit: false,
                    drop: GlassDrop.bead(white ?? c.button),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 3,
                      ),
                      child: Text(
                        'Now',
                        style: type.small.copyWith(
                          color: lit ? colour : c.onButton,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Heading(
            level: 3,
            child: Text(
              job.company,
              style: displayStyle(
                size: 23,
                weight: 740,
                height: 1.12,
                color: ink,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            job.role,
            style: type.body.copyWith(
              color: ink,
              fontVariations: const <FontVariation>[FontVariation('wght', 650)],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            job.period,
            style: type.small.copyWith(color: lit ? ink : c.textMuted),
          ),
        ],
      ),
    );
  }
}
