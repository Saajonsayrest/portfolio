import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../design/motion.dart';
import '../design/shape.dart';
import '../design/tokens.dart';
import '../platform/touch.dart';
import 'pressable.dart';

/// A drop of clear glass, the one hover effect of the whole site (Sajon, 2026-12-30: "proper liquid
/// glass", the same everywhere). It is never a flat colour: light gathers inside its lower edge, the
/// upper edge has a little depth, the rim is bright, and it throws a soft shadow on what it lies on.
///
/// In a bar one drop slides from word to word ([SlidingDrop] and MarkedRow). On a button of its own
/// it comes up in its place ([GlassHover]).
@immutable
class GlassDrop {
  const GlassDrop({
    required this.night,
    this.body,
    this.radius = Corners.full,
    this.solid = false,
  });

  /// A button of one colour, black as much as white, as a bead of the same glass.
  const GlassDrop.bead(Color colour, {this.radius = Corners.full})
    : night = false,
      body = colour,
      solid = true;

  /// The drop on a ground with [colours]. Its body is a colour on which every word can be read.
  factory GlassDrop.on(SiteColors colours, {double radius = Corners.full}) =>
      GlassDrop(
        night: colours.isDark,
        body: quietFill(colours),
        radius: radius,
      );

  /// It lies on something dark. There the full light would be a neon tube.
  final bool night;

  /// Null is only the light, for a button that has a colour of its own.
  final Color? body;
  final double radius;

  /// Its body hides what is under it and is round: lighter above, deeper below.
  final bool solid;

  /// A soft edge, or a sharp one where [drawsLight].
  static MaskFilter? _soft(double sigma) =>
      drawsLight ? null : MaskFilter.blur(BlurStyle.normal, sigma);

  static const Color _ink = Color(0xFF06182A);
  static const Color _white = Color(0xFFFFFFFF);

