import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../content/copy.dart';
import '../content/routes.dart';
import '../content/site.dart';
import '../design/breakpoints.dart';
import '../design/motion.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import '../showcase/xray.dart';
import '../showcase/xray_labels.dart';
import '../widgets/buttons.dart';
import '../widgets/icons.dart';
import '../widgets/pressable.dart';
import '../widgets/site_link.dart';
import 'bars.dart';
import 'marked_row.dart';
import 'theme_toggle.dart';

/// The top bar: a floating pill of glass with the name, the pages, and the main button.
///
/// The glass has the colour of the [ground] under it, and the words the colours that can be read on
/// that ground. In a small window only the name and the theme switch stay here, and the pages are
/// in the bar at the bottom.
class TopBar extends StatelessWidget {
  const TopBar({
    required this.location,
    required this.ground,
    this.blend = kBarBlend,
    this.onSearch,
    this.onFollow,
    super.key,
  });

  final String location;

  /// The colour of the block under the bar. Null on the plain page.
  final Color? ground;

  /// How long a new [ground] takes to blend in.
  final Duration blend;

  /// Opens the command palette. Null hides the search button (touch screens, or the palette
  /// switched off).
  final VoidCallback? onSearch;

  /// Called with the address of a link in the bar when it is followed.
  final ValueChanged<String>? onFollow;

  @override
  Widget build(BuildContext context) {
    final places = BarPlaces.of(context);
    final duration = Motion.reduced(context) ? Duration.zero : blend;

    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: context.layout.contentWidth),
        child: XrayLabel(
          entry: Xray.topBar,
          child: BarGlass(
            ground: ground,
            blend: duration,
            child: SizedBox(
              height: places.topHeight,
              child: places.pagesInTopBar
                  ? _FullRow(
                      location: location,
                      places: places,
                      onSearch: onSearch,
                      onFollow: onFollow,
                    )
                  : _ShortRow(onFollow: onFollow),
            ),
          ),
        ),
      ),
    );
  }
}

/// His face in a circle and his first name. Links to Home.
class Wordmark extends StatelessWidget {
  const Wordmark({this.onFollow, super.key});

  final ValueChanged<String>? onFollow;

  @override
  Widget build(BuildContext context) {
    return SiteLink(
      href: '/',
      onFollow: () => onFollow?.call('/'),
      semanticLabel: '${site.name}, home',
      focusRadius: 16,
      builder: (context, states) => MediaQuery.withClampedTextScaling(
        // A name mark, not text to read. It grows a little and then leaves the room to the links.
        maxScaleFactor: 1.3,
        child: PressMotion(
          states: states,
          lift: 0,
          // The name is the logo. It grows a little under the pointer or the focus ring.
          child: AnimatedScale(
            scale: states.active && !Motion.reduced(context) ? 1.05 : 1,
            duration: Motion.fast,
            curve: Motion.standard,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                'Sajon',
                style: displayStyle(
                  size: 27,
                  stretch: 128,
                  weight: 820,
                  height: 1.2,
                  color: context.colors.isDark
                      ? context.colors.text
                      : SiteColors.popInk,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The name, the pages, and the tools. As wide as its content and no wider.
class _FullRow extends StatelessWidget {
  const _FullRow({
    required this.location,
    required this.places,
    required this.onSearch,
    required this.onFollow,
  });

  final String location;
  final BarPlaces places;
  final VoidCallback? onSearch;
  final ValueChanged<String>? onFollow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final layout = context.layout;
    final wide = layout.isWide;
    final gap = wide
        ? 28.0
        : (places.tight ? 6.0 : (layout.width < 800 ? 10.0 : 20.0));
    final linkPadding = wide ? 18.0 : (places.tight ? 9.0 : 12.0);
    final markerHeight = places.topHeight - 12;
    final active = mainNav.indexWhere(
      (item) => isInSection(location, item.path),
    );
    // The button stands as far from the end of the pill as from its top and bottom.
    final end = (places.topHeight - 44) / 2;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const SizedBox(width: 10),
        Wordmark(onFollow: onFollow),
        SizedBox(width: gap),
        Semantics(
          container: true,
          explicitChildNodes: true,
          role: SemanticsRole.navigation,
          label: ShellCopy.pages,
          child: MarkedRow(
            selected: active < 0 ? null : active,
            color: quietFill(c),
            markerHeight: markerHeight,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final item in mainNav)
                _NavLink(
                  item: item,
                  active: isInSection(location, item.path),
                  padding: linkPadding,
                  height: markerHeight,
                  onFollow: onFollow,
                ),
            ],
          ),
        ),
        SizedBox(width: gap),
        // A small window has no room for it. The keys still open the search.
        if (onSearch != null && !places.tight)
          RoundButton(
            onPressed: onSearch!,
            semanticLabel: PaletteCopy.shortcutHint,
            child: const SiteIcon(
              SiteIconKind.search,
              size: 22,
              strokeWidth: 2.2,
            ),
          ),
        const ThemeToggle(),
        SizedBox(width: places.tight ? 4 : 8),
        PrimaryButton(
          label: places.tight ? ShellCopy.startShort : ShellCopy.start,
          semanticLabel: places.tight ? ShellCopy.start : null,
          href: contactPath,
          onFollow: () => onFollow?.call(contactPath),
          small: true,
        ),
        SizedBox(width: end),
      ],
    );
  }
}

/// The name and the theme switch, one at each end.
class _ShortRow extends StatelessWidget {
  const _ShortRow({required this.onFollow});

  final ValueChanged<String>? onFollow;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const SizedBox(width: 8),
        Wordmark(onFollow: onFollow),
        const Spacer(),
        const ThemeToggle(),
        const SizedBox(width: 3),
      ],
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({
    required this.item,
    required this.active,
    required this.padding,
    required this.height,
    required this.onFollow,
  });

  final NavItem item;

  /// This is the section the visitor is in.
  final bool active;
  final double padding;
  final double height;
  final ValueChanged<String>? onFollow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SiteLink(
      href: item.path,
      onFollow: () => onFollow?.call(item.path),
      focusRadius: height / 2,
      builder: (context, states) {
        final fill = quietFill(c, active: true);
        return Semantics(
          selected: active,
          child: AnimatedContainer(
            duration: Motion.fast,
            curve: Motion.standard,
            height: height,
            padding: EdgeInsets.symmetric(horizontal: padding),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(height / 2),
              // The marker of the open page is painted by the row. This is the pointer's own mark.
              color: states.hovered && !active
                  ? fill.withValues(alpha: 0.6)
                  : fill.withValues(alpha: 0),
            ),
            child: Center(
              widthFactor: 1,
              child: PressMotion(
                states: states,
                lift: 0,
                sink: 0.94,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: context.type.button.copyWith(
                    color: c.text,
                    // The same weight for all, so no link moves when the page changes.
                    fontVariations: const <FontVariation>[
                      FontVariation('wght', 620),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
