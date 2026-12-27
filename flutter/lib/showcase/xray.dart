import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../design/breakpoints.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import '../widgets/sticky_box.dart';
import 'xray_labels.dart';

/// The one switch for x-ray mode. Set it to `false` and the footer switch, the palette action
/// and every label disappear (plan/06-tasks.md, phase 6).
const bool kXray = true;

/// Is x-ray mode on? Off on every visit, and never saved.
class XrayController extends ValueNotifier<bool> {
  XrayController() : super(false);

  void toggle() => value = !value;
}

/// Makes the controller reachable with `XrayScope.maybeOf(context)`. A widget that reads it
/// rebuilds when x-ray mode turns on or off.
class XrayScope extends InheritedNotifier<XrayController> {
  const XrayScope({
    required XrayController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  /// Null outside the scope, and always null while [kXray] is false.
  static XrayController? maybeOf(BuildContext context) => kXray
      ? context.dependOnInheritedWidgetOfExactType<XrayScope>()?.notifier
      : null;

  /// Reads the controller without rebuilding when it changes.
  static XrayController? peek(BuildContext context) => kXray
      ? context.getInheritedWidgetOfExactType<XrayScope>()?.notifier
      : null;
}

/// Wraps one section of the site. With x-ray mode on it draws a thin outline and a small label
/// that names the widgets the section is built from. With it off it adds nothing visible and does
/// not touch the section's layout.
///
/// The words come from [Xray] in `xray_labels.dart`, written by hand beside each section, and
/// a test checks that every name in them is used in the file they point to.
class XrayLabel extends StatelessWidget {
  const XrayLabel({
    required this.entry,
    required this.child,
    this.corner = Alignment.topLeft,
    super.key,
  });

  final XrayEntry entry;
  final Widget child;

  /// `Alignment.topLeft` or `Alignment.bottomLeft`.
  final Alignment corner;

  @override
  Widget build(BuildContext context) {
    final controller = XrayScope.maybeOf(context);
    if (controller == null) {
      return child;
    }
    final on = controller.value;
    // The section is always the first child of the same Stack, so turning x-ray mode on or off
    // never rebuilds its state.
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: <Widget>[
        child,
        if (on)
          Positioned.fill(
            child: IgnorePointer(
              child: _Outline(entry: entry, corner: corner),
            ),
          ),
      ],
    );
  }
}

class _Outline extends StatelessWidget {
  const _Outline({required this.entry, required this.corner});

  final XrayEntry entry;
  final Alignment corner;

  /// How far the label stands outside the outline: its own height for one line and a small gap.
  static const double _outside = 30;

  @override
  Widget build(BuildContext context) {
    // The full width is given and the label is aligned inside it. A long label then wraps instead
    // of running off a phone.
    final label = Align(
      alignment: Alignment.topLeft,
      heightFactor: 1,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: _Tag(entry.label),
        ),
      ),
    );
    final Widget placed;
    if (entry == Xray.topBar) {
      // Nothing can stand above the bar at the top of the window.
      placed = Positioned(left: 0, right: 0, bottom: -_outside, child: label);
    } else if (corner.y > 0) {
      placed = Positioned(left: 0, right: 0, bottom: 6, child: label);
    } else {
      // Just above the outline, in the space between two sections, so it does not cover the words
      // of the section. When that place leaves the window it waits under the top bar until the
      // section has gone past, so the section being read is always named.
      placed = Positioned(
        left: 0,
        right: 0,
        top: -_outside,
        bottom: 0,
        child: RepaintBoundary(
          child: StickyBox(top: context.layout.topBarHeight + 30, child: label),
        ),
      );
    }
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        const Positioned.fill(child: CustomPaint(painter: _OutlinePainter())),
        placed,
      ],
    );
  }
}

/// A line in the light blue of the site with a dark edge on both sides. One of the two can be seen
/// on every ground: the paper, a bright block, a deep block and a screenshot.
class _OutlinePainter extends CustomPainter {
  const _OutlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(2),
      const Radius.circular(12),
    );
    final pen = Paint()..style = PaintingStyle.stroke;
    canvas
      ..drawRRect(
        box,
        pen
          ..strokeWidth = 4
          ..color = SiteColors.ink.withValues(alpha: 0.7),
      )
      ..drawRRect(
        box,
        pen
          ..strokeWidth = 2
          ..color = SiteColors.popFill,
      );
  }

  @override
  bool shouldRepaint(_OutlinePainter oldDelegate) => false;
}

/// Small words on ink with a light edge. The same on every ground and in both themes, because it
/// belongs to the x-ray mode and not to the section under it.
class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: SiteColors.ink,
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: SiteColors.popFill),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      child: Text(
        text,
        style: context.type.label.copyWith(
          fontSize: 12,
          height: 1.25,
          color: SiteColors.popFill,
          // Numbers of one width, so the frame time does not shake while it changes.
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
    ),
  );
}

/// Whether the frame-time box reads the engine's timings. Tests that take a picture turn this
/// off, because a real frame time is different on every run and would change the picture.
bool xrayMeasureFrames = true;

/// How the last frames went, read from the engine's own timings.
class FrameStats {
  const FrameStats({
    required this.total,
    required this.build,
    required this.raster,
  });

  /// Milliseconds, an average over the latest frames.
  final double total;
  final double build;
  final double raster;

  String get text =>
      'Frame ${total.toStringAsFixed(1)} ms   '
      'build ${build.toStringAsFixed(1)}   raster ${raster.toStringAsFixed(1)}';
}

/// A small corner readout of the frame time. It listens to the engine only while it is on
/// screen, and it redraws at most twice a second, so it adds almost no work of its own.
class XrayFrameTime extends StatefulWidget {
  const XrayFrameTime({super.key});

  /// How often the number may change, in microseconds.
  static const int refreshMicros = 500000;

  /// How many frames the average runs over.
  static const int window = 30;

  @override
  State<XrayFrameTime> createState() => _XrayFrameTimeState();
}

class _XrayFrameTimeState extends State<XrayFrameTime> {
  final ValueNotifier<FrameStats?> _stats = ValueNotifier<FrameStats?>(null);
  final List<FrameTiming> _recent = <FrameTiming>[];
  int _lastShown = -XrayFrameTime.refreshMicros;
  late final bool _listening = xrayMeasureFrames;

  @override
  void initState() {
    super.initState();
    if (_listening) {
      SchedulerBinding.instance.addTimingsCallback(_onTimings);
    }
  }

  @override
  void dispose() {
    if (_listening) {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    }
    _stats.dispose();
    super.dispose();
  }

  void _onTimings(List<FrameTiming> timings) {
    _recent.addAll(timings);
    if (_recent.length > XrayFrameTime.window) {
      _recent.removeRange(0, _recent.length - XrayFrameTime.window);
    }
    final now = timings.last.timestampInMicroseconds(
      FramePhase.rasterFinishWallTime,
    );
    if (now - _lastShown < XrayFrameTime.refreshMicros) {
      return;
    }
    _lastShown = now;
    double average(Duration Function(FrameTiming) pick) =>
        _recent.map((t) => pick(t).inMicroseconds).reduce((a, b) => a + b) /
        _recent.length /
        1000;
    _stats.value = FrameStats(
      total: average((t) => t.totalSpan),
      build: average((t) => t.buildDuration),
      raster: average((t) => t.rasterDuration),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ValueListenableBuilder<FrameStats?>(
          valueListenable: _stats,
          builder: (context, stats, _) =>
              _Tag(stats?.text ?? 'Frame time, waiting for a frame'),
        ),
      ),
    );
  }
}
