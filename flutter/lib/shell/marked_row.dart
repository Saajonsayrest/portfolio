import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';

import '../design/motion.dart';
import '../design/tokens.dart';
import '../widgets/glass_drop.dart';

/// A row with a [GlassDrop] behind the selected child, the marker. When another child is selected, the marker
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
    this.onPick,
    this.move,
    this.lift = 0,
    super.key,
  });

  /// Which child has the marker. Null hides it.
  final int? selected;

  /// How far the marker rises out of the pane, 0 to 1: under a mouse, see [GlassDrop.paint].
  final double lift;

  /// How the marker goes over to another child. Null is [spring].
  final SpringDescription? move;

  /// With it a finger can slide over the row: the marker goes with it, and the child it is let go on
  /// is picked.
  final ValueChanged<int>? onPick;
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
      _slideTo(next);
    }
    still ? _shown.value = 1 : _shown.forward();
  }

  void _slideTo(double next) => _place.animateWith(
    SpringSimulation(
      widget.move ?? MarkedRow.spring,
      _place.value,
      next,
      _place.velocity,
      snapToEnd: true,
    ),
  );

  // The finger that slides over the row.

  final GlobalKey _row = GlobalKey(debugLabel: 'Marked row');

  void _slide(Offset finger) {
    final row = _row.currentContext?.findRenderObject();
    if (row is RenderMarkedFlex) {
      _place.value = row.placeAt(finger.dx);
      _shown.forward();
    }
  }

  void _letGo() {
    final picked = _place.value.round();
    _slideTo(picked.toDouble());
    if (picked != widget.selected) {
      widget.onPick!(picked);
    }
  }

  void _giveUp() {
    final own = widget.selected;
    if (own == null) {
      _shown.reverse();
    } else {
      _slideTo(own.toDouble());
    }
  }

  @override
  void dispose() {
    _place.dispose();
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final row = _MarkedFlex(
      key: _row,
      place: _place,
      shown: _shown,
      drop: GlassDrop(body: widget.color, night: context.colors.isDark),
      lift: widget.lift,
      markerHeight: widget.markerHeight,
      mainAxisSize: widget.mainAxisSize,
      children: widget.children,
    );
    if (widget.onPick == null) {
      return row;
    }
    return GestureDetector(
      excludeFromSemantics: true,
      onHorizontalDragStart: (drag) => _slide(drag.localPosition),
      onHorizontalDragUpdate: (drag) => _slide(drag.localPosition),
      onHorizontalDragEnd: (_) => _letGo(),
      onHorizontalDragCancel: _giveUp,
      child: row,
    );
  }
}

class _MarkedFlex extends Flex {
  const _MarkedFlex({
    required this.place,
    required this.shown,
    required this.drop,
    required this.lift,
    required this.markerHeight,
    required super.mainAxisSize,
    required super.children,
    super.key,
  }) : super(direction: Axis.horizontal);

  final AnimationController place;
  final Animation<double> shown;
  final GlassDrop drop;
  final double lift;
  final double markerHeight;

  @override
  RenderFlex createRenderObject(BuildContext context) => RenderMarkedFlex(
    place: place,
    shown: shown,
    drop: drop,
    lift: lift,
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
      ..drop = drop
      ..lift = lift
      ..markerHeight = markerHeight;
  }
}

/// Public only so a test can read where the marker is.
@visibleForTesting
class RenderMarkedFlex extends RenderFlex {
  RenderMarkedFlex({
    required this.place,
    required this.shown,
    required this._drop,
    required this._lift,
    required this._markerHeight,
    super.mainAxisSize,
    super.textDirection,
  });

  /// The state keeps these two for its whole life, so they never change.
  final AnimationController place;
  final Animation<double> shown;

  /// Which place, counted in children, stands at [dx].
  double placeAt(double dx) {
    final middles = <double>[
      for (final child in getChildrenAsList())
        (child.parentData! as FlexParentData).offset.dx + child.size.width / 2,
    ];
    if (middles.length < 2 || dx <= middles.first) {
      return 0;
    }
    for (var i = 1; i < middles.length; i++) {
      if (dx < middles[i]) {
        return i - (middles[i] - dx) / (middles[i] - middles[i - 1]);
      }
    }
    return middles.length - 1;
  }

  GlassDrop _drop;
  set drop(GlassDrop next) {
    if (next != _drop) {
      _drop = next;
      markNeedsPaint();
    }
  }

  double _lift;
  set lift(double next) {
    if (next != _lift) {
      _lift = next;
      markNeedsPaint();
    }
  }

  /// How much larger the marker is on each side when it is lifted.
  static const double _rise = 3;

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
    return GlassDrop.pulled(
      Rect.fromCenter(
        center: box.center,
        width: box.width,
        height: _markerHeight,
      ).inflate(_rise * _lift),
      place.isAnimating ? place.velocity : 0,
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
      _drop.paint(context.canvas, drawn, shown: seen, lift: _lift);
    }
    super.paint(context, offset);
  }
}
