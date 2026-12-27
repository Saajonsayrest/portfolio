import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../motion/moved.dart';
import '../../motion/springs.dart';

/// How the phones of one project come into the window and leave it again.
///
/// Every project has a movement of its own, so its phones have a character. All of them follow the
/// same three rules, so the page stays one page:
/// * the phones stand straight and still while they are around the middle of the window, where they
///   are looked at;
/// * they follow the scroll on a spring, the front one first and the others after it;
/// * only the phones move. The block, its colour and its words go with the page.
enum PhoneMove {
  /// WiPray: the phones open like a hand of cards.
  fan,

  /// We Preach: they glide in from the side, one after the other, like the next video.
  glide,

  /// Classic Tech: they hop up and land softly.
  hop,

  /// SmartSikshya: they turn like the pages of a school book.
  page,

  /// The two audio apps: they go up and down like the bars of a player.
  wave;

  static PhoneMove of(String slug) => switch (slug) {
    'wipray' => fan,
    'we-preach' => glide,
    'classic-tech' => hop,
    'smartsikshya' => page,
    _ => wave,
  };

  /// How lively the springs are. A lower number swings more. All of them come to rest softly, and
  /// only the hop has a small swing left that can be seen.
  double get _damping => switch (this) {
    hop => 0.8,
    fan || wave => 0.9,
    glide || page => 1,
  };

  SpringDescription springFor(int fromFront) =>
      SpringDescription.withDampingRatio(
        mass: 1,
        // The ones behind follow a little later.
        stiffness: 120 - fromFront * 26,
        ratio: _damping,
      );

  /// Where a phone of [size] is drawn, from its own place. [away] is 0 in the middle of the window,
  /// 1 when it just comes in at the bottom and -1 when it leaves at the top. [fromFront] is 0 for the
  /// phone in front.
  Matrix4 place(double away, int fromFront, Size size) {
    if (away == 0) {
      return Matrix4.identity();
    }
    final w = size.width;
    final h = size.height;
    final far = away.abs();
    final back = fromFront.toDouble();
    return switch (this) {
      fan => _around(
        Offset(w / 2, h),
        size,
        turn: away * (0.045 - 0.08 * back),
        move: Offset(far * w * 0.18 * back, far * h * 0.03),
      ),
      glide => _around(
        Offset(w / 2, h * 0.7),
        size,
        turn: away * 0.02,
        move: Offset(far * w * (0.2 + 0.16 * back), 0),
      ),
      hop => _around(
        Offset(w / 2, h),
        size,
        turn: away * (fromFront.isEven ? 0.02 : -0.03),
        move: Offset(0, far * h * (0.07 + 0.06 * back)),
      ),
      page => _pageTurn(size, far * (0.4 + 0.1 * back)),
      wave => _around(
        Offset(w / 2, h / 2),
        size,
        turn: 0,
        move: Offset(
          0,
          away * h * (fromFront.isEven ? 0.05 : -0.06) + far * h * 0.03,
        ),
      ),
    };
  }

  static Matrix4 _around(
    Offset hinge,
    Size size, {
    required double turn,
    required Offset move,
  }) => Matrix4.identity()
    ..translateByDouble(hinge.dx + move.dx, hinge.dy + move.dy, 0, 1)
    ..rotateZ(turn)
    ..translateByDouble(-hinge.dx, -hinge.dy, 0, 1);

  /// Turned around its right edge, away from the visitor, so it never comes near the words.
  static Matrix4 _pageTurn(Size size, double angle) => Matrix4.identity()
    ..translateByDouble(size.width, size.height * 0.45, 0, 1)
    ..multiply(
      Matrix4.identity()
        ..setEntry(3, 2, 0.35 / size.width)
        ..rotateY(-angle),
    )
    ..translateByDouble(-size.width, -size.height * 0.45, 0, 1);
}

/// Watches where the phones of a block are in the window and moves them with their [move].
///
/// [builder] gets one number for each of the [count] phones, the one at the back first, as they are
/// drawn. Each goes to a [MovingPhone].
class PhoneStage extends StatefulWidget {
  const PhoneStage({
    required this.move,
    required this.count,
    required this.builder,
    super.key,
  });

