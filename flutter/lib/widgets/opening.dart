import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../motion/moved.dart';

/// How narrow the letters are before they open, as a share of their full width.
const double _closed = 0.5;

/// Letters that open from narrow to their full width while the page scrolls, which is the mark of this
/// site: every large title is stretched to its line (see `StretchTitle`).
///
/// The words are drawn once and only stretched, so it costs no more than moving them. The same place
/// on the page always shows the same width.
class OpensWithScroll extends SingleChildRenderObjectWidget {
  const OpensWithScroll({required super.child, super.key});

  @override
  RenderOpening createRenderObject(BuildContext context) =>
      RenderOpening()..follow(pageAround(context), MediaQuery.sizeOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderOpening renderObject) =>
      renderObject.follow(pageAround(context), MediaQuery.sizeOf(context));
}

class RenderOpening extends RenderMoved with FollowsScroll {
  /// Where in the window the letters begin to open and where they are done, from its top.
  static const double _from = 0.97;
  static const double _to = 0.6;

  @override
  double progressAt(double place, double pixels, ScrollPosition position) {
    final at = (place - pixels) / position.viewportDimension;
    final share = ((_from - at) / (_from - _to)).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(share);
  }

  @override
  double get finished => 1;

  @override
  void markProgress() => markMoved();

  @override
  OffsetLayer updateCompositedLayer({required OffsetLayer? oldLayer}) {
    readProgress();
    return super.updateCompositedLayer(oldLayer: oldLayer);
  }

  @override
  Matrix4 get transformNow =>
      Matrix4.diagonal3Values(_closed + (1 - _closed) * progressNow(), 1, 1);
}

/// The same for words that come when it is their turn: each time [front] becomes [index].
class OpensInTurn extends StatefulWidget {
  const OpensInTurn({
    required this.front,
    required this.index,
    required this.child,
    super.key,
  });

  final ValueListenable<int> front;
  final int index;
  final Widget child;

  @override
  State<OpensInTurn> createState() => _OpensInTurnState();
}

class _OpensInTurnState extends State<OpensInTurn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 680),
    value: 1,
  );

  // The words before it fade out first.
  late final Animation<double> _width = CurvedAnimation(
    parent: _open,
    curve: const Interval(0.16, 1, curve: Cubic(0.16, 1, 0.3, 1)),
  );

  @override
  void initState() {
    super.initState();
    widget.front.addListener(_onFront);
  }

  @override
  void didUpdateWidget(OpensInTurn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.front != widget.front) {
      oldWidget.front.removeListener(_onFront);
      widget.front.addListener(_onFront);
    }
  }

  void _onFront() {
    if (widget.front.value != widget.index || holdStill(context)) {
      _open.value = 1;
    } else {
      _open.forward(from: 0);
    }
  }

  @override
  void dispose() {
    widget.front.removeListener(_onFront);
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MatrixTransition(
    animation: _width,
    alignment: Alignment.centerLeft,
    onTransform: (share) =>
        Matrix4.diagonal3Values(_closed + (1 - _closed) * share, 1, 1),
    child: RepaintBoundary(child: widget.child),
  );
}
