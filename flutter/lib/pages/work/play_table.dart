import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/project_colour.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/glass_pour.dart';
import '../../widgets/icons.dart';
import '../../widgets/listing_card.dart';
import '../../widgets/project_icon.dart';
import '../../widgets/reveal.dart';
import '../../widgets/section.dart';
import '../../widgets/site_link.dart';

/// "On Google Play": one row for each listing, each a link to the app's page. At rest the rows are
/// plain. Under the pointer a row gets the site's liquid glass, filled with the colour of the app's
/// icon (see [GlassPour]). Every row has its own, so a pointer or a scroll that passes several rows
/// lights them one after another.
class PlayTable extends StatelessWidget {
  const PlayTable({super.key});

  @override
  Widget build(BuildContext context) {
    final compact = context.layout.isCompact;
    return Section(
      xray: Xray.playTable,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Reveal(
            child: SectionHeader(
              title: WorkCopy.listingsTitle,
              lede: WorkCopy.listingsLede,
            ),
          ),
          SizedBox(height: compact ? 20 : 28),
          for (final (i, listing) in _listed.indexed) ...<Widget>[
            if (i > 0) const SizedBox(height: 4),
            _Row(listing: listing),
          ],
        ],
      ),
    );
  }
}

/// The biggest install numbers first, then the order of the blocks above.
const List<String> _order = <String>[
  'classic-tech',
  'classic-engine',
  'ncash',
  'wipray',
  'luminate',
  'jeewit-bachan',
  'caro-tv-nepal',
  'dealer-partner',
  'smartsikshya',
  'fhcb-affiliate-pos',
  'nnet',
];

int _placeOf(PlayListing listing) {
  final at = _order.indexOf(listing.id);
  return at < 0 ? _order.length : at;
}

final List<PlayListing> _listed = <PlayListing>[...playListings]
  ..sort((a, b) => _placeOf(a).compareTo(_placeOf(b)));

class _Row extends StatelessWidget {
  const _Row({required this.listing});

  final PlayListing listing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final compact = context.layout.isCompact;
    final radius = compact ? 28.0 : 100.0;
    return GlassPour(
      colour: iconColourOf(listing.id),
      radius: radius,
      // Past the words on both sides, so they stay in line with the title of the section.
      bleed: compact ? 12 : 24,
      lit: _Words(
        listing: listing,
        ink: Colors.white,
        quiet: Colors.white,
        lit: true,
      ),
      child: SiteLink(
        href: listing.path,
        semanticLabel:
            '${listing.name}, ${listingInstalls(listing)}. ${listing.note}. Opens the page of the app.',
        minSize: Size.zero,
        focusRadius: radius,
        alignment: Alignment.centerLeft,
        builder: (context, states) =>
            _Words(listing: listing, ink: c.text, quiet: c.textMuted),
      ),
    );
  }
}

/// One app of the list: icon, name, what it is and its installs. [lit] is the copy under the glass,
/// where the icon looks larger and the arrow has gone on a little.
class _Words extends StatelessWidget {
  const _Words({
    required this.listing,
    required this.ink,
    required this.quiet,
    this.lit = false,
  });

  final PlayListing listing;
  final Color ink;
  final Color quiet;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final compact = context.layout.isCompact;
    final installs = Text(
      listingInstalls(listing),
      style: type.small.copyWith(
        color: ink,
        fontVariations: const <FontVariation>[FontVariation('wght', 700)],
      ),
    );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 12 : 16),
      child: Row(
        children: <Widget>[
          Transform.scale(
            scale: lit ? 1.08 : 1,
            child: ListingIcon(
              listing: listing,
              size: compact ? 52 : 60,
              shadow: true,
            ),
          ),
          SizedBox(width: compact ? 14 : 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  listing.name,
                  style: type.h3.copyWith(
                    fontSize: compact ? 18 : 22,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 2),
                BalancedText(
                  listing.note,
                  style: type.small.copyWith(color: quiet, height: 1.35),
                ),
                if (compact) installs,
              ],
            ),
          ),
          if (!compact) ...<Widget>[const SizedBox(width: 20), installs],
          SizedBox(width: compact ? 8 : 24),
          Transform.translate(
            offset: Offset(lit ? 4 : 0, 0),
            child: SiteIcon(
              SiteIconKind.arrowRight,
              size: 22,
              strokeWidth: 2.25,
              color: quiet,
            ),
          ),
        ],
      ),
    );
  }
}
