import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../content/copy.dart';
import '../../design/motion.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../showcase/studio_clock.dart';
import '../../showcase/studio_glyph.dart';
import '../../widgets/glass_drop.dart';
import '../../widgets/pressable.dart';
import 'stage_tabs.dart';

/// Whether the stage may move on by itself. With reduced motion it never does.
bool canTour(BuildContext context) =>
    !studioHoldStill && !Motion.reduced(context);

/// Everything on the stage that a visitor can use stands in one of these. The first touch, a mouse
/// that moves over it, or the keyboard focus ends the tour.
class StageHands extends StatelessWidget {
  const StageHands({required this.model, required this.child, super.key});

  final StageModel model;
  final Widget child;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onFocusChange: (focused) {
      if (focused) {
        model.touch();
      }
    },
    child: MouseRegion(
      opaque: false,
      // Not onEnter: the page can open under a mouse that is not used.
      onHover: (_) => model.touch(),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => model.touch(),
        child: child,
      ),
    ),
  );
}

/// The thin line under the picked service. It fills up while the tour runs, and when it is full the
/// next service comes. Without a tour there is no line.
class TourLine extends StatefulWidget {
  const TourLine({required this.model, required this.color, super.key});

  final StageModel model;
  final Color color;

  /// How long the tour stays on one service.
  static const Duration each = Duration(seconds: 7);

  @override
  State<TourLine> createState() => _TourLineState();
}

class _TourLineState extends State<TourLine>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);

  /// 0 to 1.
  final ValueNotifier<double> _fill = ValueNotifier<double>(0);
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    widget.model.touring.addListener(_follow);
    _follow();
  }

  void _follow() {
    _ticker.stop();
    _fill.value = 0;
    _last = Duration.zero;
    if (widget.model.touring.value) {
      unawaited(_ticker.start());
    }
  }

  void _onTick(Duration now) {
    final step = now - _last;
    _last = now;
    // The clock goes on while the stage is off screen or the tab is hidden. That time does not
    // count, or the next service would come the moment the visitor is back.
    if (step > const Duration(milliseconds: 250)) {
      return;
    }
    final full =
        _fill.value + step.inMicroseconds / TourLine.each.inMicroseconds;
    _fill.value = math.min(full, 1);
    if (full >= 1) {
      _ticker.stop();
      widget.model.step(1);
    }
  }

  @override
  void dispose() {
    widget.model.touring.removeListener(_follow);
    _ticker.dispose();
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: widget.model.touring,
    builder: (context, touring, line) =>
        touring ? line! : const SizedBox.shrink(),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(Corners.full),
      child: ColoredBox(
        color: widget.color.withValues(alpha: 0.24),
        // Its own layer, so only the scale of a finished line changes.
        child: AnimatedBuilder(
          animation: _fill,
          builder: (context, child) => Transform.scale(
            scaleX: _fill.value,
            alignment: Alignment.centerLeft,
            child: child,
          ),
          child: RepaintBoundary(
            child: ColoredBox(
              color: widget.color,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Stops the tour, and starts it again. The only thing on the stage that does not end it by being
/// focused, so the keyboard and a screen reader have a real switch.
class TourButton extends StatelessWidget {
  const TourButton({required this.model, super.key});

  final StageModel model;

  static const double size = 48;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: model.touring,
    // A node of its own, or its name would run into the text beside it.
    builder: (context, touring, _) => Semantics(
      container: true,
      label: touring ? ServicesCopy.pauseTour : ServicesCopy.playTour,
      child: Pressable(
        onPressed: model.toggleTour,
        focusRadius: 18,
        builder: (context, states) {
          final c = context.colors;
          return PressMotion(
            states: states,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: quietFill(c, active: states.active),
                shape: BoxShape.circle,
              ),
              child: GlassHover.lit(
                on: states.active,
                fill: quietFill(c),
                child: Center(
                  child: StudioGlyph(
                    touring ? GlyphKind.pause : GlyphKind.play,
                    color: c.text,
                    size: 17,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
