import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../design/motion.dart';
import '../design/tokens.dart';
import '../widgets/site_mark.dart';

/// The living light on the pill of a bar.
///
/// * It comes to the place where the mouse or a finger is, the way real glass answers a lamp.
/// * With [progress] the border itself fills up while the page scrolls, and is closed at the end of the
///   page, so the bar shows how far the visitor is (0 to 1).
///
/// It is a layer of its own on top of the pane. The pane and its words are never drawn again for it.
class RimLight extends StatefulWidget {
  const RimLight({required this.child, this.progress, super.key});

  final ValueNotifier<double>? progress;
  final Widget child;

  @override
  State<RimLight> createState() => _RimLightState();
}

class _RimLightState extends State<RimLight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
    reverseDuration: const Duration(milliseconds: 420),
  );
  final ValueNotifier<Offset> _at = ValueNotifier<Offset>(Offset.zero);
  bool _touch = false;

  void _come(Offset place, {required bool touch}) {
    _at.value = place;
    _touch = touch;
    if (Motion.reduced(context)) {
      return;
    }
    if (_glow.status != AnimationStatus.completed &&
        _glow.status != AnimationStatus.forward) {
      _glow.forward();
    }
  }

  void _go() => _glow.reverse();

  @override
  void dispose() {
    _glow.dispose();
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final night = context.colors.isDark;
    return MouseRegion(
      opaque: false,
      onHover: (event) => _come(event.localPosition, touch: false),
      onExit: (_) => _go(),
      child: Listener(
        onPointerDown: (event) => _come(
          event.localPosition,
          touch: event.kind != ui.PointerDeviceKind.mouse,
        ),
        onPointerMove: (event) => _at.value = event.localPosition,
        onPointerUp: (event) {
          if (_touch) {
            _go();
          }
        },
        onPointerCancel: (_) => _go(),
        child: Stack(
          fit: StackFit.passthrough,
          children: <Widget>[
            widget.child,
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  // The line does not blink when another colour comes under it.
                  child: TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: context.colors.lit),
                    duration: Motion.reduced(context)
                        ? Duration.zero
                        : Motion.base,
                    builder: (context, line, _) => CustomPaint(
                      size: Size.infinite,
                      painter: _RimPainter(
                        progress: widget.progress,
                        line: line!,
                        glow: _glow,
                        at: _at,
                        touched: () => _touch,
                        shine: night ? 0.75 : 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RimPainter extends CustomPainter {
  _RimPainter({
    required this.progress,
    required this.line,
    required this.glow,
    required this.at,
    required this.touched,
    required this.shine,
  }) : super(repaint: Listenable.merge(<Listenable?>[progress, glow, at]));

  final ValueNotifier<double>? progress;
  final Color line;
  final Animation<double> glow;
  final ValueNotifier<Offset> at;
  final bool Function() touched;
  final double shine;

  /// The line of the scroll. A whole number of pixels right on the edge of the pill, in one solid
  /// colour, so it is sharp on every screen.
  static const double _thick = 3;

  Size? _for;
  ui.PathMetric? _rim;

  /// Once around the pill, from the middle of its top to the right.
  ui.PathMetric _around(Size size) {
    if (_rim == null || _for != size) {
      _for = size;
      final box = (Offset.zero & size).deflate(_thick / 2);
      final r = Radius.circular(box.height / 2);
      final path = Path()
        ..moveTo(box.center.dx, box.top)
        ..lineTo(box.right - r.x, box.top)
        ..arcToPoint(Offset(box.right - r.x, box.bottom), radius: r)
        ..lineTo(box.left + r.x, box.bottom)
        ..arcToPoint(Offset(box.left + r.x, box.top), radius: r)
        ..lineTo(box.center.dx, box.top);
      _rim = path.computeMetrics().first;
    }
    return _rim!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    const white = Color(0xFFFFFFFF);
    final pill = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );

    final strength = Curves.easeOut.transform(glow.value) * shine;
    if (strength > 0) {
      // Under a finger the glass itself lights up. Under a mouse, which stays there, mostly its rim.
      final body = touched() ? 0.3 : 0.06;
      ui.Shader lamp(double reach, double alpha) =>
          ui.Gradient.radial(at.value, reach, <Color>[
            white.withValues(alpha: alpha * strength),
            white.withValues(alpha: 0),
          ]);
      canvas
        ..drawRRect(pill, Paint()..shader = lamp(size.height * 1.1, body))
        ..drawRRect(
          pill.deflate(0.9),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..shader = lamp(size.height * 2.2, 1),
        );
    }

    if (progress case final progress?) {
      final pen = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = _thick;
      // The track is always there, so the line fills something and does not come out of nowhere.
      canvas.drawRRect(
        pill.deflate(_thick / 2),
        pen..color = line.withValues(alpha: 0.22),
      );
      final way = progress.value.clamp(0.0, 1.0);
      if (way > 0.002) {
        final rim = _around(size);
        canvas.drawPath(
          rim.extractPath(0, rim.length * way),
          pen..color = line,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.shine != shine || old.line != line || old.progress != progress;
}