  final PhoneMove move;
  final int count;
  final Widget Function(
    BuildContext context,
    List<ValueListenable<double>> away,
  )
  builder;

  @override
  State<PhoneStage> createState() => _PhoneStageState();
}

class _PhoneStageState extends State<PhoneStage> with TickerProviderStateMixin {
  ScrollPosition? _page;
  bool _still = true;
  List<SpringValue> _springs = const <SpringValue>[];

  /// Around the middle of the window nothing moves, this share of the way to each side.
  static const double _calm = 0.2;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = holdStill(context);
    final page = pageAround(context)?.position;
    if (page != _page) {
      _page?.removeListener(_follow);
      _page = page?..addListener(_follow);
    }
    if (_springs.isEmpty) {
      _make();
    }
    // The place in the window is known after the layout. The first time the phones just stand there.
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow(jump: true));
  }

  @override
  void didUpdateWidget(PhoneStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count || oldWidget.move != widget.move) {
      _drop();
      _make();
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow(jump: true));
    }
  }

  void _make() {
    _springs = <SpringValue>[
      for (var i = 0; i < widget.count; i++)
        SpringValue(
          0,
          vsync: this,
          spring: widget.move.springFor(widget.count - 1 - i),
          precision: 0.0006,
        ),
    ];
  }

  void _drop() {
    for (final spring in _springs) {
      spring.dispose();
    }
  }

  @override
  void dispose() {
    _page?.removeListener(_follow);
    _drop();
    super.dispose();
  }

  void _follow({bool jump = false}) {
    if (!mounted) {
      return;
    }
    final away = _still ? 0.0 : _away();
    if (away == null) {
      return;
    }
    for (final spring in _springs) {
      if (jump || _still) {
        spring.jump(away);
      } else {
        spring.target = away;
      }
    }
  }

  /// How far the phones are from the middle of the window, or null before they stand on the page.
  double? _away() {
    final box = context.findRenderObject();
    final frame = Scrollable.maybeOf(
      context,
      axis: Axis.vertical,
    )?.context.findRenderObject();
    if (box is! RenderBox ||
        frame is! RenderBox ||
        !box.attached ||
        !box.hasSize ||
        !frame.hasSize) {
      return null;
    }
    final window = frame.size.height;
    final top = box.localToGlobal(Offset.zero, ancestor: frame).dy;
    final middle = top + box.size.height / 2;
    final reach = (window + box.size.height) / 2;
    final share = ((middle - window / 2) / reach).clamp(-1.0, 1.0);
    final outside = math.max(0, (share.abs() - _calm) / (1 - _calm));
    // Softly out of the calm middle, so nothing starts with a jerk.
    return share.sign * outside * outside * (3 - 2 * outside);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _springs);
}

/// One phone of a [PhoneStage]. It is drawn once and then only moved.
class MovingPhone extends SingleChildRenderObjectWidget {
  const MovingPhone({
    required this.move,
    required this.away,
    required this.fromFront,
    required super.child,
    super.key,
  });

  final PhoneMove move;
  final ValueListenable<double> away;
  final int fromFront;

  @override
  RenderMovingPhone createRenderObject(BuildContext context) =>
      RenderMovingPhone(move, away, fromFront);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderMovingPhone renderObject,
  ) {
    renderObject
      ..move = move
      ..away = away
      ..fromFront = fromFront;
  }
}

class RenderMovingPhone extends RenderMoved {
  RenderMovingPhone(this._move, this._away, this._fromFront);

  PhoneMove _move;
  set move(PhoneMove value) {
    if (value != _move) {
      _move = value;
      markMoved();
    }
  }

  int _fromFront;
  set fromFront(int value) {
    if (value != _fromFront) {
      _fromFront = value;
      markMoved();
    }
  }

  ValueListenable<double> _away;
  set away(ValueListenable<double> value) {
    if (value != _away) {
      if (attached) {
        _away.removeListener(markMoved);
        value.addListener(markMoved);
      }
      _away = value;
      markMoved();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _away.addListener(markMoved);
  }

  @override
  void detach() {
    _away.removeListener(markMoved);
    super.detach();
  }

  @override
  Matrix4 get transformNow => _move.place(_away.value, _fromFront, size);
}