  /// How it goes to another word: quick, and with a small swing at the end.
  static final SpringDescription spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 420,
    ratio: 0.68,
  );

  /// The faster it goes, the longer and the thinner it gets. [speed] is in words per second.
  static Rect pulled(Rect box, double speed) {
    final pull = (speed.abs() * 0.04).clamp(0.0, 0.45);
    return Rect.fromCenter(
      center: box.center,
      width: box.width * (1 + pull),
      height: box.height * (1 - pull * 0.36),
    );
  }

  /// [shown] is how much of it can be seen. [lift] is 1 under the pointer, where it rises out of the
  /// pane, and 0 where it lies quietly under the open page.
  void paint(Canvas canvas, Rect box, {double shown = 1, double lift = 1}) {
    if (shown <= 0 || box.isEmpty) {
      return;
    }
    RRect shape(double inset) {
      final inner = box.deflate(inset);
      return RRect.fromRectAndRadius(
        inner,
        Radius.circular(
          math.max(0, math.min(radius - inset, inner.shortestSide / 2)),
        ),
      );
    }

    final round = shape(0);
    if (body case final colour?
        when solid && colour.computeLuminance() < 0.35) {
      _deepBead(canvas, shape, colour, shown, lift);
      return;
    }
    final light = shown * (0.45 + 0.55 * lift) * (night ? 0.66 : 1);
    ui.Shader down(List<Color> colours, List<double> stops) =>
        ui.Gradient.linear(box.topCenter, box.bottomCenter, colours, stops);
    Color white(double alpha) => _white.withValues(alpha: alpha * light);
    Color ink(double alpha) => _ink.withValues(alpha: alpha * shown);

    // Only outside, or it would make the clear glass dirty.
    // The body of a solid one hides it, so there the light way saves the cut and nobody sees it.
    if (lift > 0 && (solid || !drawsLight)) {
      canvas.save();
      if (!drawsLight) {
        canvas.clipPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(box.inflate(28))
            ..addRRect(round),
        );
      }
      canvas
        ..drawRRect(
          round.shift(const Offset(0, 8)),
          Paint()
            ..color = ink((night ? 0.48 : 0.26) * lift)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        )
        ..restore();
    }
    if (body case final colour?) {
      final paint = Paint()
        ..color = colour.withValues(
          alpha: colour.a * shown * (solid ? 1 : 1 - 0.25 * lift),
        );
      if (solid) {
        paint.shader = down(
          <Color>[
            Color.lerp(colour, _white, 0.18)!,
            colour,
            Color.lerp(colour, _ink, 0.12)!,
          ],
          const <double>[0, 0.55, 1],
        );
      }
      canvas.drawRRect(round, paint);
    }
    // Inside the edge, where thick glass bends the light: a little shade above, the light below.
    // Both stay clear of the middle, where the word is.
    canvas
      ..save()
      ..clipRRect(round)
      ..drawRRect(
        round,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = drawsLight ? 3 : 6
          ..maskFilter = _soft(2.5)
          ..shader = down(
            <Color>[ink(0.04), ink(0.04 + 0.1 * lift), ink(0)],
            const <double>[0, 0.3, 0.62],
          ),
      )
      ..drawRRect(
        round,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = drawsLight ? 4 : 8
          ..maskFilter = _soft(3)
          ..shader = down(
            <Color>[
              white(drawsLight ? 0.3 : 0.55),
              white(0),
              white(0),
              white(drawsLight ? 0.5 : 0.95),
            ],
            const <double>[0, 0.26, 0.5, 1],
          ),
      );
    // The wet shine: a long reflection under the upper edge, a sharp point of light in its corner
    // and a bright lip of water along the lower edge. All of it white, and clear of the words.
    final deep = math.min(box.height * 0.36, 30.0);
    final side = math.min(radius, box.height / 2) * 0.42 + 2;
    final gloss = Rect.fromLTRB(
      box.left + side,
      box.top + 2.5,
      box.right - side,
      box.top + 2.5 + deep,
    );
    final drop = Rect.fromLTWH(
      box.left + side + 1,
      box.top + box.height * 0.16,
      math.min(box.height * 0.26, 16),
      math.min(box.height * 0.13, 8),
    );
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(gloss, Radius.circular(deep)),
        Paint()
          ..shader = ui.Gradient.linear(
            gloss.topCenter,
            gloss.bottomCenter,
            <Color>[white(night ? 0.5 : 0.95), white(0.04)],
          ),
      )
      ..drawOval(
        drop,
        Paint()
          ..color = white(lift)
          ..maskFilter = _soft(0.8),
      )
      ..drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRRect(shape(1.5)),
          Path()..addRRect(shape(1.5).shift(const Offset(0, -3.5))),
        ),
        Paint()
          ..color = white(0.95)
          ..maskFilter = _soft(1.2),
      );
    canvas
      ..restore()
      // The far side of the edge. White glass on white paper has no other line.
      ..drawRRect(
        shape(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = ink(night ? 0 : 0.07 + 0.09 * lift),
      )
      ..drawRRect(
        shape(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          // From above and a little from the left, as on every pane of the site.
          ..shader = ui.Gradient.linear(
            box.topCenter - Offset(box.height * 0.3, 0),
            box.bottomCenter + Offset(box.height * 0.3, 0),
            <Color>[white(1), white(0.3), white(0.2), white(0.95)],
            const <double>[0, 0.4, 0.6, 1],
          ),
      );
  }

  /// A bead of a deep colour. It is quieter than clear glass: on black the full white shine and rim
  /// read as metal that stands out of the page. So a soft shine, a thin rim and no shadow of its own.
  void _deepBead(
    Canvas canvas,
    RRect Function(double inset) shape,
    Color colour,
    double shown,
    double lift,
  ) {
    final round = shape(0);
    final box = round.outerRect;
    Color white(double alpha) => _white.withValues(alpha: alpha * shown);
    ui.Shader down(Rect over, List<Color> colours, [List<double>? stops]) =>
        ui.Gradient.linear(over.topCenter, over.bottomCenter, colours, stops);
    final side = math.min(radius, box.height / 2) * 0.45;
    final deep = box.height * 0.44;
    final gloss = Rect.fromLTRB(
      box.left + side,
      box.top + 2,
      box.right - side,
      box.top + 2 + deep,
    );
    canvas
      ..drawRRect(
        round,
        Paint()
          ..color = _ink.withValues(alpha: shown)
          ..shader = down(box, <Color>[
            Color.lerp(colour, _white, 0.1)!,
            colour,
          ]),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(gloss, Radius.circular(deep / 2)),
        Paint()
          ..color = _ink.withValues(alpha: shown)
          ..shader = down(gloss, <Color>[
            _white.withValues(alpha: 0.16 + 0.2 * lift),
            _white.withValues(alpha: 0.01),
          ]),
      )
      ..drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRRect(shape(1)),
          Path()..addRRect(shape(1).shift(const Offset(0, -2))),
        ),
        Paint()
          ..color = white(0.12 + 0.22 * lift)
          ..maskFilter = _soft(1),
      )
      ..drawRRect(
        shape(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = _ink.withValues(alpha: shown)
          ..shader = down(
            box,
            <Color>[white(0.42), white(0.1), white(0.24)],
            const <double>[0, 0.5, 1],
          ),
      );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassDrop &&
      other.night == night &&
      other.body == body &&
      other.radius == radius &&
      other.solid == solid;

  @override
  int get hashCode => Object.hash(night, body, radius, solid);
}

/// Puts a [GlassDrop] behind [child] while the pointer or the keyboard is [on] it.
class GlassHover extends StatelessWidget {
  const GlassHover({
    required this.on,
    required this.drop,
    required this.child,
    super.key,
  });

