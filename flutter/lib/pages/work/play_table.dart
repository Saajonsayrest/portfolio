import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/motion.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/glass.dart';
import '../../widgets/icons.dart';
import '../../widgets/listing_card.dart';
import '../../widgets/pressable.dart';
import '../../widgets/project_icon.dart';
import '../../widgets/reveal.dart';
import '../../widgets/section.dart';
import '../../widgets/site_link.dart';

/// "On Google Play": the seven store listings on one round white surface, with thin lines between
/// them. Each row is a link to its store page.
class PlayTable extends StatelessWidget {
  const PlayTable({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final c = context.colors;
    final compact = layout.isCompact;
    // The rows keep this much from the edge of the surface. Their round corners follow its corner.
    final edge = compact ? 6.0 : 12.0;
    final radius = compact ? Corners.tile + 2 : 40.0;

    return Section(
      xray: Xray.playTable,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Reveal(
            child: SectionHeader(
              title: WorkCopy.listingsTitle,
              lede: WorkCopy.listingsLede,
            ),
          ),
          SizedBox(height: compact ? 28 : 40),
          Reveal(
            child: Glass.still(
              radius: radius,
              child: Padding(
                padding: EdgeInsets.all(edge),
                child: Column(
                  children: <Widget>[
                    for (final (i, listing)
                        in playListings.indexed) ...<Widget>[
                      if (i > 0)
                        Padding(
                          padding: EdgeInsets.only(
                            left: compact ? 78 : 104,
                            right: compact ? 14 : 20,
                          ),
                          child: SizedBox(
                            height: 1,
                            width: double.infinity,
                            child: ColoredBox(color: c.line),
                          ),
                        ),
                      _Row(listing: listing, radius: radius - edge),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "100,000+ installs", in figures of one width so the rows line up at the right.
class _Installs extends StatelessWidget {
  const _Installs(this.listing, {this.style, this.align});

  final PlayListing listing;
  final TextStyle? style;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Text(
      listingInstalls(listing),
      textAlign: align,
      style: (style ?? type.body).copyWith(
        fontVariations: const <FontVariation>[FontVariation('wght', 600)],
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.listing, required this.radius});

  final PlayListing listing;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final layout = context.layout;
    final reduced = Motion.reduced(context);
    final large = MediaQuery.textScalerOf(context).scale(16) / 16 > 1.3;
    final name = Text(
      listing.name,
      style: layout.isCompact
          ? type.body.copyWith(
              fontSize: 17,
              height: 1.3,
              fontVariations: const <FontVariation>[FontVariation('wght', 650)],
            )
          : type.h3,
    );
    final note = BalancedText(
      listing.note,
      style: (layout.isCompact ? type.small : type.body).copyWith(
        color: c.textMuted,
        height: 1.4,
      ),
    );

    return SiteLink(
      href: listing.url,
      semanticLabel:
          '${listing.name}, ${listingInstalls(listing)}. ${listing.note}. Opens Google Play.',
      minSize: Size.zero,
      focusRadius: radius,
      alignment: Alignment.centerLeft,
      builder: (context, PressStates states) {
        Widget icon(double size) => AnimatedScale(
          scale: reduced
              ? 1
              : (states.pressed ? 0.95 : (states.active ? 1.06 : 1)),
          duration: Motion.base,
          curve: Motion.standard,
          child: ListingIcon(listing: listing, size: size, shadow: true),
        );
        return AnimatedContainer(
          duration: Motion.fast,
          curve: Motion.standard,
          width: double.infinity,
          padding: layout.isCompact
              ? const EdgeInsets.fromLTRB(12, 14, 14, 14)
              : const EdgeInsets.fromLTRB(20, 18, 20, 18),
          decoration: BoxDecoration(
            color: states.active
                ? c.surfaceHigh.withValues(alpha: 0.6)
                : c.surfaceHigh.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: layout.isCompact
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    icon(52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (large) ...<Widget>[name, _Installs(listing)] else
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: <Widget>[
                                Expanded(child: name),
                                const SizedBox(width: 8),
                                _Installs(
                                  listing,
                                  style: type.small.copyWith(color: c.text),
                                ),
                              ],
                            ),
                          const SizedBox(height: 2),
                          note,
                        ],
                      ),
                    ),
                  ],
                )
              : Row(
                  children: <Widget>[
                    icon(64),
                    const SizedBox(width: 20),
                    if (layout.isWide) ...<Widget>[
                      // Shares of the row, so the columns line up from row to row.
                      Expanded(flex: 4, child: name),
                      const SizedBox(width: 24),
                      Expanded(flex: 5, child: note),
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 2,
                        child: _Installs(listing, align: TextAlign.end),
                      ),
                    ] else ...<Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            name,
                            const SizedBox(height: 2),
                            note,
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      _Installs(listing),
                    ],
                    const SizedBox(width: 20),
                    SiteIcon(
                      SiteIconKind.arrowUpRight,
                      size: 22,
                      strokeWidth: 2,
                      color: states.active ? c.text : c.textFaint,
                    ),
                  ],
                ),
        );
      },
    );
  }
}
