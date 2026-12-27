import 'dart:async';

import 'package:flutter/widgets.dart';

import '../design/motion.dart';
import '../platform/dom.dart';
import 'page_arrival.dart';

/// Tests wrap a page in `RevealScope(showAll: true)` so everything is visible without scrolling.
class RevealScope extends InheritedWidget {
  const RevealScope({required this.showAll, required super.child, super.key});

  final bool showAll;

  static bool showAllOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<RevealScope>()?.showAll ?? false;

  @override
  bool updateShouldNotify(RevealScope oldWidget) =>
      oldWidget.showAll != showAll;
}

/// Fades its child in and lifts it 16px the first time it comes into view. Once per element.
///
/// Give items of one group growing delays (`Motion.stagger * index`) to stagger them.
/// With reduced motion there is no lift and the fade takes [Motion.fast].
/// Content stays in the semantics tree the whole time, so screen readers never miss it.
class Reveal extends StatefulWidget {
  const Reveal({required this.child, this.delay = Duration.zero, super.key});

  final Widget child;
  final Duration delay;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  bool _shown = false;
  bool _instant = false;
  ScrollPosition? _position;
  Timer? _timer;
  double _viewportHeight = double.infinity;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _viewportHeight = MediaQuery.sizeOf(context).height;
    final next = Scrollable.maybeOf(context)?.position;
    if (next != _position) {
      _position?.removeListener(_check);
      _position = next;
      _position?.addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_shown || !mounted || _timer != null) {
      return;
    }
    if (RevealScope.showAllOf(context)) {
      _trigger();
      return;
    }
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) {
      return;
    }
    final top = box.localToGlobal(Offset.zero).dy;
    if (top < _viewportHeight - 40) {
      _trigger();
    }
  }

  void _trigger() {
    _position?.removeListener(_check);
    if (PageArrival.of(context) || shellStillCovers()) {
      // The page itself is still coming out of its colour, and what is on it comes with it as one
      // piece. A second fade on top looked as if the page was still loading. Or the static page
      // still covers the app, so nobody sees the fade. Content that is not in view yet keeps its
      // fade.
      _instant = true;
      setState(() => _shown = true);
      return;
    }
    if (widget.delay == Duration.zero) {
      setState(() => _shown = true);
      return;
    }
    _timer = Timer(widget.delay, () {
      if (mounted) {
        setState(() => _shown = true);
      }
    });
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: _shown ? 1 : 0),
      duration: _instant
          ? Duration.zero
          : (reduced ? Motion.fast : Motion.slow),
      curve: Motion.standard,
      child: widget.child,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, reduced ? 0 : (1 - t) * 16),
            child: child,
          ),
        );
      },
    );
  }
}
