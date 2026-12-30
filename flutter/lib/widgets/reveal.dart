import 'dart:async';

import 'package:flutter/widgets.dart';

import '../design/motion.dart';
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

/// Lifts its child into place the first time it comes into view. Once per element.
///
/// There is no fade: drawing something see-through costs a phone a layer of its own, in the middle of
/// a scroll. The child is drawn once and only moves up by [lift].
///
/// Give items of one group growing delays (`Motion.stagger * index`) to stagger them.
/// With reduced motion it stands in its place from the start.
class Reveal extends StatefulWidget {
  const Reveal({required this.child, this.delay = Duration.zero, super.key});

  final Widget child;
  final Duration delay;

  /// How far under its place it waits.
  static const double lift = 22;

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
    if (PageArrival.of(context)) {
      // The page itself is still coming out of its colour, and what is on it comes with it as one
      // piece. A second fade on top looked as if the page was still loading. Content that is not in
      // view yet keeps its fade.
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
      tween: Tween<double>(end: _shown || reduced ? 0 : Reveal.lift),
      duration: _instant || reduced ? Duration.zero : Motion.slow,
      curve: Motion.standard,
      child: RepaintBoundary(child: widget.child),
      builder: (context, under, child) =>
          Transform.translate(offset: Offset(0, under), child: child),
    );
  }
}
