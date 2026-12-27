import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/motion.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/heading.dart';
import '../../widgets/listing_card.dart';
import '../../widgets/pressable.dart';
import '../../widgets/responsive.dart';
import '../../widgets/reveal.dart';
import '../../widgets/site_link.dart';

/// The apps on Google Play as the home screen of a phone: the real icon, the name under it and
/// the installs. Each one opens its store page.
///
/// Four in a row on a phone, all seven in one row from a small tablet up. The outer icons stand
/// on the edges of the page's content, so the first one is in line with the title. The names are
/// wider than the icons and reach a little into the margin, the same as on a phone.
class PlayGrid extends StatelessWidget {
  const PlayGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final pad = layout.sectionPadding / 2;
    return XrayLabel(
      entry: Xray.proof,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SiteContainer(
              child: Reveal(
                child: Heading(
                  level: 2,
                  child: Text(HomeCopy.proofTitle, style: context.type.h2),
                ),
              ),
            ),
            SizedBox(height: layout.isCompact ? 28 : 44),
            Reveal(child: _Icons(layout: layout)),
          ],
        ),
      ),
    );
  }
}

class _Icons extends StatelessWidget {
  const _Icons({required this.layout});

  final SiteLayout layout;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final room = layout.contentWidth;
    final across = room >= 600 ? playListings.length : 4;
    final icon = across == 4
        ? (room * 0.19).clamp(52.0, 88.0).toDouble()
        : (room * 0.096).clamp(60.0, 96.0).toDouble();
    // From the middle of one icon to the middle of the next.
    final pitch = (room - icon) / (across - 1);

    final name = context.type.button.copyWith(
      fontSize: (pitch / 6.4).clamp(11.5, across == 4 ? 14.5 : 16).toDouble(),
      height: 1.25,
    );
    double widest(Iterable<String> texts, TextStyle style) =>
        texts.map((text) => _widthOf(text, style, scaler)).reduce(math.max);

    final names = playListings.map((listing) => listing.name);
    if (widest(names.expand((name) => name.split(' ')), name) > pitch) {
      // The visitor's text is too large for a grid.
      return SiteContainer(child: _Rows(columns: room >= 900 ? 2 : 1));
    }

    final count = context.type.small.copyWith(
      fontSize: name.fontSize! - 0.5,
      height: 1.35,
    );
    // Names that would nearly touch their neighbours take two lines, all of them.
    final split = widest(names, name) > pitch - 14;
    final spelled =
        widest(playListings.map(listingInstalls), count) < pitch - 14;

    final margin = (layout.width - room) / 2 - (pitch - icon) / 2;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: math.max(0, margin)),
      child: Wrap(
        runSpacing: 20,
        children: <Widget>[
          for (final listing in playListings)
            SizedBox(
              // A hair less than the sum, so a rounding error never wraps the last one.
              width: pitch - 0.01,
              child: _InstallLink(
                listing: listing,
                builder: (context, states) => Column(
                  children: <Widget>[
                    const SizedBox(height: 6, width: double.infinity),
                    _LiveIcon(listing.icon, size: icon, states: states),
                    const SizedBox(height: 12),
                    Text(
                      split
                          ? listing.name.replaceAll(_lastSpace, '\n')
                          : listing.name,
                      textAlign: TextAlign.center,
                      style: name,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      spelled ? listingInstalls(listing) : listing.installs,
                      textAlign: TextAlign.center,
                      style: count,
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  static final RegExp _lastSpace = RegExp(r' (?=\S+$)');

  static double _widthOf(String text, TextStyle style, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}

/// The same seven apps for a large text setting: the words stand beside the icon and have room.
class _Rows extends StatelessWidget {
  const _Rows({required this.columns});

  final int columns;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 24.0;
        final width = (box.maxWidth - gap * (columns - 1)) / columns - 0.01;
        return Wrap(
          spacing: gap,
          runSpacing: 16,
          children: <Widget>[
            for (final listing in playListings)
              SizedBox(
                width: width,
                child: _InstallLink(
                  listing: listing,
                  builder: (context, states) => Row(
                    children: <Widget>[
                      _LiveIcon(listing.icon, size: 60, states: states),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(listing.name, style: type.button),
                            Text(listingInstalls(listing), style: type.small),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _InstallLink extends StatelessWidget {
  const _InstallLink({required this.listing, required this.builder});

  final PlayListing listing;
  final PressableBuilder builder;

  @override
  Widget build(BuildContext context) => SiteLink(
    href: listing.url,
    semanticLabel:
        '${listing.name}, ${listingInstalls(listing)}. ${listing.note}. Opens Google Play.',
    focusRadius: 14,
    builder: builder,
  );
}

/// Answers like an icon on a phone: it comes up under the pointer or the focus, and it gets
/// smaller and darker under a finger.
class _LiveIcon extends StatelessWidget {
  const _LiveIcon(this.asset, {required this.size, required this.states});

  final String asset;
  final double size;
  final PressStates states;

  @override
  Widget build(BuildContext context) {
    final still = Motion.reduced(context);
    return AnimatedScale(
      scale: still ? 1 : (states.pressed ? 0.92 : (states.active ? 1.08 : 1)),
      duration: Motion.fast,
      curve: Motion.standard,
      child: Stack(
        children: <Widget>[
          AppIcon(asset, size: size),
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: states.pressed ? 0.28 : 0,
              duration: Motion.fast,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: SiteColors.ink,
                  borderRadius: AppIcon.cornersFor(size),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
