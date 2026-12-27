import 'package:flutter/widgets.dart';

/// Stops every animation below it while it is off screen or the browser tab is hidden.
///
/// It works through [TickerMode], so any `Ticker` or `AnimationController` in the subtree is
/// muted and costs nothing until the widget scrolls back into view.
class ActiveWhenVisible extends StatefulWidget {
  const ActiveWhenVisible({required this.child, super.key});

  final Widget child;

  @override
  State<ActiveWhenVisible> createState() => _ActiveWhenVisibleState();
}

class _ActiveWhenVisibleState extends State<ActiveWhenVisible>
    with WidgetsBindingObserver {
  bool _onScreen = true;
  bool _foreground = true;
  bool _waiting = false;
  ScrollPosition? _position;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context)?.position;
    if (next != _position) {
      _position?.removeListener(_schedule);
      _position = next;
      _position?.addListener(_schedule);
    }
    _schedule();
  }

  /// Looks after the frame, once at most. A scroll is told before the page is laid out again, so
  /// looking at once would measure the old place, and after a single jump nothing would correct it.
  void _schedule() {
    if (_waiting) {
      return;
    }
    _waiting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _waiting = false;
      _check();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A hidden browser tab reports `hidden` (or `inactive`).
    final foreground = state == AppLifecycleState.resumed;
    if (foreground != _foreground) {
      setState(() => _foreground = foreground);
    }
  }

  void _check() {
    if (!mounted) {
      return;
    }
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) {
      return;
    }
    final top = box.localToGlobal(Offset.zero).dy;
    final windowHeight =
        View.of(context).physicalSize.height /
        View.of(context).devicePixelRatio;
    final onScreen = top < windowHeight && top + box.size.height > 0;
    if (onScreen != _onScreen) {
      setState(() => _onScreen = onScreen);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _position?.removeListener(_schedule);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TickerMode(enabled: _onScreen && _foreground, child: widget.child);
  }
}
