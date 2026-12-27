import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../design/motion.dart';

/// Gives the layers inside [child] a little depth: they follow the mouse by a few pixels, the near
/// ones more than the far ones (see [DepthLayer]).
///
/// Only a mouse that moves can move them. They stay where they are when the page scrolls, when the
/// mouse leaves and when it rests, and then no frame is asked for. A touch screen and reduced motion
/// get no movement at all.
class DepthScene extends StatefulWidget {
  const DepthScene({required this.child, super.key});

  final Widget child;

  /// Where the layers are, from -1 to 1 both ways. Null outside a scene.
  static MouseDepth? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DepthScope>()?.depth;

  @override
  State<DepthScene> createState() => _DepthSceneState();
}

class _DepthSceneState extends State<DepthScene>
    with SingleTickerProviderStateMixin {
  late final MouseDepth _depth = MouseDepth(this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _depth.reset();
    }
  }

  @override
  void dispose() {
    _depth.dispose();
    super.dispose();
  }

  void _move(PointerHoverEvent event) {
    final size = context.size;
    if (event.kind != PointerDeviceKind.mouse || size == null || size.isEmpty) {
      return;
    }
    _depth.follow(
      Offset(
        (event.localPosition.dx / size.width * 2 - 1).clamp(-1.0, 1.0),
        (event.localPosition.dy / size.height * 2 - 1).clamp(-1.0, 1.0),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _DepthScope(
    depth: _depth,
    child: MouseRegion(
      opaque: false,
      onHover: Motion.reduced(context) ? null : _move,
      child: widget.child,
    ),
  );
}

class _DepthScope extends InheritedWidget {
  const _DepthScope({required this.depth, required super.child});

  final MouseDepth depth;

  @override
  bool updateShouldNotify(_DepthScope oldWidget) => oldWidget.depth != depth;
}

/// Follows the mouse softly. Its ticker runs only until it has caught up.
class MouseDepth extends ChangeNotifier {
  MouseDepth(TickerProvider vsync) {
    _ticker = vsync.createTicker(_step);
  }

  late final Ticker _ticker;
  Offset _value = Offset.zero;
  Offset _goal = Offset.zero;
  Duration _last = Duration.zero;

  Offset get value => _value;

  /// Whether it asks for frames right now.
  bool get isAwake => _ticker.isActive;

  void follow(Offset goal) {
    _goal = goal;
    if (!_ticker.isActive && goal != _value) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void reset() {
    _ticker.stop();
    _goal = Offset.zero;
    if (_value != Offset.zero) {
      _value = Offset.zero;
      notifyListeners();
    }
  }

  void _step(Duration now) {
    final seconds =
        (now - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = now;
    // The same path at 60 and at 120 frames a second.
    _value = Offset.lerp(_value, _goal, 1 - math.exp(-7 * seconds))!;
    if ((_goal - _value).distance < 0.004) {
      _value = _goal;
      _ticker.stop();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

/// One layer of a [DepthScene]. It has a picture of its own, so a move only shifts that picture and
/// draws nothing again.
class DepthLayer extends StatelessWidget {
  const DepthLayer({required this.reach, required this.child, super.key});

  /// The most it moves sideways, in pixels. Half of it up and down. Below zero it moves against the
  /// mouse, for what stands far away.
  final double reach;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final picture = RepaintBoundary(child: child);
    final depth = DepthScene._of(context);
    if (depth == null) {
      return picture;
    }
    return AnimatedBuilder(
      animation: depth,
      child: picture,
      builder: (context, child) => Transform.translate(
        offset: Offset(depth.value.dx * reach, depth.value.dy * reach / 2),
        child: child,
      ),
    );
  }
}
