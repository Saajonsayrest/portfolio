import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';

import 'breakpoints.dart';
import 'motion.dart';
import 'shape.dart';
import 'tokens.dart';

/// A full block of one colour, the way an app fills its own screen.
///
/// Everything below it gets colours that can be read on [color]: `context.colors` and
/// `context.type` follow, so buttons, links and text need no special case. The top bar takes the
/// colour of the ground that is under it (see [GroundTracker]).
///
/// A new [color] blends in, and the words on it blend with it.
///
/// In the dark theme the block is the same room at night: the ground turns nearly black and [color]
/// becomes the light behind the phones (see [nightOf]).
class Ground extends StatefulWidget {
  const Ground({
    required this.color,
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.duration = const Duration(milliseconds: 420),
    this.lit = true,
    super.key,
  });

  final Color color;
  final Widget child;

  /// Whether [color] shines on the block at night. Without it the block is only dark.
  final bool lit;
  final BorderRadius borderRadius;
  final Duration duration;

  /// The colour words stand on when a ground of [color] is shown in the theme of [context].
  static Color shownOf(BuildContext context, Color color) =>
      isNight(context) ? nightOf(color).ground : color;

  /// Whether the page is in its dark theme. `context.colors.isDark` is not enough: it is also true
  /// on a deep ground of the light theme.
  static bool isNight(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  @override
  State<Ground> createState() => _GroundState();
}

class _GroundState extends State<Ground> {
  GroundTracker? _tracker;

  /// The colour under the words, for the top bar.
  late Color _shown;

  /// What is on the block, kept until [_shown] changes. A new object would start a new blend.
  SiteColors get _colours {
    if (_coloursFor != _shown) {
      _coloursFor = _shown;
      _made = SiteColors.on(_shown);
    }
    return _made!;
  }

  Color? _coloursFor;
  SiteColors? _made;

  /// Which theme the block was last drawn in, and whether that has just changed. The circle that
  /// brings a new theme shows it finished, so the block must not blend to it as well.
  bool? _night;
  bool _newTheme = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shown = Ground.shownOf(context, widget.color);
    final night = Ground.isNight(context);
    _newTheme = _night != null && _night != night;
    _night = night;
    final next = GroundScope.maybeOf(context);
    if (next != _tracker) {
      _tracker?._remove(this);
      _tracker = next;
      next?._add(this);
    }
  }

  @override
  void didUpdateWidget(Ground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color) {
      _shown = Ground.shownOf(context, widget.color);
      _tracker?.schedule();
    }
  }

  @override
  void dispose() {
    _tracker?._remove(this);
    super.dispose();
  }

  /// Top and bottom of this ground in the window, or null while it is not laid out.
  (double, double)? get _span {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) {
      return null;
    }
    final top = box.localToGlobal(Offset.zero).dy;
    return (top, top + box.size.height);
  }

  @override
  Widget build(BuildContext context) {
    final duration = _newTheme || Motion.reduced(context)
        ? Duration.zero
        : widget.duration;
    _newTheme = false;
    final night = Ground.isNight(context);
    return AnimatedContainer(
      duration: duration,
      curve: Motion.standard,
      width: double.infinity,
      clipBehavior: widget.borderRadius == BorderRadius.zero
          ? Clip.none
          : Clip.antiAlias,
      decoration: BoxDecoration(
        color: night && !widget.lit ? nightOf(widget.color).ground : null,
        gradient: night
            ? (widget.lit ? _glow(widget.color) : null)
            : groundLight(widget.color),
        borderRadius: widget.borderRadius,
      ),
      // A thin line of light around the block, because a shadow cannot be seen at night.
      foregroundDecoration: night
          ? BoxDecoration(
              borderRadius: widget.borderRadius,
              border: Border.all(color: const Color(0x14FFFFFF)),
            )
          : null,
      child: _BlendedColours(
        duration: duration,
        curve: Motion.standard,
        colours: _colours,
        // Its own layer: a frame that only changes the ground does not draw the words again.
        child: RepaintBoundary(child: widget.child),
      ),
    );
  }

  /// The light behind the phones, which stand at the right and reach past the lower edge.
  static RadialGradient _glow(Color color) {
    final night = nightOf(color);
    return RadialGradient(
      center: const Alignment(0.5, 0.9),
      radius: 1.15,
      colors: <Color>[
        night.glow,
        Color.lerp(night.glow, night.ground, 0.52)!,
        night.ground,
      ],
      stops: const <double>[0, 0.42, 1],
    );
  }
}

/// Gives everything on a [Ground] its [colours], and blends to new ones.
///
/// A new colour builds and draws every word and button of the block again. On each frame that is too
/// much for a phone while the page scrolls, so the words go in [_steps] small steps, which nobody
/// can see, and the ground under them stays as smooth as the screen.
class _BlendedColours extends ImplicitlyAnimatedWidget {
  const _BlendedColours({
    required this.colours,
    required super.duration,
    required super.curve,
    required this.child,
  });

  final SiteColors colours;
  final Widget child;

  /// Fewer on a touch screen: a phone has the least time for it, and the finger is moving the page.
  static int get _steps => switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => 4,
    _ => 8,
  };

  @override
  AnimatedWidgetBaseState<_BlendedColours> createState() =>
      _BlendedColoursState();
}

