import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../design/motion.dart';
import '../design/theme_controller.dart';

/// The one switch for the theme reveal. Set it to `false` and the theme changes with no
/// animation at all (plan/06-tasks.md, phase 6).
const bool kThemeReveal = true;

/// How long the circle takes to cover the window.
const Duration kThemeRevealDuration = Duration(milliseconds: 780);

/// Slow at both ends. A circle that starts fast feels like a flash, most of all when the dark look
/// turns light.
const Curve _spread = Cubic(0.45, 0, 0.4, 1);

/// Switching theme spreads the new look from the toggle as a growing circle.
///
/// The method is a snapshot, not a second copy of the app. Just before the switch, a picture of
/// the old look is taken. The theme then changes for real, and the picture is drawn on top with a
/// round hole in it that grows from the toggle to the far corner. When it has covered the window
/// the picture is dropped. With reduced motion the picture fades out instead of a circle.
///
/// Put this around the whole app (`MaterialApp.builder`). Anything that changes the theme calls
/// [ThemeReveal.switchTheme], and it still works, with no animation, where this widget is absent.
class ThemeReveal extends StatefulWidget {
  const ThemeReveal({
    required this.child,
    this.enabled = kThemeReveal,
    super.key,
  });

  final Widget child;
  final bool enabled;

  /// Flips the theme. [origin] is where the circle starts, in window coordinates. It defaults to
  /// the middle of the window.
  static Future<void> switchTheme(BuildContext context, {Offset? origin}) {
    final scope = context
        .getInheritedWidgetOfExactType<_ThemeRevealScope>()
        ?.state;
    if (scope == null) {
      ThemeScope.of(context).toggle();
      return Future<void>.value();
    }
    return scope._switch(origin);
  }

  /// The middle of [context]'s widget, in window coordinates. Null before it has a size.
  static Offset? centreOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is RenderBox && box.attached && box.hasSize) {
      return box.localToGlobal(box.size.center(Offset.zero));
    }
    return null;
  }

  @override
  State<ThemeReveal> createState() => _ThemeRevealState();
}

class _ThemeRevealScope extends InheritedWidget {
  const _ThemeRevealScope({required this.state, required super.child});

  final _ThemeRevealState state;

  // The state never changes, so nothing has to rebuild.
  @override
  bool updateShouldNotify(_ThemeRevealScope oldWidget) => false;
}

class _ThemeRevealState extends State<ThemeReveal>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundary = GlobalKey();
  late final AnimationController _controller = AnimationController(vsync: this)
    ..addStatusListener(_onStatus);

  ui.Image? _old;
  Offset _origin = Offset.zero;
  bool _fade = false;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    _old?.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      setState(() {
        _old?.dispose();
        _old = null;
        _busy = false;
      });
    }
  }

  Future<void> _switch(Offset? origin) async {
    final theme = ThemeScope.of(context);
    final boundary = _boundary.currentContext?.findRenderObject();
    if (!widget.enabled || _busy || boundary is! RenderRepaintBoundary) {
      theme.toggle();
      return;
    }
    _busy = true;
    final window = MediaQuery.sizeOf(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final reduced = Motion.reduced(context);

    ui.Image? shot;
    try {
      shot = await boundary.toImage(pixelRatio: ratio);
    } on Object {
      // No picture, no animation. The theme still changes.
      shot = null;
    }
    if (!mounted) {
      shot?.dispose();
      return;
    }
    theme.toggle();
    if (shot == null) {
      _busy = false;
      return;
    }
    _controller.duration = reduced ? Motion.base : kThemeRevealDuration;
    setState(() {
      _old?.dispose();
      _old = shot;
      _origin = origin ?? window.center(Offset.zero);
      _fade = reduced;
    });
    unawaited(_controller.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) {
    final old = _old;
    return _ThemeRevealScope(
      state: this,
      child: Stack(
        textDirection: TextDirection.ltr,
        fit: StackFit.passthrough,
        children: <Widget>[
          RepaintBoundary(key: _boundary, child: widget.child),
          if (old != null)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  key: const ValueKey<String>('theme-reveal'),
                  painter: RevealPainter(
                    image: old,
                    origin: _origin,
                    fade: _fade,
                    progress: _controller,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// How wide the hole is at [t] (0 to 1): nothing at the start, past the farthest corner of
/// [window] at the end, so the last frame leaves no sliver of the old look at an edge.
double revealRadius({
  required double t,
  required Size window,
  required Offset origin,
}) {
  final area = Offset.zero & window;
  final reach = <Offset>[
    area.topLeft,
    area.topRight,
    area.bottomLeft,
    area.bottomRight,
  ].map((corner) => (corner - origin).distance).reduce(math.max);
  return t * (reach + 2);
}

/// Draws the old look with the growing hole in it. Public only so a test can read [origin].
@visibleForTesting
class RevealPainter extends CustomPainter {
  RevealPainter({
    required this.image,
    required this.origin,
    required this.fade,
    required this.progress,
  }) : super(repaint: progress);

  final ui.Image image;
  final Offset origin;
  final bool fade;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = _spread.transform(progress.value.clamp(0.0, 1.0));
    final window = Offset.zero & size;
    final source = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );

    if (fade) {
      final paint = Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 1 - t);
      canvas.drawImageRect(image, source, window, paint);
      return;
    }

    final radius = revealRadius(t: t, window: size, origin: origin);
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(window)
      ..addOval(Rect.fromCircle(center: origin, radius: radius));
    canvas
      ..save()
      ..clipPath(path)
      ..drawImageRect(image, source, window, Paint())
      ..restore();
  }

  @override
  bool shouldRepaint(RevealPainter old) =>
      old.image != image ||
      old.origin != origin ||
      old.fade != fade ||
      old.progress != progress;
}
