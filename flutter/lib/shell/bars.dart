import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../content/profile.dart';
import '../content/routes.dart';
import '../design/breakpoints.dart';
import '../design/glass_tone.dart';
import '../design/ground.dart';
import '../design/motion.dart';
import '../design/project_colour.dart';
import '../design/shape.dart';
import '../design/tokens.dart';
import '../widgets/glass.dart';
import 'rim_light.dart';

/// Where the two floating bars stand in this window. The top bar stays inside
/// `SiteLayout.topBarClearance` and the bottom bar inside `SiteLayout.bottomBarHeight` + 16, which
/// is the room the pages leave for them.
@immutable
class BarPlaces {
  const BarPlaces._({
    required this.pagesInTopBar,
    required this.tight,
    required this.topGap,
    required this.topHeight,
    required this.bottomGap,
    required this.bottomHeight,
  });

  factory BarPlaces.of(BuildContext context) {
    final layout = context.layout;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final room = layout.width / math.max(1, scale);
    // On a phone on its side two bars would take a third of the screen. The links still fit in the
    // top bar there, with less air between them.
    final tight = !layout.pagesOnTop && layout.isShort && room >= 560;
    final pagesInTopBar = layout.pagesOnTop || tight;
    final hasBottomBar =
        !pagesInTopBar && MediaQuery.viewInsetsOf(context).bottom == 0;
    final safe = MediaQuery.viewPaddingOf(context).bottom;
    return BarPlaces._(
      pagesInTopBar: pagesInTopBar,
      tight: tight,
      // Inside the first block of a page, so the pill never stands across the block's own edge.
      topGap: layout.isShort
          ? math.min(blockInset(layout) + 4, 16)
          : blockInset(layout) + 8,
      topHeight: layout.isShort ? 48 : (layout.isWide ? 56 : 52),
      // A phone without a home button has room of its own under the bar already.
      bottomGap: math.max(layout.isShort ? 6 : 10, safe - 6),
      bottomHeight: hasBottomBar ? (layout.isShort ? 48 : 62) : 0,
    );
  }

  /// The four pages are links in the top bar. Otherwise they are in the bar at the bottom.
  final bool pagesInTopBar;

  /// The pages are in the top bar of a small window, so everything stands closer.
  final bool tight;

  /// From the window's edge to the bar.
  final double topGap;
  final double topHeight;
  final double bottomGap;

  /// Zero when there is no bar at the bottom: the pages are on top, or the on-screen keyboard is
  /// open and needs the room.
  final double bottomHeight;

  /// How much of the window each bar takes, from the window's edge to the far side of the bar.
  double get topEdge => topGap + topHeight;
  double get bottomEdge => bottomHeight == 0 ? 0 : bottomGap + bottomHeight;
}

/// How long a bar takes to go from one ground to the next.
const Duration kBarBlend = Duration(milliseconds: 200);

/// Whether [ground] is the plain page and not a block of colour.
bool isPlainGround(SiteColors page, Color? ground) =>
    ground == null || ground == page.bg;

/// The pane of a bar: one pill of glass in the colour of the [ground] under it. Everything on it
/// gets the colours that can be read on that ground, white words on a deep one and ink words on a
/// bright one. On the plain page it has the colour of [Glass.onPage], so the pill can be told from the
/// paper.
///
/// A new ground blends in over [blend]. At any other time the pane never rebuilds.
class BarGlass extends StatelessWidget {
  const BarGlass({
    required this.ground,
    required this.blend,
    required this.child,
    this.pieces = false,
    super.key,
  });

  final Color? ground;
  final Duration blend;

  /// The glass is in pieces, see [Glass.pieces]. Each [BarPiece] has a rim light of its own.
  final bool pieces;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final page = context.colors;
    final plain = isPlainGround(page, ground);
    final colours = plain ? Glass.onPage(page) : SiteColors.on(ground!);
    final glass = _BlendedGlass(
      look: _Look(
        colours,
        plain
            ? Glass.toneOnPage(page)
            : GlassTone.of(colours.bg, <Color>[colours.text]),
      ),
      duration: Motion.reduced(context) ? Duration.zero : blend,
      pieces: pieces,
      child: child,
    );
    return pieces ? glass : RimLight(child: glass);
  }
}

/// One piece of a bar whose glass is in [BarGlass.pieces].
class BarPiece extends StatelessWidget {
  const BarPiece({required this.child, this.progress, super.key});

  /// See [RimLight.progress].
  final ValueNotifier<double>? progress;
  final Widget child;

  @override
  Widget build(BuildContext context) => RimLight(
    progress: progress,
    child: GlassPiece(child: child),
  );
}

