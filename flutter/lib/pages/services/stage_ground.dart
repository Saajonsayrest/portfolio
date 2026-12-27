import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/motion.dart';
import '../../design/project_colour.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../widgets/pop_from.dart';
import 'stage_tabs.dart';

/// The app where he did each kind of work. The block takes its colour. The first one has no app of
/// its own, because it is about a new one, so it stands on Flutter blue.
const Map<String, String> _colourOf = <String, String>{
  'migration': 'wipray',
  'playback': 'we-preach',
  'payments': 'ncash',
  'release': 'classic-tech',
  'white-label': 'smartsikshya',
};

/// The colour of the block while service [index] is picked. [context] is the page and not the block.
/// The first colour is also in router/page_ground.dart.
Color stageGroundOf(BuildContext context, int index) {
  final app = _colourOf[services[index].id];
  return app == null ? context.colors.heroGround : projectGroundOf(app);
}

/// The large block of the stage, in the colour of the picked service.
///
/// By day a new colour grows out of the name that was picked, as a quiet sheet with a soft shadow,
/// the same way a new page grows out of its button. At night the block stays dark, and only the
/// light behind the phone turns slowly to the new colour.
class StageGround extends StatefulWidget {
  const StageGround({required this.model, required this.child, super.key});

  final StageModel model;
  final Widget child;

  static const Duration sheet = Duration(milliseconds: 640);

  /// The words turn from dark to light or back while the sheet passes under them.
  static const Duration words = Duration(milliseconds: 300);
  static const Duration night = Duration(milliseconds: 760);

  @override
  State<StageGround> createState() => _StageGroundState();
}

/// One colour on its way over the block.
class _Sheet {
  _Sheet(this.service, this.grow, RRect? origin)
    : shape = PopFrom(grow, origin: origin);

  final int service;
  final AnimationController grow;
  final PopFrom shape;
}

class _StageGroundState extends State<StageGround>
    with TickerProviderStateMixin {
  final GlobalKey _block = GlobalKey(debugLabel: 'Stage block');

  late int _picked;

  /// The colour that still fills the block under the sheets.
  late int _under;
  final List<_Sheet> _sheets = <_Sheet>[];

  @override
  void initState() {
    super.initState();
    _picked = _under = widget.model.value;
    widget.model.addListener(_onPick);
  }

  void _onPick() {
    final next = widget.model.value;
    if (next == _picked) {
      return;
    }
    if (Motion.reduced(context) || Ground.isNight(context)) {
      setState(() {
        _dropTo(_sheets.length);
        _picked = _under = next;
      });
      return;
    }
    final sheet = _Sheet(
      next,
      AnimationController(vsync: this, duration: StageGround.sheet),
      _rowOf(next),
    );
    setState(() {
      _picked = next;
      _sheets.add(sheet);
    });
    // The new words and the new scene are built in this frame. The sheet starts in the next one.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_sheets.contains(sheet)) {
        unawaited(sheet.grow.forward().then((_) => _arrived(sheet)));
      }
    });
  }

  void _arrived(_Sheet sheet) {
    final at = _sheets.indexOf(sheet);
    if (mounted && at >= 0) {
      setState(() {
        _under = sheet.service;
        _dropTo(at + 1);
      });
    }
  }

  void _dropTo(int count) {
    for (final sheet in _sheets.take(count)) {
      sheet.grow.dispose();
    }
    _sheets.removeRange(0, count);
  }

  /// Where the name of service [index] stands in the block, or null when it is not there.
  RRect? _rowOf(int index) {
    final row = widget.model.rows[index].currentContext?.findRenderObject();
    final block = _block.currentContext?.findRenderObject();
    if (row is! RenderBox || !row.hasSize || block is! RenderBox) {
      return null;
    }
    var rect = MatrixUtils.transformRect(
      row.getTransformTo(null),
      Offset.zero & row.size,
    ).shift(-block.localToGlobal(Offset.zero));
    // A pill can stand outside of the window. Then the sheet comes from that edge.
    const seen = 24.0;
    if (rect.left > block.size.width - seen) {
      rect = rect.shift(Offset(block.size.width - seen - rect.left, 0));
    } else if (rect.right < seen) {
      rect = rect.shift(Offset(seen - rect.right, 0));
    }
    return RRect.fromRectAndRadius(
      rect,
      Radius.circular(math.min(24, rect.shortestSide / 2)),
    );
  }

  @override
  void dispose() {
    widget.model.removeListener(_onPick);
    _dropTo(_sheets.length);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final night = Ground.isNight(context);
    return Padding(
      padding: EdgeInsets.all(blockInset(layout)),
      child: Ground(
        color: stageGroundOf(context, _picked),
        borderRadius: BorderRadius.circular(Corners.block(layout)),
        duration: night ? StageGround.night : StageGround.words,
        child: Stack(
          key: _block,
          children: <Widget>[
            if (_sheets.isNotEmpty && !night)
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        _Colour(stageGroundOf(context, _under)),
                        for (final sheet in _sheets) ...<Widget>[
                          CustomPaint(
                            painter: PopShadow(
                              sheet.shape,
                              color: const Color(0x3306182A),
                            ),
                          ),
                          ClipRRect(
                            clipper: sheet.shape,
                            child: _Colour(
                              stageGroundOf(context, sheet.service),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            widget.child,
          ],
        ),
      ),
    );
  }
}

/// A colour with the soft light that every [Ground] has by day.
class _Colour extends StatelessWidget {
  const _Colour(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: DecoratedBox(
      decoration: BoxDecoration(gradient: groundLight(color)),
    ),
  );
}