  /// Only the light, for a button that is filled with [fill].
  GlassHover.lit({
    required this.on,
    required Color fill,
    required this.child,
    double radius = Corners.full,
    super.key,
  }) : drop = GlassDrop(night: fill.computeLuminance() < 0.3, radius: radius);

  final bool on;
  final GlassDrop drop;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(end: on ? 1 : 0),
    duration: Motion.reduced(context) ? Duration.zero : Motion.fast,
    curve: Curves.easeOut,
    child: child,
    builder: (context, shown, child) => CustomPaint(
      painter: shown > 0 ? _DropPainter(drop, shown) : null,
      // What lies under a drop looks a little larger.
      child: Transform.scale(
        scale: 1 + 0.025 * shown,
        transformHitTests: false,
        child: child,
      ),
    ),
  );
}

class _DropPainter extends CustomPainter {
  const _DropPainter(this.drop, this.shown);

  final GlassDrop drop;
  final double shown;

  @override
  void paint(Canvas canvas, Size size) =>
      drop.paint(canvas, Offset.zero & size, shown: shown);

  @override
  bool shouldRepaint(_DropPainter old) =>
      old.drop != drop || old.shown != shown;
}

/// One [GlassDrop] that goes to the box the pointer is on, from wherever it is.
class SlidingDrop extends StatefulWidget {
  const SlidingDrop({required this.to, required this.drop, super.key});

  /// Null is nowhere: the drop fades away where it is.
  final Rect? to;
  final GlassDrop drop;

  @override
  State<SlidingDrop> createState() => _SlidingDropState();
}

class _SlidingDropState extends State<SlidingDrop>
    with TickerProviderStateMixin {
  late final AnimationController _move = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  late final AnimationController _shown = AnimationController(
    vsync: this,
    duration: Motion.fast,
    value: widget.to == null ? 0 : 1,
  );
  late Rect _from = widget.to ?? Rect.zero;
  late Rect _goal = _from;

  Rect get _now => Rect.lerp(_from, _goal, _move.value)!;

  @override
  void didUpdateWidget(SlidingDrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.to;
    if (next == oldWidget.to) {
      return;
    }
    final still = Motion.reduced(context);
    if (next == null) {
      still ? _shown.value = 0 : _shown.reverse();
      return;
    }
    if (still || _shown.value == 0) {
      _from = _goal = next;
      _move.value = 1;
    } else {
      _from = _now;
      _goal = next;
      _move
        ..value = 0
        ..animateWith(SpringSimulation(GlassDrop.spring, 0, 1, 0));
    }
    still ? _shown.value = 1 : _shown.forward();
  }

  @override
  void dispose() {
    _move.dispose();
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      size: Size.infinite,
      painter: _SlidePainter(this, widget.drop),
    ),
  );
}

class _SlidePainter extends CustomPainter {
  _SlidePainter(this.state, this.drop)
    : super(repaint: Listenable.merge(<Listenable>[state._move, state._shown]));

  final _SlidingDropState state;
  final GlassDrop drop;

  @override
  void paint(Canvas canvas, Size size) {
    final move = state._move;
    drop.paint(
      canvas,
      GlassDrop.pulled(state._now, move.isAnimating ? move.velocity : 0),
      shown: Curves.easeOut.transform(state._shown.value),
    );
  }

  @override
  bool shouldRepaint(_SlidePainter old) => old.drop != drop;
}

/// A button that is a drop of clear glass all the time: quiet at rest, and while it is [lit] the
/// whole drop rises, grows and fills with light, so the hover is plain to see.
class GlassPill extends StatelessWidget {
  const GlassPill({
    required this.lit,
    required this.drop,
    required this.child,
    this.rises = true,
    super.key,
  });

  final bool lit;
  final GlassDrop drop;
  final Widget child;

  /// False where the words on it are drawn apart from it, so it must not leave them.
  final bool rises;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(end: lit ? 1 : 0),
    duration: Motion.reduced(context) ? Duration.zero : Motion.base,
    curve: Motion.standard,
    child: child,
    builder: (context, shown, child) => Transform.translate(
      offset: Offset(0, rises ? -3 * shown : 0),
      transformHitTests: false,
      child: Transform.scale(
        scale: rises ? 1 + 0.05 * shown : 1,
        transformHitTests: false,
        child: CustomPaint(painter: _PillPainter(drop, shown), child: child),
      ),
    ),
  );
}

class _PillPainter extends CustomPainter {
  const _PillPainter(this.drop, this.lit);

  final GlassDrop drop;
  final double lit;

  @override
  void paint(Canvas canvas, Size size) {
    final body = drop.body;
    (drop.solid
            ? drop
            : GlassDrop(
                night: drop.night,
                radius: drop.radius,
                body: body?.withValues(alpha: body.a + 0.16 * lit),
              ))
        .paint(canvas, Offset.zero & size, lift: 0.25 + 0.75 * lit);
  }

  @override
  bool shouldRepaint(_PillPainter old) => old.drop != drop || old.lit != lit;
}
