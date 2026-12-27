import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/motion.dart';
import '../../design/shape.dart';
import '../../widgets/pressable.dart';
import 'case_screens.dart';

/// The screens as a row to swipe, for a phone, a tablet and a very flat window. The next one
/// looks in from the edge, a swipe stops with a phone at the margin, and the row runs under both
/// edges of the block. A mouse drags it. A click, or Tab and Enter, brings a phone to the front.
///
/// When all of them fit there is nothing to swipe, and they are plain pictures.
class ScreenRail extends StatefulWidget {
  const ScreenRail({required this.project, super.key});

  final Project project;

  /// Outer width of one frame in this window.
  static double frameWidth(Project project, SiteLayout layout) {
    // Never taller than what is free between the top bar and the bar at the bottom.
    final free = layout.isShort
        ? layout.height * 0.76
        : layout.height - layout.topBarHeight - layout.bottomBarHeight - 40;
    final wanted = layout.isCompact ? layout.width * 0.68 : 300.0;
    return math.min(
      math.min(wanted, project.widestShot),
      math.max(120, project.shotWidth(free)),
    );
  }

  /// Space between two frames.
  static double gapOn(SiteLayout layout) => layout.isCompact ? 16 : 24;

  @override
  State<ScreenRail> createState() => _ScreenRailState();
}

class _ScreenRailState extends State<ScreenRail> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _show(int index, double stride) {
    final target = math.min(
      index * stride,
      _controller.position.maxScrollExtent,
    );
    if (Motion.reduced(context)) {
      _controller.jumpTo(target);
    } else {
      _controller.animateTo(
        target,
        duration: Motion.slow,
        curve: Motion.standard,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final project = widget.project;
    final count = project.screenshots.length;
    final width = ScreenRail.frameWidth(project, layout);
    final gap = ScreenRail.gapOn(layout);
    final stride = width + gap;
    final room = caseRoom(layout);
    final margin = (layout.width - blockInset(layout) * 2 - room) / 2;

    if (CutScreens.rowWidth(count, width, gap) <= room) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: margin),
        child: ScreenRow(project: project, width: width, gap: gap),
      );
    }

    return SizedBox(
      height: project.shotHeight(width),
      child: ScrollConfiguration(
        // The browser's own rule lets only a finger drag. Here a mouse may too.
        behavior: ScrollConfiguration.of(context)
            .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
        child: SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          physics: _StopAtPhone(
            stride: stride,
            parent: const BouncingScrollPhysics(),
          ),
          padding: EdgeInsets.symmetric(horizontal: margin),
          child: Row(
            children: <Widget>[
              for (var i = 0; i < count; i++)
                Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : gap),
                  child: Pressable(
                    onPressed: () => _show(i, stride),
                    semanticLabel: project.shotLabel(i),
                    focusRadius: project.shotRadius(width),
                    builder: (context, states) =>
                        CaseShot(project: project, index: i, width: width),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// All screens of a project whole and side by side, as plain pictures.
class ScreenRow extends StatelessWidget {
  const ScreenRow({
    required this.project,
    required this.width,
    required this.gap,
    super.key,
  });

  final Project project;

  /// Outer width of one frame.
  final double width;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (var i = 0; i < project.screenshots.length; i++)
          Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : gap),
            child: Semantics(
              container: true,
              image: true,
              label: project.shotLabel(i),
              child: CaseShot(project: project, index: i, width: width),
            ),
          ),
      ],
    );
  }
}

/// A swipe ends with a phone at the left margin, the way a gallery on a phone does.
class _StopAtPhone extends ScrollPhysics {
  const _StopAtPhone({required this.stride, super.parent});

  /// From the left edge of one phone to the left edge of the next.
  final double stride;

  @override
  _StopAtPhone applyTo(ScrollPhysics? ancestor) =>
      _StopAtPhone(stride: stride, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    var phone = position.pixels / stride;
    if (velocity > tolerance.velocity) {
      phone += 0.5;
    } else if (velocity < -tolerance.velocity) {
      phone -= 0.5;
    }
    final target = (phone.roundToDouble() * stride)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    if ((target - position.pixels).abs() < tolerance.distance) {
      return null;
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}
