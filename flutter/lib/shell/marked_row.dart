import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';

import '../design/motion.dart';

/// A row with a soft marker behind the selected child. When another child is selected, the marker
/// slides over to it with a spring, and takes its width on the way.
///
/// The marker is painted by the row itself, so moving it is only a repaint, never a new layout.
class MarkedRow extends StatefulWidget {
  const MarkedRow({
    required this.selected,
    required this.color,
    required this.markerHeight,
    required this.children,
    this.mainAxisSize = MainAxisSize.max,
    super.key,
  });

  /// Which child has the marker. Null hides it.
  final int? selected;
  final Color color;
  final double markerHeight;
  final List<Widget> children;
  final MainAxisSize mainAxisSize;

  /// Quick, and it comes to rest softly, without a swing that can be seen.
  static final SpringDescription spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 260,
    ratio: 0.95,
  );

  @override
  State<MarkedRow> createState() => _MarkedRowState();
}

class _MarkedRowState extends State<MarkedRow> with TickerProviderStateMixin {
  /// Where the marker is: 0 is the first child, 1 the second, and so on.
  late final AnimationController _place = AnimationController.unbounded(
    vsync: this,
    value: (widget.selected ?? 0).toDouble(),
  );
  late final AnimationController _shown = AnimationController(
    vsync: this,
    duration: Motion.base,
    value: widget.selected == null ? 0 : 1,
  );

  @override
  void didUpdateWidget(MarkedRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.selected?.toDouble();
    if (widget.selected == oldWidget.selected) {
      return;
    }
    final still = Motion.reduced(context);
    if (next == null) {
      still ? _shown.value = 0 : _shown.reverse();
      return;
    }
    if (still || _shown.value == 0) {
      // Nothing to slide from, so it appears where it belongs.
      _place.value = next;
    } else {
      _place.animateWith(
        SpringSimulation(
          MarkedRow.spring,
          _place.value,
          next,
          _place.velocity,
          snapToEnd: true,
        ),
      );
    }
    still ? _shown.value = 1 : _shown.forward();
  }

  @override
  void dispose() {
    _place.dispose();
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _MarkedFlex(
      place: _place,
      shown: _shown,
      color: widget.color,
      markerHeight: widget.markerHeight,
      mainAxisSize: widget.mainAxisSize,
      children: widget.children,
    );
  }
}

class _MarkedFlex extends Flex {
  const _MarkedFlex({
    required this.place,
    required this.shown,
    required this.color,
    required this.markerHeight,
    required super.mainAxisSize,
    required super.children,
  }) : super(direction: Axis.horizontal);

  final Animation<double> place;
  final Animation<double> shown;
  final Color color;
  final double markerHeight;

  @override
  RenderFlex createRenderObject(BuildContext context) => RenderMarkedFlex(
    place: place,
    shown: shown,
    color: color,
    markerHeight: markerHeight,
    mainAxisSize: mainAxisSize,
    textDirection: Directionality.of(context),
  );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderMarkedFlex renderObject,
  ) {
    super.updateRenderObject(context, renderObject);
    renderObject
      ..color = color
      ..markerHeight = markerHeight;
  }
}

/// Public only so a test can read where the marker is.
@visibleForTesting
class RenderMarkedFlex extends RenderFlex {
  RenderMarkedFlex({
    required this.place,
    required this.shown,
    required this._color,
    required this._markerHeight,
    super.mainAxisSize,
    super.textDirection,
  });

  /// The state keeps these two for its whole life, so they never change.
  final Animation<double> place;
  final Animation<double> shown;

  Color _color;
  set color(Color next) {
    if (next != _color) {
      _color = next;
      markNeedsPaint();
    }
  }

  double _markerHeight;
  set markerHeight(double next) {
    if (next != _markerHeight) {
      _markerHeight = next;
      markNeedsPaint();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    place.addListener(markNeedsPaint);
    shown.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    place.removeListener(markNeedsPaint);
    shown.removeListener(markNeedsPaint);
    super.detach();
  }

  /// The marker's box in this row, between the two children it is on its way from and to.
  Rect? get marker {
    final boxes = <Rect>[
      for (final child in getChildrenAsList())
        (child.parentData! as FlexParentData).offset & child.size,
    ];
    if (boxes.isEmpty) {
      return null;
    }
    final from = place.value.floor().clamp(
      0,
      boxes.length > 1 ? boxes.length - 2 : 0,
    );
    final to = (from + 1).clamp(0, boxes.length - 1);
    final box = Rect.lerp(boxes[from], boxes[to], place.value - from)!;
    return Rect.fromCenter(
      center: box.center,
      width: box.width,
      height: _markerHeight,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final box = marker;
    final seen = Curves.easeOut.transform(shown.value);
    if (box != null && seen > 0) {
      final size = 0.7 + 0.3 * seen;
      final drawn = Rect.fromCenter(
        center: box.center + offset,
        width: box.width * size,
        height: box.height * size,
      );
      context.canvas.drawRRect(
        RRect.fromRectAndRadius(drawn, Radius.circular(drawn.height / 2)),
        Paint()..color = _color.withValues(alpha: _color.a * seen),
      );
    }
    super.paint(context, offset);
  }
}
