import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../content/copy.dart';
import '../content/routes.dart';
import '../design/breakpoints.dart';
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

/// The bar at the bottom of a phone: the four pages under the thumb, and "Start" as the main action.
/// A floating pill of glass. The marker slides to the page that opens.
///
/// The shell shows it only when the pages do not fit in the top bar (see [BarPlaces]).
class BottomBar extends StatelessWidget {
  const BottomBar({
    required this.location,
    this.ground,
    this.blend = kBarBlend,
    this.onFollow,
    super.key,
  });

  final String location;

  /// The colour of the block under the bar. Null on the plain page.
  final Color? ground;

  /// How long a new [ground] takes to blend in.
  final Duration blend;

  /// Called with the address of a link in the bar when it is followed.
  final ValueChanged<String>? onFollow;

  /// The bar gets no wider than this, so the pages stay together on a small tablet.
  static const double maxWidth = 480;

  static const Map<String, SiteIconKind> _icons = <String, SiteIconKind>{
    '/work/': SiteIconKind.work,
    '/services/': SiteIconKind.services,
    '/about/': SiteIconKind.about,
    '/cv/': SiteIconKind.cv,
  };

  @override
  Widget build(BuildContext context) {
    final places = BarPlaces.of(context);
    final layout = context.layout;
    final flat = layout.isShort;
    final side = layout.width < 360 ? 8.0 : 16.0;
    final width = math.min(layout.width - side * 2, flat ? 560.0 : maxWidth);

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: XrayLabel(
        entry: Xray.bottomBar,
        child: SizedBox(
          width: width,
          height: places.bottomHeight,
          child: BarGlass(
            ground: ground,
            blend: blend,
            child: MediaQuery.withClampedTextScaling(
              // The labels grow with the visitor's text size as far as five places in one row
              // allow. The footer has the same links in full size.
              maxScaleFactor: math.max(1, width / (flat ? 420 : 290)),
              child: _Places(
                location: location,
                start: startAddress(context, ground),
                height: places.bottomHeight,
                flat: flat,
                onFollow: onFollow,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The four pages and "Start".
class _Places extends StatelessWidget {
  const _Places({
    required this.location,
    required this.start,
    required this.height,
    required this.flat,
    required this.onFollow,
  });

  final String location;

  /// The address of the main button.
  final String start;

  /// The height of the bar.
  final double height;
  final bool flat;
  final ValueChanged<String>? onFollow;

  @override
  Widget build(BuildContext context) {
    final inner = height - 12;
    final active = mainNav.indexWhere(
      (item) => isInSection(location, item.path),
    );
    return Row(
      children: <Widget>[
        const SizedBox(width: 6),
        Expanded(
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            role: SemanticsRole.navigation,
            label: ShellCopy.pages,
            child: MarkedRow(
              selected: active < 0 ? null : active,
              color: quietFill(context.colors),
              markerHeight: inner,
              // A finger that slides over the pages takes the marker with it.
              onPick: (index) {
                final path = mainNav[index].path;
                onFollow?.call(path);
                GoRouter.of(context).go(path);
              },
              children: <Widget>[
                for (final item in mainNav)
                  Expanded(
                    // The long label gets a little more, so its marker has round ends with air in
                    // them on the smallest phone too.
                    flex: item.label.length > 6 ? 5 : 4,
                    child: _Tab(
                      item: item,
                      icon: BottomBar._icons[item.path]!,
                      active: isInSection(location, item.path),
                      flat: flat,
                      height: inner,
                      onFollow: onFollow,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        PrimaryButton(
          label: ShellCopy.startShort,
          semanticLabel: ShellCopy.start,
          href: start,
          onFollow: () => onFollow?.call(contactPath),
          small: true,
          rises: false,
        ),
        // The button stands as far from the end of the pill as from its top and bottom.
        SizedBox(width: (height - 44) / 2),
      ],
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.item,
    required this.icon,
    required this.active,
    required this.flat,
    required this.height,
    required this.onFollow,
  });

  final NavItem item;
  final SiteIconKind icon;
  final bool active;

  /// The icon stands beside the label instead of above it, for a window with little height.
  final bool flat;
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
        // The open page stands on the solid marker, where the accent can be read. The others stand
        // on glass and keep the colour of the words.
        final color = active ? c.accent : c.text;
        final picture = SiteIcon(
          icon,
          size: flat ? 19 : 22,
          strokeWidth: 2,
          color: color,
          filled: active,
        );
        final label = Text(
          item.label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.visible,
          style: context.type.label.copyWith(
            fontSize: flat ? 14 : 12,
            height: 1.2,
            color: color,
            fontVariations: <FontVariation>[
              FontVariation('wght', active ? 700 : 600),
            ],
          ),
        );
        return Semantics(
          selected: active,
          child: SizedBox(
            width: double.infinity,
            height: height,
            child: PressMotion(
              states: states,
              lift: active ? 0 : 1,
              sink: 0.9,
              child: flat
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        picture,
                        const SizedBox(width: 6),
                        label,
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        picture,
                        const SizedBox(height: 2),
                        label,
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