/// The address behind "Start". Over the block of a project the form opens with that kind of app
/// already chosen, because that is what the visitor is looking at.
String startAddress(BuildContext context, Color? ground) {
  if (ground != null) {
    for (final project in projects) {
      if (Ground.shownOf(context, projectGround(project)) == ground) {
        return '$contactPath?type=${project.briefType}';
      }
    }
  }
  return contactPath;
}

/// The colours of a bar and its glass.
@immutable
class _Look {
  const _Look(this.colours, this.tone);

  final SiteColors colours;
  final GlassTone tone;

  // The other colours all follow from these three.
  @override
  bool operator ==(Object other) =>
      other is _Look &&
      other.colours.bg == colours.bg &&
      other.colours.text == colours.text &&
      other.colours.accent == colours.accent;

  @override
  int get hashCode => Object.hash(colours.bg, colours.text, colours.accent);
}

class _LookTween extends Tween<_Look> {
  _LookTween({super.begin});

  @override
  _Look lerp(double t) => _Look(
    begin!.colours.lerp(end!.colours, t),
    GlassTone.lerp(begin!.tone, end!.tone, t),
  );
}

/// Only the site's own colours are blended. An AnimatedTheme would blend all of Material on every
/// frame, while the page is scrolling.
class _BlendedGlass extends ImplicitlyAnimatedWidget {
  const _BlendedGlass({
    required this.look,
    required super.duration,
    required this.pieces,
    required this.child,
  });

  final _Look look;
  final bool pieces;
  final Widget child;

  @override
  AnimatedWidgetBaseState<_BlendedGlass> createState() => _BlendedGlassState();
}

/// The glass changes on every frame, because that costs nothing but its own colour. The words change
/// in two steps: each step builds and draws all of them again, and this happens while a finger moves
/// the page.
class _BlendedGlassState extends AnimatedWidgetBaseState<_BlendedGlass> {
  _LookTween? _look;
  ThemeData? _around;
  ThemeData? _theme;
  SiteColors? _words;
  (double, _Look?, _Look?)? _step;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _look = visitor(
      _look,
      widget.look,
      (dynamic value) => _LookTween(begin: value as _Look),
    ) as _LookTween?;
  }

  @override
  Widget build(BuildContext context) {
    final look = _look!.evaluate(animation);
    final around = Theme.of(context);
    final step = ((animation.value * 2).round() / 2, _look!.begin, _look!.end);
    if (step != _step) {
      _step = step;
      final words = step.$1 >= 1
          ? _look!.end!.colours
          : _look!.transform(step.$1).colours;
      if (!identical(words, _words)) {
        _words = words;
        _theme = null;
      }
    }
    if (_theme == null || around != _around) {
      _around = around;
      _theme = around.copyWith(extensions: <ThemeExtension<dynamic>>[_words!]);
    }
    return Theme(
      data: _theme!,
      child: Glass(
        tint: look.colours.bg,
        tone: look.tone,
        // Clear: the page behind a bar is soft and can still be seen.
        cut: const GlassCut(soft: 4),
        pieces: widget.pieces,
        child: widget.child,
      ),
    );
  }
}

/// The ground tracker of the shell. Its value is the ground under the top bar, and it adds the
/// ground under the bottom bar ([foot]) and the one at the very top of the window ([edge], for the
/// browser's own bar).
///
/// Between two blocks there is a thin strip of paper. A bar must not blink to paper there, so a
/// strip inside a bar counts as the block below it.
class BarGround extends GroundTracker {
  /// The first and the last line of the window that the top bar covers.
  double top = 16;
  double bottom = 68;

  /// The same for the bottom bar. Null when there is none.
  (double, double)? footSpan;

  /// The ground under the bottom bar. Null is the plain page.
  final ValueNotifier<Color?> foot = ValueNotifier<Color?>(null);

  /// The ground at the very top of the window. Null is the plain page.
  final ValueNotifier<Color?> edge = ValueNotifier<Color?>(null);

  /// True once the page has been looked at, so the first colour does not have to blend in.
  bool hasLooked = false;

  bool _probing = false;
  Color? _probed;

  @override
  set value(Color? next) {
    if (_probing) {
      _probed = next;
    } else {
      super.value = next;
    }
  }

  Color? _groundAt(double y) {
    line = y;
    super.look();
    return _probed;
  }

  Color? _groundUnder(double from, double to) {
    final found = _groundAt((from + to) / 2);
    return found == null && _groundAt(from) != null ? _groundAt(to) : found;
  }

  @override
  void look() {
    _probing = true;
    final atEdge = _groundAt(0.5);
    final underTop = _groundUnder(top, bottom);
    final span = footSpan;
    final underFoot = span == null ? null : _groundUnder(span.$1, span.$2);
    _probing = false;
    value = underTop;
    foot.value = underFoot;
    edge.value = atEdge;
    hasLooked = true;
  }

  @override
  void dispose() {
    foot.dispose();
    edge.dispose();
    super.dispose();
  }
}
