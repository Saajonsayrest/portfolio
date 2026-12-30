import 'dart:math' as math;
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
import '../widgets/glass_drop.dart';
import '../widgets/icons.dart';
import '../widgets/pressable.dart';
import '../widgets/site_link.dart';
import '../widgets/site_mark.dart';
import 'bars.dart';
import 'marked_row.dart';
import 'theme_toggle.dart';

/// The top bar: three floating pieces of glass. The name on the left, the pages and the main button
/// in the middle, the tools on the right.
///
/// The glass has the colour of the [ground] under it, and the words the colours that can be read on
/// that ground. In a small window only the name and the theme switch stay here, and the pages are
/// in the bar at the bottom.
class TopBar extends StatelessWidget {
  const TopBar({
    required this.location,
    required this.ground,
    this.blend = kBarBlend,
    this.progress,
    this.onSearch,
    this.onFollow,
    super.key,
  });

  final String location;

  /// How far down the page the visitor is, 0 to 1. The border around the name shows it.
  final ValueNotifier<double>? progress;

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
    final layout = context.layout;
    final duration = Motion.reduced(context) ? Duration.zero : blend;
    // A small window has no room for the search button. The keys still open the search.
    final search = places.pagesInTopBar && layout.isWide ? onSearch : null;

    // The same whole number of pixels on both sides. On half a pixel the mark, the name and the line
    // around them would all be soft.
    final side = ((layout.width - layout.contentWidth) / 2).ceilToDouble();

    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: layout.width - side * 2),
        child: XrayLabel(
          entry: Xray.topBar,
          child: BarGlass(
            ground: ground,
            blend: duration,
            pieces: true,
            child: SizedBox(
              height: places.topHeight,
              child: CustomMultiChildLayout(
                delegate: _InThree(),
                children: <Widget>[
                  LayoutId(
                    id: _Piece.name,
                    child: BarPiece(
                      progress: progress,
                      child: Wordmark(
                        height: places.topHeight,
                        folded: _folds(context, places),
                        onFollow: onFollow,
                      ),
                    ),
                  ),
                  if (places.pagesInTopBar)
                    LayoutId(
                      id: _Piece.pages,
                      child: BarPiece(
                        child: _Pages(
                          location: location,
                          places: places,
                          start: startAddress(context, ground),
                          onFollow: onFollow,
                        ),
                      ),
                    ),
                  LayoutId(
                    id: _Piece.tools,
                    child: BarPiece(
                      child: _Tools(height: places.topHeight, onSearch: search),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Whether only the mark stays of the name, because the pieces would not fit beside each other.
  static bool _folds(BuildContext context, BarPlaces places) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return places.pagesInTopBar &&
        context.layout.contentWidth / math.max(1, scale) < 620;
  }
}

enum _Piece { name, pages, tools }

/// The name at the left end, the tools at the right end, and the pages in the middle of the window
/// as far as the other two leave them the room.
class _InThree extends MultiChildLayoutDelegate {
  static const double _gap = 8;

  @override
  void performLayout(Size size) {
    BoxConstraints upTo(double width) => BoxConstraints(
      maxWidth: math.max(0, width),
      minHeight: size.height,
      maxHeight: size.height,
    );
    final tools = layoutChild(_Piece.tools, upTo(size.width)).width;
    positionChild(_Piece.tools, Offset(size.width - tools, 0));
    final name = layoutChild(
      _Piece.name,
      upTo(size.width - tools - _gap),
    ).width;
    positionChild(_Piece.name, Offset.zero);
    if (hasChild(_Piece.pages)) {
      final first = name + _gap;
      final last = size.width - tools - _gap;
      final pages = layoutChild(_Piece.pages, upTo(last - first)).width;
      positionChild(
        _Piece.pages,
        Offset(((size.width - pages) / 2).clamp(first, last - pages), 0),
      );
    }
  }

  @override
  bool shouldRelayout(_InThree old) => false;
}

/// His name, without the mark (Sajon, 2026-12-30). Links to Home.
class Wordmark extends StatelessWidget {
  const Wordmark({
    required this.height,
    this.folded = false,
    this.onFollow,
    super.key,
  });

  final double height;

  /// Only the mark, in a round piece.
  final bool folded;
  final ValueChanged<String>? onFollow;

  /// A name mark, not text to read. It grows a little and then leaves the room to the links.
  static const double mostScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.text;
    return SiteLink(
      href: '/',
      onFollow: () => onFollow?.call('/'),
      semanticLabel: '${site.name}, home',
      focusRadius: height / 2,
      builder: (context, states) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: mostScale,
        child: PressMotion(
          states: states,
          lift: 0,
          sink: 0.96,
          child: folded
              ? SizedBox.square(
                  dimension: height,
                  child: Center(child: _lively(states, SiteMark(color: color))),
                )
              : SizedBox(
                  height: height,
                  child: Padding(
                    // The drop lies inside the line that shows the scroll.
                    padding: const EdgeInsets.all(4),
                    child: GlassHover(
                      on: states.active || states.pressed,
                      drop: GlassDrop.on(context.colors),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Center(
                          widthFactor: 1,
                          child: _lively(
                            states,
                            Text(
                              ShellCopy.name,
                              maxLines: 1,
                              softWrap: false,
                              style: displayStyle(
                                size: 22,
                                weight: 720,
                                height: 1.2,
                                color: color,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Under the pointer the name grows a little.
Widget _lively(PressStates states, Widget name) =>
    PressMotion(states: states, lift: 0, sink: 1, swell: 1.08, child: name);

/// The pages and the main button. As wide as its content and no wider.
///
/// A drop of light goes to the page that the mouse is on, from wherever it is. Without a mouse it lies
/// quietly under the page that is open.
class _Pages extends StatefulWidget {
  const _Pages({
    required this.location,
    required this.places,
    required this.start,
    required this.onFollow,
  });

  final String location;
  final BarPlaces places;

  /// The address of the main button.
  final String start;
  final ValueChanged<String>? onFollow;

  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState extends State<_Pages> {
  /// The page the mouse is on.
  int? _over;

  void _enter(int page) => setState(() => _over = page);

  void _leave(int page) {
    if (_over == page) {
      setState(() => _over = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final _Pages(:location, :places, :start, :onFollow) = widget;
    final c = context.colors;
    final wide = context.layout.isWide;
    final linkPadding = wide ? 18.0 : (places.tight ? 9.0 : 11.0);
    final markerHeight = places.topHeight - 12;
    final active = mainNav.indexWhere(
      (item) => isInSection(location, item.path),
    );
    // The button stands as far from the end of the pill as from its top and bottom.
    final end = (places.topHeight - 44) / 2;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const SizedBox(width: 6),
        Semantics(
          container: true,
          explicitChildNodes: true,
          role: SemanticsRole.navigation,
          label: ShellCopy.pages,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: _over == null ? 0 : 1),
            duration: Motion.reduced(context) ? Duration.zero : Motion.fast,
            builder: (context, lift, _) => MarkedRow(
              selected: _over ?? (active < 0 ? null : active),
              move: GlassDrop.spring,
              color: quietFill(c),
              lift: lift,
              markerHeight: markerHeight,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (final (i, item) in mainNav.indexed)
                  MouseRegion(
                    opaque: false,
                    onEnter: (_) => _enter(i),
                    onExit: (_) => _leave(i),
                    child: _NavLink(
                      item: item,
                      active: isInSection(location, item.path),
                      padding: linkPadding,
                      height: markerHeight,
                      onFollow: onFollow,
                    ),
                  ),
                // The button is one more place of the same drop, so the glass flows from the
                // last page to it and back, and frames it.
                MouseRegion(
                  opaque: false,
                  onEnter: (_) => _enter(mainNav.length),
                  onExit: (_) => _leave(mainNav.length),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: PrimaryButton(
                      label: wide ? ShellCopy.start : ShellCopy.startShort,
                      semanticLabel: wide ? null : ShellCopy.start,
                      href: start,
                      onFollow: () => onFollow?.call(contactPath),
                      small: true,
                      rises: false,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: math.max(0, end - 3)),
      ],
    );
  }
}

/// The theme switch, with the search button before it on a wide window with a keyboard.
///
/// The drop of glass goes from one to the other with the mouse.
class _Tools extends StatefulWidget {
  const _Tools({required this.height, required this.onSearch});

  final double height;
  final VoidCallback? onSearch;

  @override
  State<_Tools> createState() => _ToolsState();
}

class _ToolsState extends State<_Tools> {
  int? _over;

  @override
  Widget build(BuildContext context) {
    final height = widget.height;
    final search = widget.onSearch;
    final buttons = <Widget>[
      if (search != null)
        RoundButton(
          onPressed: search,
          semanticLabel: PaletteCopy.shortcutHint,
          icon: (color) => SiteIcon(
            SiteIconKind.search,
            size: 22,
            strokeWidth: 2.2,
            color: color,
          ),
        ),
      const ThemeToggle(),
    ];
    final over = _over;
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: SlidingDrop(
            to: over == null || over >= buttons.length
                ? null
                : Rect.fromLTWH(over * height, 0, height, height).deflate(3),
            drop: GlassDrop.on(context.colors),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final (i, button) in buttons.indexed)
              MouseRegion(
                opaque: false,
                onEnter: (_) => setState(() => _over = i),
                onExit: (_) {
                  if (_over == i) {
                    setState(() => _over = null);
                  }
                },
                child: SizedBox(
                  width: height,
                  height: height,
                  child: Center(child: button),
                ),
              ),
          ],
        ),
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
        return Semantics(
          selected: active,
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: Center(
              widthFactor: 1,
              child: PressMotion(
                states: states,
                lift: 0,
                sink: 0.94,
                // The drop is a lens, so the word in it is a little larger.
                swell: 1.1,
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