class _BlendedColoursState extends AnimatedWidgetBaseState<_BlendedColours> {
  _ColoursTween? _colours;
  ThemeData? _around;
  ThemeData? _theme;
  SiteColors? _given;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _colours = visitor(
      _colours,
      widget.colours,
      (dynamic value) => _ColoursTween(begin: value as SiteColors),
    ) as _ColoursTween?;
  }

  @override
  Widget build(BuildContext context) {
    final steps = _BlendedColours._steps;
    final step = (animation.value * steps).round() / steps;
    final colours = _colours!.transform(step);
    final around = Theme.of(context);
    // The same object as before says that nothing below has to be built.
    if (_theme == null || around != _around || colours != _given) {
      _around = around;
      _given = colours;
      _theme = around.copyWith(extensions: <ThemeExtension<dynamic>>[colours]);
    }
    return Theme(data: _theme!, child: widget.child);
  }
}

class _ColoursTween extends Tween<SiteColors> {
  _ColoursTween({super.begin});

  double? _at;
  SiteColors? _from;
  SiteColors? _to;
  SiteColors? _mixed;

  // Mixed once for each step and not on every frame.
  @override
  SiteColors transform(double t) {
    if (_mixed == null ||
        t != _at ||
        !identical(begin, _from) ||
        !identical(end, _to)) {
      _at = t;
      _from = begin;
      _to = end;
      _mixed = lerp(t);
    }
    return _mixed!;
  }

  @override
  SiteColors lerp(double t) =>
      t <= 0 ? begin! : (t >= 1 ? end! : begin!.lerp(end, t));
}

/// What a block of [color] is made of in the dark theme: a ground that is nearly black, and the
/// light of the app's own colour that shines on it from behind the phones. White words can be read
/// on both, so it does not matter how far the light reaches.
({Color ground, Color glow}) nightOf(Color color) {
  final hsl = HSLColor.fromColor(color);
  // A grey app such as NCash stays grey.
  final grey = hsl.saturation < 0.08;
  final ground = hsl
      .withSaturation(grey ? 0 : 0.52)
      .withLightness(0.075)
      .toColor();
  // A lamp in a dark room and not a neon sign: the words on it keep more than 6 to 1, and a purple,
  // which the eye measures as dark, does not shine brighter than the others.
  final strength = grey ? 0.0 : math.min(0.76, hsl.saturation + 0.1);
  var glow = hsl.withSaturation(strength).withLightness(0.5);
  while (1.05 / (glow.toColor().computeLuminance() + 0.05) < 6.2 ||
      glow.lightness * (1 + strength) > 0.74) {
    glow = glow.withLightness(glow.lightness - 0.01);
  }
  return (ground: ground, glow: glow.toColor());
}

/// Soft light over a ground, in the ground's own hue. It starts as the plain colour at the top left,
/// then a deep ground gets a little deeper and a bright one a little brighter. So the words on it
/// only ever gain contrast.
LinearGradient groundLight(Color color) {
  final deep = SiteColors.on(color).isDark;
  final end = deep
      ? Color.lerp(color, const Color(0xFF020C16), 0.26)!
      : Color.lerp(color, const Color(0xFFFFFFFF), 0.42)!;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[color, end],
  );
}

/// A [Ground] as a block of the page: round on all four corners, with a thin strip of paper around
/// it. This is the shape of every large block of colour on the site.
class GroundBlock extends StatelessWidget {
  const GroundBlock({
    required this.color,
    required this.child,
    this.shadow = false,
    this.topGap = true,
    this.duration = const Duration(milliseconds: 420),
    super.key,
  });

  final Color color;
  final Widget child;

  /// How long a new [color] takes.
  final Duration duration;

  /// For a block that slides over another one.
  final bool shadow;

  /// Leaves the strip of paper above the block too. Off when the block before it already has one
  /// below.
  final bool topGap;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final inset = blockInset(layout);
    final corners = BorderRadius.circular(Corners.block(layout));
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, topGap ? inset : 0, inset, inset),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: corners,
          boxShadow: shadow ? Shadows.lifted(color) : null,
        ),
        child: Ground(
          color: color,
          borderRadius: corners,
          duration: duration,
          child: child,
        ),
      ),
    );
  }
}

/// Knows which [Ground] is under the top bar right now. The shell owns one, asks it to look again
/// when the page scrolls or changes, and paints the bar in [value]. Null means the plain page.
class GroundTracker extends ValueNotifier<Color?> {
  GroundTracker() : super(null);

  /// How far down the window the bar looks for its ground.
  double line = 32;

  final List<_GroundState> _grounds = <_GroundState>[];
  bool _waiting = false;
  bool _gone = false;

  void _add(_GroundState ground) {
    _grounds.add(ground);
    schedule();
  }

  void _remove(_GroundState ground) {
    _grounds.remove(ground);
    schedule();
  }

  /// Looks again after the next frame, when everything stands where it will be painted.
  void schedule() {
    if (_waiting || _gone) {
      return;
    }
    _waiting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _waiting = false;
      if (!_gone) {
        look();
      }
    });
  }

  void look() {
    Color? found;
    for (final ground in _grounds) {
      if (!ground.mounted) {
        continue;
      }
      final span = ground._span;
      // A later section is painted over an earlier one, so the last match is the one on top.
      if (span != null && span.$1 <= line && span.$2 > line) {
        found = ground._shown;
      }
    }
    value = found;
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }
}

/// Hands the shell's [GroundTracker] to every [Ground] below it.
class GroundScope extends InheritedWidget {
  const GroundScope({required this.tracker, required super.child, super.key});

  final GroundTracker tracker;

  static GroundTracker? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GroundScope>()?.tracker;

  @override
  bool updateShouldNotify(GroundScope oldWidget) =>
      oldWidget.tracker != tracker;
}
