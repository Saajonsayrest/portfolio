import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design/motion.dart';
import '../design/theme_controller.dart';
import '../design/tokens.dart';
import '../showcase/theme_reveal.dart';
import '../widgets/glass_drop.dart';
import '../widgets/pressable.dart';

/// Switches between dark and light. The icon shows what a press will give you: the sun while the
/// site is dark, the moon while it is light, and it morphs from one to the other.
class ThemeToggle extends StatelessWidget {
  const ThemeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ThemeScope.of(context);
    final light = controller.isLight;

    return RoundButton(
      onPressed: () => ThemeReveal.switchTheme(
        context,
        origin: ThemeReveal.centreOf(context),
      ),
      semanticLabel: light ? 'Switch to dark theme' : 'Switch to light theme',
      icon: (color) => TweenAnimationBuilder<double>(
        tween: Tween<double>(end: light ? 0 : 1),
        duration: Motion.reduced(context) ? Duration.zero : Motion.base,
        curve: Motion.standard,
        builder: (context, sunness, _) => CustomPaint(
          size: const Size.square(24),
          painter: _SunMoonPainter(sunness, color),
        ),
      ),
    );
  }
}

/// A round button with an icon, for the top bar. Clear until the pointer or the focus is on it. Then a
/// drop of glass comes up under it, and the icon grows and leans a little.
class RoundButton extends StatelessWidget {
  const RoundButton({
    required this.onPressed,
    required this.semanticLabel,
    required this.icon,
    super.key,
  });

  final VoidCallback onPressed;
  final String semanticLabel;

  /// Makes the icon in the colour that can be read there right now.
  final Widget Function(Color color) icon;

  static const double size = 44;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      focusRadius: size / 2,
      builder: (context, states) {
        final on = states.active || states.pressed;
        return PressMotion(
          states: states,
          lift: 0,
          sink: 0.9,
          child: GlassHover(
            // Under a mouse the bar brings its own drop, which slides between the round buttons.
            on: on && !states.hovered,
            drop: GlassDrop.on(c),
            child: SizedBox.square(
              dimension: size,
              child: Center(
                child: PressMotion(
                  states: states,
                  lift: 0,
                  sink: 1,
                  swell: 1.14,
                  turn: -0.3,
                  child: icon(c.text),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// `sunness` 1 is a sun with eight rays, 0 is a crescent moon.
class _SunMoonPainter extends CustomPainter {
  const _SunMoonPainter(this.sunness, this.color);

  final double sunness;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    final moonness = 1 - sunness;
    // The bite takes more from the top right, so the moon moves a little that way to look centred.
    final center =
        size.center(Offset.zero) + Offset(0.6 * u, -0.4 * u) * moonness;
    final body = (4.6 + 4 * moonness) * u;

    var shape = Path()..addOval(Rect.fromCircle(center: center, radius: body));
    final biteRadius = body * 0.9 * moonness;
    if (biteRadius > 0.1) {
      final bite = Path()
        ..addOval(
          Rect.fromCircle(
            center: center + Offset(body * 0.66, -body * 0.58),
            radius: biteRadius,
          ),
        );
      shape = Path.combine(PathOperation.difference, shape, bite);
    }
    canvas.drawPath(shape, Paint()..color = color);

    if (sunness > 0.01) {
      final rays = Paint()
        ..color = color.withValues(alpha: color.a * sunness)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * u
        ..strokeCap = StrokeCap.round;
      final inner = 7.7 * u;
      final outer = inner + 2.3 * u * sunness;
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4;
        final dir = Offset(math.cos(angle), math.sin(angle));
        canvas.drawLine(center + dir * inner, center + dir * outer, rays);
      }
    }
  }

  @override
  bool shouldRepaint(_SunMoonPainter old) =>
      old.sunness != sunness || old.color != color;
}
