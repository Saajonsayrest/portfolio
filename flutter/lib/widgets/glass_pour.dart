import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../design/motion.dart';
import 'glass_drop.dart';

/// The one colour hover of the site, on rows and cards. At rest [child] is plain. Under the pointer
/// the site's liquid glass, filled with [colour], pours over it from the side the pointer came in,
/// top or bottom, and drains to the side it leaves by, so it seems to flow with the pointer. [lit],
/// the same words in the ink of that colour, shows wherever the glass is.
class GlassPour extends StatefulWidget {
  const GlassPour({
    required this.colour,
    required this.radius,
    required this.child,
    required this.lit,
    this.bleed = 0,
    super.key,
  });

  final Color colour;
  final double radius;
  final Widget child;

  /// Laid out exactly like [child].
  final Widget lit;

  /// How far the glass goes past the child on both sides.
  final double bleed;

  @override
  State<GlassPour> createState() => _GlassPourState();
}

class _GlassPourState extends State<GlassPour>
    with SingleTickerProviderStateMixin {
  late final AnimationController _water = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    reverseDuration: const Duration(milliseconds: 220),
  );
  bool _pointer = false;
  bool _keyboard = false;

  /// The edge the glass hangs from while it is not full.
  bool _top = true;

  /// The pointer came in or left at [y].
  void _edge(double y) => _top = y < (context.size?.height ?? 0) / 2;

  void _flow() {
    final on = _pointer || _keyboard;
    if (Motion.reduced(context)) {
      _water.value = on ? 1 : 0;
    } else if (on) {
      _water.forward();
    } else {
      _water.reverse();
    }
  }

  void _point(bool on, double y) {
    if (on != _pointer) {
      _pointer = on;
      // A glass only half poured keeps its edge, or it would jump.
      if (on || _water.isCompleted) {
        _edge(y);
      }
      _flow();
    }
  }

  @override
  void dispose() {
    _water.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lit = IgnorePointer(
      child: ExcludeSemantics(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.bleed),
          child: widget.lit,
        ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: <Widget>[
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (focused) {
            _keyboard =
                focused &&
                FocusManager.instance.highlightMode ==
                    FocusHighlightMode.traditional;
            _flow();
          },
          child: MouseRegion(
            onEnter: (event) => _point(true, event.localPosition.dy),
            // Also on every move, so it never stays dark under the pointer.
            onHover: (event) => _point(true, event.localPosition.dy),
            onExit: (event) => _point(false, event.localPosition.dy),
            child: widget.child,
          ),
        ),
        Positioned(
          left: -widget.bleed,
          right: -widget.bleed,
          top: 0,
          bottom: 0,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _water,
              child: lit,
              builder: (context, child) {
                final t = _water.value;
                if (t == 0) {
                  return const SizedBox.shrink();
                }
                final poured = Curves.easeOutCubic.transform(t);
                final shown = (t * 2.5).clamp(0.0, 1.0);
                return CustomPaint(
                  painter: _Water(
                    poured,
                    _top,
                    widget.colour,
                    shown,
                    widget.radius,
                  ),
                  child: ClipPath(
                    clipper: _Inside(poured, _top, widget.radius),
                    child: Opacity(opacity: shown, child: child),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// The glass when [poured] of it is out: a low drop along one edge at 0, the whole box at 1.
RRect _drop(Size size, double poured, bool top, double radius) {
  final height = ui.lerpDouble(size.height * 0.2, size.height, poured)!;
  return RRect.fromRectAndRadius(
    Rect.fromLTWH(0, top ? 0 : size.height - height, size.width, height),
    Radius.circular(radius < height / 2 ? radius : height / 2),
  );
}

/// The coloured water in the drop, the light it throws under itself, and the glass of every other
/// hover of the site over it.
class _Water extends CustomPainter {
  const _Water(this.poured, this.top, this.colour, this.shown, this.radius);

  final double poured;
  final bool top;
  final Color colour;
  final double shown;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final round = _drop(size, poured, top, radius);
    final box = round.outerRect;
    canvas
      ..drawRRect(
        round.shift(const Offset(0, 8)),
        Paint()
          ..color = colour.withValues(alpha: 0.35 * shown)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      )
      ..drawRRect(
        round,
        Paint()
          ..shader = ui.Gradient.linear(
            box.topLeft,
            box.bottomRight,
            <Color>[
              Color.lerp(colour, Colors.white, 0.16)!.withValues(alpha: shown),
              colour.withValues(alpha: 0.95 * shown),
              Color.lerp(colour, Colors.black, 0.14)!.withValues(alpha: shown),
            ],
            const <double>[0, 0.55, 1],
          ),
      );
    GlassDrop(night: true, radius: radius).paint(canvas, box, shown: shown);
  }

  @override
  bool shouldRepaint(_Water old) =>
      old.poured != poured ||
      old.top != top ||
      old.colour != colour ||
      old.shown != shown;
}

class _Inside extends CustomClipper<Path> {
  const _Inside(this.poured, this.top, this.radius);

  final double poured;
  final bool top;
  final double radius;

  @override
  Path getClip(Size size) => Path()..addRRect(_drop(size, poured, top, radius));

  @override
  bool shouldReclip(_Inside old) =>
      old.poured != poured || old.top != top || old.radius != radius;
}
