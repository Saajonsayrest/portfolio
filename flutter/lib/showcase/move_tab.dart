import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../content/copy.dart';
import '../design/motion.dart';
import '../design/shape.dart';
import 'studio_app.dart';
import 'studio_clock.dart';
import 'studio_glyph.dart';
import 'studio_style.dart';
import 'studio_widgets.dart';

/// Move: one app, React Native on the left and Flutter on the right, with a handle between the two.
/// Everything stands in the same place on both sides and the picture runs through, because that is
/// what the users of an app should notice of such a move: nothing.
///
/// Mirrors the two full moves on WiPray and Classic Tech.
class MoveTab extends StatefulWidget {
  const MoveTab({required this.active, required this.free, super.key});

  /// Whether this is the scene on the screen.
  final bool active;

  /// The space the camera and other things take from the screen.
  final EdgeInsets free;

  @override
  State<MoveTab> createState() => _MoveTabState();
}

class _MoveTabState extends State<MoveTab> with TickerProviderStateMixin {
  /// Where the handle stands, 0 at the left edge and 1 at the right one.
  late final AnimationController _seam = AnimationController.unbounded(
    vsync: this,
    value: 0.5,
  );

  /// Moves the handle once by itself, so it is clear that it can be moved.
  late final AnimationController _hint = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  )..addListener(() => _seam.value = _hintPath.evaluate(_hint));
  static final Animatable<double> _hintPath = TweenSequence<double>(
    <TweenSequenceItem<double>>[
      TweenSequenceItem<double>(tween: ConstantTween<double>(0.5), weight: 22),
      for (final (from, to, weight) in const <(double, double, double)>[
        (0.5, 0.2, 26),
        (0.2, 0.78, 30),
        (0.78, 0.5, 22),
      ])
        TweenSequenceItem<double>(
          tween: Tween<double>(
            begin: from,
            end: to,
          ).chain(CurveTween(curve: Curves.easeInOutCubic)),
          weight: weight,
        ),
    ],
  );
  bool _hinted = false;
  bool _focused = false;
  bool _held = false;
  StudioClock? _clock;

  static const double _least = 0.06;

  /// The bar at the bottom that names the two sides.
  static const double _names = 48;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _clock = StudioClockScope.of(context);
    _start();
  }

  @override
  void didUpdateWidget(MoveTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _start();
  }

  void _start() {
    _clock?.need(this, wanted: widget.active);
    if (widget.active &&
        !_hinted &&
        !studioHoldStill &&
        !Motion.reduced(context)) {
      _hinted = true;
      unawaited(_hint.forward());
    }
  }

  void _take() {
    _hinted = true;
    _hint.stop();
  }

  double _limit(double at) => at.clamp(_least, 1 - _least).toDouble();

  void _goTo(double at) {
    _take();
    if (Motion.reduced(context)) {
      _seam.value = _limit(at);
    } else {
      springTo(_seam, _limit(at));
    }
  }

  void _hold(bool held) => setState(() => _held = held);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }
    final by = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => 0.1,
      LogicalKeyboardKey.arrowLeft => -0.1,
      _ => null,
    };
    if (by == null) {
      return KeyEventResult.ignored;
    }
    _goTo(_seam.value + by);
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _clock?.need(this, wanted: false);
    _seam.dispose();
    _hint.dispose();
    super.dispose();
  }

  Widget _side(StudioStyle style, double width, {required bool before}) {
    final free = widget.free;
    return StudioLook(
      style: style,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          StudioApp(
            free: free + const EdgeInsets.only(bottom: _names + 20),
            clock: _clock,
            // The name ends before the middle, so the handle never rests on one of its letters.
            nameRoom: width / 2 - 16 - 8,
          ),
          Positioned(
            left: free.left + 16,
            right: free.right + 16,
            bottom: free.bottom + 8,
            height: _names,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: style.primary,
                borderRadius: BorderRadius.circular(Corners.full),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Align(
                  alignment: before
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  child: Text(
                    before ? StudioCopy.reactNative : StudioCopy.flutter,
                    maxLines: 1,
                    style: style.font(
                      15,
                      weight: 700,
                      color: StudioStyle.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The scene has the style of the app after the move.
    final style = StudioStyle.of(context);
    final old = StudioStyle.tideBefore.at(night: style.night);
    String words(double at) =>
        '${((1 - _limit(at)) * 100).round()}% ${StudioCopy.flutter}';
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        // Both sides are painted once and kept. The handle only moves the edge between them.
        final after = RepaintBoundary(
          child: _side(style, size.width, before: false),
        );
        final before = RepaintBoundary(
          child: _side(old, size.width, before: true),
        );
        final free = widget.free;
        final knobAt = free.top + (size.height - free.vertical - _names) * 0.44;
        return Focus(
          onKeyEvent: _onKey,
          onFocusChange: (focused) => setState(() => _focused = focused),
          child: AnimatedBuilder(
            animation: _seam,
            builder: (context, child) => Semantics(
              slider: true,
              label: StudioCopy.moveHandle,
              value: words(_seam.value),
              increasedValue: words(_seam.value - 0.1),
              decreasedValue: words(_seam.value + 0.1),
              // More Flutter is a handle further to the left.
              onIncrease: () => _goTo(_seam.value - 0.1),
              onDecrease: () => _goTo(_seam.value + 0.1),
              child: child,
            ),
            child: ExcludeSemantics(
              child: MouseRegion(
                cursor: _held
                    ? SystemMouseCursors.grabbing
                    : SystemMouseCursors.grab,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (tap) => _goTo(tap.localPosition.dx / size.width),
                  // Only sideways, so a finger that scrolls the page does not move the handle.
                  onHorizontalDragStart: (_) {
                    _take();
                    _hold(true);
                  },
                  onHorizontalDragUpdate: (drag) => _seam.value = _limit(
                    _seam.value + drag.delta.dx / size.width,
                  ),
                  onHorizontalDragEnd: (_) => _hold(false),
                  onHorizontalDragCancel: () => _hold(false),
                  child: Stack(
                    children: <Widget>[
                      Positioned.fill(child: after),
                      Positioned.fill(
                        child: ClipRect(clipper: _LeftOf(_seam), child: before),
                      ),
                      AnimatedBuilder(
                        animation: _seam,
                        builder: (context, line) => Transform.translate(
                          offset: Offset(_seam.value * size.width - 32, 0),
                          child: line,
                        ),
                        child: RepaintBoundary(
                          child: SizedBox(
                            width: 64,
                            height: size.height,
                            child: Stack(
                              children: <Widget>[
                                Positioned(
                                  // Thin, so it hides nothing of the letters it crosses.
                                  left: 31,
                                  width: 2,
                                  top: 0,
                                  bottom: 0,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: style.night
                                          ? style.accent
                                          : style.surface,
                                      boxShadow: Shadows.soft(style.primary),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 4,
                                  top: knobAt - 28,
                                  width: 56,
                                  height: 56,
                                  child: _Knob(
                                    style: style,
                                    held: _held,
                                    focused: _focused,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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

/// Shows only what stands left of the handle.
class _LeftOf extends CustomClipper<Rect> {
  _LeftOf(this.seam) : super(reclip: seam);

  final Animation<double> seam;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, 0, math.max(0, seam.value * size.width), size.height);

  @override
  bool shouldReclip(_LeftOf old) => old.seam != seam;
}

class _Knob extends StatelessWidget {
  const _Knob({required this.style, required this.held, required this.focused});

  final StudioStyle style;
  final bool held;
  final bool focused;

  @override
  Widget build(BuildContext context) => Springy(
    value: held ? 1.14 : 1,
    builder: (context, scale, child) =>
        Transform.scale(scale: scale, child: child),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: style.surface,
        shape: BoxShape.circle,
        border: focused
            ? Border.all(color: style.accent, width: 4)
            : style.edge,
        boxShadow: Shadows.lifted(style.primary),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          for (final turns in const <int>[1, 3])
            RotatedBox(
              quarterTurns: turns,
              child: StudioGlyph(
                GlyphKind.chevronDown,
                size: 22,
                color: style.accent,
              ),
            ),
        ],
      ),
    ),
  );
}
