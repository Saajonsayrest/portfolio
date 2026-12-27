import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../design/ground.dart';
import '../design/motion.dart';
import '../design/tokens.dart';
import '../widgets/page_arrival.dart';
import '../widgets/pop_from.dart';
import 'page_ground.dart';

/// How long the colour of the new page takes to fill the window. Nothing of the new page can be seen
/// before that, so longer than this feels like waiting.
const Duration kPageCover = Duration(milliseconds: 340);

/// How long the new page then takes to come out of its colour.
const Duration kPageOpen = Duration(milliseconds: 360);

/// How far the new page rises while it comes out, in pixels.
const double kPageRise = 14;

/// A page of the site, with the page change of the site.
///
/// The button that was pressed opens: the colour the new page starts with grows out of it until it
/// fills the window (see `LastPressed` and `PopFrom`). Only then is the new page built, behind that
/// colour, and it comes out of it as one finished piece. So the words of two pages are never on
/// screen together, and the heavy first drawing of a page happens while nothing moves.
///
/// Reduced motion: the colour is there at once and the page fades in.
class CoveredPage extends Page<void> {
  CoveredPage({required GoRouterState state, required this.child})
    : path = state.uri.path,
      super(key: state.pageKey);

  final String path;
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _CoveredRoute(this);
}

class _CoveredRoute extends PageRoute<void> {
  _CoveredRoute(CoveredPage page) : super(settings: page);

  CoveredPage get _page => settings as CoveredPage;

  @override
  Duration get transitionDuration => kPageCover;

  @override
  Duration get reverseTransitionDuration => Motion.fast;

  @override
  Simulation? createSimulation({required bool forward}) =>
      forward ? SteadyTime(kPageCover) : null;

  @override
  bool get maintainState => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: _page.child,
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => PageTurn(
    animation: animation,
    ground: (colours) => pageGround(colours, _page.path),
    child: child,
  );
}

/// Goes from 0 to 1 in [duration], and never skips a part of the way. A page change starts with
/// work, so one frame can be late. A clock would then jump over the start of the movement. This
/// waits for the late frame and goes on from where it was.
class SteadyTime extends Simulation {
  SteadyTime(this.duration);

  final Duration duration;

  /// The most that one frame counts, in seconds. A browser that draws 30 frames a second is still
  /// in time.
  static const double _most = 0.035;

  double _seen = 0;
  double _done = 0;

  double get _length =>
      duration.inMicroseconds / Duration.microsecondsPerSecond;

  @override
  double x(double time) {
    if (time > _seen) {
      _done += math.min(time - _seen, _most);
      _seen = time;
    }
    return math.min(_done / _length, 1);
  }

  @override
  double dx(double time) => 1 / _length;

  @override
  bool isDone(double time) => x(time) >= 1;
}

/// One page and the colour it arrives in. [animation] is the one of its route: it runs while the
/// colour grows, and the page before it stays on screen below until the end of it.
class PageTurn extends StatefulWidget {
  const PageTurn({
    required this.animation,
    required this.ground,
    required this.child,
    super.key,
  });

  final Animation<double> animation;

  /// The colour the page starts with, or null when it starts on plain paper.
  final Color? Function(SiteColors colours) ground;
  final Widget child;

  @override
  State<PageTurn> createState() => _PageTurnState();
}

class _PageTurnState extends State<PageTurn>
    with SingleTickerProviderStateMixin {
  /// Takes the colour away again once the page stands behind it.
  late final AnimationController _open = AnimationController(vsync: this)
    ..addStatusListener(_onOpen);

  bool _started = false;
  bool _hasPage = false;
  bool _covering = false;

  /// The button the colour grows out of. Null is the middle of the window.
  RRect? _from;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      final route = ModalRoute.of(context);
      // Flutter builds a new route once out of sight to measure it, and says it is complete then.
      _covering =
          route != null && (route.offstage || !widget.animation.isCompleted);
      _hasPage = !_covering;
      if (_covering) {
        _from = LastPressed.take();
        widget.animation.addStatusListener(_onCover);
        if (Motion.reduced(context)) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _build());
        }
      }
    } else if (_covering && !_hasPage && widget.animation.isCompleted) {
      // It was left while its colour grew, and is in front again.
      _onCover(AnimationStatus.completed);
    }
  }

  @override
  void didUpdateWidget(PageTurn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      oldWidget.animation.removeStatusListener(_onCover);
      if (_covering && !_hasPage) {
        widget.animation.addStatusListener(_onCover);
      }
    }
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onCover);
    _open.dispose();
    super.dispose();
  }

  void _onCover(AnimationStatus status) {
    if (status.isCompleted && !(ModalRoute.of(context)?.offstage ?? false)) {
      _build();
    }
  }

  /// The window is one still colour now. The page is built and drawn behind it, and the frame after
  /// that starts to show it.
  void _build() {
    // A page that was left again before it was seen is never built.
    if (!mounted || _hasPage || !(ModalRoute.isCurrentOf(context) ?? true)) {
      return;
    }
    widget.animation.removeStatusListener(_onCover);
    setState(() => _hasPage = true);
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        WidgetsBinding.instance
          ..addPostFrameCallback((_) {
            if (mounted) {
              _open.animateWith(SteadyTime(kPageOpen));
            }
          })
          ..scheduleFrame();
      })
      ..scheduleFrame();
  }

  void _onOpen(AnimationStatus status) {
    if (status.isCompleted) {
      setState(() => _covering = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    final colours = context.colors;
    // Nothing on the page keeps running once another page covers it.
    final inFront = ModalRoute.isCurrentOf(context) ?? true;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        if (_hasPage)
          // The pages have no colour of their own between their blocks. It is given here, so it
          // stays in place while the page rises.
          ColoredBox(
            color: colours.bg,
            child: TickerMode(
              enabled: inFront,
              child: PageArrival(
                arriving: _covering,
                child: _Rise(
                  animation: _open,
                  distance: reduced || !_covering ? 0 : kPageRise,
                  child: RepaintBoundary(child: widget.child),
                ),
              ),
            ),
          )
        else
          // The page before shows through here until the colour has covered it.
          const SizedBox.expand(),
        if (_covering)
          _Cover(
            grow: reduced ? kAlwaysCompleteAnimation : widget.animation,
            open: _open,
            from: _from,
            shadow: const Color(0xFF020C16)
                .withValues(alpha: Ground.isNight(context) ? 0.6 : 0.2),
            child: switch (widget.ground(colours)) {
              // The same colour the page itself starts with, so nothing changes under the words when
              // they appear. The top bar follows it too. At night it comes without its light, which
              // would be a flash here. The light comes up with the page.
              final Color colour => Ground(
                color: colour,
                lit: false,
                duration: Duration.zero,
                child: const SizedBox.expand(),
              ),
              null => ColoredBox(color: colours.bg),
            },
          ),
      ],
    );
  }
}

/// Lifts the page into its place. It is moved as a finished picture and never drawn again.
class _Rise extends StatelessWidget {
  const _Rise({
    required this.animation,
    required this.distance,
    required this.child,
  });

  final Animation<double> animation;
  final double distance;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          0,
          distance * (1 - Curves.easeOutCubic.transform(animation.value)),
        ),
        child: child,
      ),
    );
  }
}

/// The colour over the window: it grows out of [from] with [grow] and fades away with [open].
class _Cover extends StatelessWidget {
  const _Cover({
    required this.grow,
    required this.open,
    required this.from,
    required this.shadow,
    required this.child,
  });

  final Animation<double> grow;
  final Animation<double> open;
  final RRect? from;

  final Color shadow;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shape = PopFrom(grow, origin: from);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: FadeTransition(
          opacity: ReverseAnimation(
            // The page shows at once and settles softly, so the window is never empty for long.
            CurvedAnimation(parent: open, curve: Curves.easeOut),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              CustomPaint(painter: PopShadow(shape, color: shadow)),
              ClipRRect(
                clipper: shape,
                child: RepaintBoundary(child: child),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
