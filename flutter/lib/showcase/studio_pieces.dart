import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../content/copy.dart';
import '../design/motion.dart';
import '../design/shape.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import '../widgets/reveal.dart';
import 'build_tab.dart';
import 'studio_app.dart';
import 'studio_clock.dart';
import 'studio_glyph.dart';
import 'studio_phone.dart';
import 'studio_remote.dart';
import 'studio_style.dart';
import 'studio_widgets.dart';
import 'watch_tab.dart';

/// One real part of a scene that stands outside the phone, larger than on its screen.
class _Piece {
  const _Piece(
    this.size,
    this.child, {
    required this.left,
    required this.at,
    this.turn = 0,
    this.act,
    this.value = 0,
  });

  final Size size;
  final Widget child;

  /// On the left edge of the phone or on the right one.
  final bool left;

  /// How far down its middle stands, 0 to 1 of the part of the phone that can be seen.
  final double at;

  /// Degrees.
  final double turn;

  /// What a tap on it does in the scene. Null only lets it sink.
  final StudioAct? act;
  final int value;
}

/// The large pieces, for a stage with room beside the phone.
List<_Piece> _largePieces(DemoScene scene) => switch (scene) {
  DemoScene.build => <_Piece>[
    _Piece(
      const Size(168, 160),
      const _Phones(),
      left: true,
      at: 0.32,
      act: StudioAct.build,
      value: AppPart.bar.index,
    ),
    _Piece(
      const Size(164, 60),
      const _Chat(size: 18.5),
      left: true,
      at: 0.72,
      turn: -3,
      act: StudioAct.build,
      value: AppPart.message.index,
    ),
    _Piece(
      const Size(92, 92),
      _Icon(StudioStyle.orbit, size: 92),
      left: false,
      at: 0.44,
      turn: 6,
      act: StudioAct.build,
      value: AppPart.header.index,
    ),
  ],
  DemoScene.move => const <_Piece>[
    _Piece(Size(184, 88), _Moved(), left: true, at: 0.26, turn: -3),
    _Piece(Size(148, 140), _Features(), left: true, at: 0.64, turn: 2),
    _Piece(Size(88, 88), _Feature(), left: false, at: 0.42, turn: 5),
  ],
  DemoScene.player => const <_Piece>[
    _Piece(
      Size(104, 104),
      _Play(size: 104),
      left: true,
      at: 0.24,
      act: StudioAct.play,
    ),
    _Piece(
      Size(224, 62),
      _Weak(),
      left: true,
      at: 0.52,
      turn: -2,
      act: StudioAct.weak,
    ),
    _Piece(Size(104, 76), _Sound(), left: false, at: 0.36, turn: 5),
  ],
  DemoScene.pay => const <_Piece>[
    _Piece(
      Size(176, 112),
      _Card(),
      left: true,
      at: 0.27,
      turn: -6,
      act: StudioAct.pay,
    ),
    _Piece(
      Size(194, 72),
      _Row(
        glyph: GlyphKind.renew,
        title: StudioCopy.plan,
        line: StudioCopy.renews,
      ),
      left: true,
      at: 0.72,
      turn: 2,
    ),
    _Piece(Size(112, 54), _Paid(), left: false, at: 0.22, turn: 4),
  ],
  DemoScene.release => const <_Piece>[
    _Piece(
      Size(108, 108),
      _Ring(size: 108),
      left: true,
      at: 0.24,
      act: StudioAct.release,
    ),
    _Piece(Size(192, 72), _BuildRow(), left: true, at: 0.6, turn: -2),
    _Piece(Size(108, 148), _StoreTile(), left: false, at: 0.42, turn: 4),
  ],
  DemoScene.brands => <_Piece>[
    for (final (i, (left, at, turn)) in const <(bool, double, double)>[
      (true, 0.2, -6),
      (true, 0.45, 5),
      (true, 0.7, -4),
      (false, 0.42, 6),
    ].indexed)
      _Piece(
        const Size(92, 92),
        _Icon(StudioStyle.brands[i], size: 92),
        left: left,
        at: at,
        turn: turn,
        act: StudioAct.brand,
        value: i,
      ),
  ],
};

/// Two small ones for a phone, where they stand half over the edge.
List<_Piece> _smallPieces(DemoScene scene) => switch (scene) {
  DemoScene.build => <_Piece>[
    _Piece(
      const Size(68, 66),
      const _Phones(),
      left: true,
      at: 0.6,
      act: StudioAct.build,
      value: AppPart.bar.index,
    ),
    _Piece(
      const Size(58, 46),
      const _Chat(),
      left: false,
      at: 0.36,
      turn: 4,
      act: StudioAct.build,
      value: AppPart.message.index,
    ),
  ],
  DemoScene.move => <_Piece>[
    _Piece(
      const Size(58, 58),
      _Icon(StudioStyle.tideBefore, size: 58, framed: true),
      left: true,
      at: 0.42,
      turn: -6,
    ),
    _Piece(
      const Size(58, 58),
      _Icon(StudioStyle.tide, size: 58, framed: true),
      left: false,
      at: 0.42,
      turn: 6,
    ),
  ],
  DemoScene.player => const <_Piece>[
    _Piece(
      Size(64, 64),
      _Play(size: 64),
      left: true,
      at: 0.27,
      act: StudioAct.play,
    ),
    _Piece(Size(62, 50), _Sound(small: true), left: false, at: 0.3, turn: 5),
  ],
  DemoScene.pay => const <_Piece>[
    _Piece(
      Size(70, 48),
      _Card(small: true),
      left: true,
      at: 0.26,
      turn: -8,
      act: StudioAct.pay,
    ),
    _Piece(Size(56, 56), _Paid(small: true), left: false, at: 0.62, turn: 4),
  ],
  DemoScene.release => <_Piece>[
    _Piece(
      const Size(58, 58),
      _Icon(StudioStyle.fern, size: 58, framed: true),
      left: true,
      at: 0.42,
      turn: -6,
    ),
    const _Piece(
      Size(66, 66),
      _Ring(size: 66),
      left: false,
      at: 0.2,
      act: StudioAct.release,
    ),
  ],
  DemoScene.brands => <_Piece>[
    for (final (brand, left, at, turn) in const <(int, bool, double, double)>[
      (1, true, 0.32, -6),
      (2, false, 0.52, 6),
    ])
      _Piece(
        const Size(58, 58),
        _Icon(StudioStyle.brands[brand], size: 58),
        left: left,
        at: at,
        turn: turn,
        act: StudioAct.brand,
        value: brand,
      ),
  ],
};

/// The pieces of the open scene around the phone. When another scene opens, the old ones go back
/// toward the phone and the new ones come out of it, one after the other. All of it is short and
/// calm: a small way, a fade, and no swing at the end.
///
/// The size of this widget is the whole space around the phone, and [phone] is where the phone
/// stands in it. A piece never goes out of that space. It is a second way to controls that are on
/// the screen anyway, so the keyboard and a screen reader skip it.
class StudioPieces extends StatefulWidget {
  const StudioPieces({
    required this.scene,
    required this.remote,
    required this.phone,
    required this.size,
    this.small = false,
    this.night = false,
    super.key,
  });

  final DemoScene scene;
  final StudioRemote remote;
  final Rect phone;
  final Size size;
  final bool small;

  /// Whether the phone is in its dark mode. The pieces are, too.
  final bool night;

  @override
  State<StudioPieces> createState() => _StudioPiecesState();
}

class _StudioPiecesState extends State<StudioPieces>
    with SingleTickerProviderStateMixin {
  static const double _seconds = 1.5;

  /// Seconds since the scene opened. It runs only until the last piece has settled.
  late final AnimationController _time =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1500),
        upperBound: _seconds,
        value: _seconds,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _old != null) {
          setState(() => _old = null);
        }
      });

  static final SpringSimulation _come = SpringSimulation(
    calmSpring(const Duration(milliseconds: 560)),
    0,
    1,
    0,
  );

  /// Between one piece and the next, in seconds.
  static const double _between = 0.08;

  /// The pieces that go back, and how far out each of them was.
  DemoScene? _old;
  List<double> _oldFrom = const <double>[];

  /// The new ones wait until the old ones are nearly gone, and on a new page until it is there.
  double _wait = 0;
  bool _started = false;

  double _outAt(int i) => _time.isCompleted
      ? 1
      : _come.x(math.max(0, _time.value - _wait - i * _between));

  double _backAt(int i) {
    final t = (_time.value / 0.3).clamp(0.0, 1.0).toDouble();
    return _oldFrom[i] * (1 - Curves.easeInOut.transform(t));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    if (!studioHoldStill &&
        !Motion.reduced(context) &&
        !RevealScope.showAllOf(context)) {
      _wait = 0.45;
      unawaited(_time.forward(from: 0));
    }
  }

  @override
  void didUpdateWidget(StudioPieces oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene == widget.scene) {
      return;
    }
    if (Motion.reduced(context)) {
      _old = null;
      _time.value = _time.upperBound;
      return;
    }
    _oldFrom = <double>[
      for (var i = 0; i < _piecesOf(oldWidget.scene).length; i++) _outAt(i),
    ];
    _old = oldWidget.scene;
    _wait = 0.2;
    unawaited(_time.forward(from: 0));
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  List<_Piece> _piecesOf(DemoScene scene) =>
      widget.small ? _smallPieces(scene) : _largePieces(scene);

  /// Where [piece] stands, and in which size.
  (Offset, double) _placeOf(_Piece piece) {
    final phone = widget.phone;
    final edge = widget.small ? 5.0 : 14.0;
    final most = widget.small
        ? 1.2
        : (phone.height / 680).clamp(0.9, 1.3).toDouble();
    // So much of it lies over the phone: the frame and the empty edge of the screen, never a word
    // or a control.
    final over = phone.width * 0.032 + (widget.small ? 14 : 12);
    final room = piece.left
        ? phone.left - edge
        : widget.size.width - phone.right - edge;
    final scale = ((room + over) / piece.size.width)
        .clamp(widget.small ? 0.86 : 0.7, most)
        .toDouble();
    final half = piece.size.width * scale / 2;
    // Inside of the space, even when that means a little more of it lies over the phone.
    final x = piece.left
        ? math.max(phone.left + over - half, edge + half)
        : math.min(phone.right - over + half, widget.size.width - edge - half);
    return (Offset(x, phone.top + phone.height * piece.at), scale);
  }

  Widget _child(DemoScene scene, int i, _Piece piece, {required bool leaves}) =>
      IgnorePointer(
        key: ValueKey<(DemoScene, int)>((scene, i)),
        ignoring: leaves,
        child: _Touch(piece: piece, remote: widget.remote),
      );

  @override
  Widget build(BuildContext context) {
    final old = _old;
    final leaving = old == null ? const <_Piece>[] : _piecesOf(old);
    final open = _piecesOf(widget.scene);
    final all = <_Piece>[...leaving, ...open];
    return ExcludeSemantics(
      child: ExcludeFocus(
        child: SelectionContainer.disabled(
          child: _Around(
            remote: widget.remote,
            night: widget.night,
            child: RepaintBoundary(
              child: Flow(
                clipBehavior: Clip.none,
                delegate: _PiecesFlow(
                  time: _time,
                  sizes: <Size>[for (final piece in all) piece.size],
                  places: <(Offset, double)>[
                    for (final piece in all) _placeOf(piece),
                  ],
                  turns: <double>[
                    for (final piece in all) piece.turn * math.pi / 180,
                  ],
                  middle: widget.phone.center.dx,
                  outOf: (i) => i < leaving.length
                      ? _backAt(i)
                      : _outAt(i - leaving.length),
                ),
                children: <Widget>[
                  for (final (i, piece) in leaving.indexed)
                    _child(old!, i, piece, leaves: true),
                  for (final (i, piece) in open.indexed)
                    _child(widget.scene, i, piece, leaves: false),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints every piece on its short way from the phone (0) to its place (1). Each piece is one
/// finished layer, so a frame only moves, scales and fades it.
class _PiecesFlow extends FlowDelegate {
  _PiecesFlow({
    required this.time,
    required this.sizes,
    required this.places,
    required this.turns,
    required this.middle,
    required this.outOf,
  }) : super(repaint: time);

  final Animation<double> time;
  final List<Size> sizes;
  final List<(Offset, double)> places;
  final List<double> turns;

  /// The middle of the phone, from the left.
  final double middle;
  final double Function(int i) outOf;

  /// How far a piece moves, and how small it begins.
  static const double _way = 44;
  static const double _least = 0.94;

  @override
  Size getSize(BoxConstraints constraints) => constraints.biggest;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tight(sizes[i]);

  @override
  void paintChildren(FlowPaintingContext context) {
    for (var i = 0; i < context.childCount; i++) {
      final out = outOf(i);
      if (out <= 0.004) {
        continue;
      }
      final (place, scale) = places[i];
      final left = place.dx < middle;
      final grown = scale * (_least + (1 - _least) * out);
      context.paintChild(
        i,
        opacity: (out * 1.25).clamp(0.0, 1.0).toDouble(),
        transform:
            Matrix4.translationValues(
                place.dx + (left ? 1 : -1) * _way * (1 - out),
                place.dy,
                0,
              )
              ..rotateZ(turns[i])
              ..scaleByDouble(grown, grown, 1, 1)
              ..translateByDouble(
                -sizes[i].width / 2,
                -sizes[i].height / 2,
                0,
                1,
              ),
      );
    }
  }

  @override
  bool shouldRelayout(_PiecesFlow old) =>
      old.sizes.length != sizes.length || !_same(old);

  @override
  bool shouldRepaint(_PiecesFlow old) => true;

  bool _same(_PiecesFlow old) {
    for (var i = 0; i < sizes.length; i++) {
      if (sizes[i] != old.sizes[i]) {
        return false;
      }
    }
    return true;
  }
}

/// A piece sinks a little under a finger, and does its part in the scene.
class _Touch extends StatefulWidget {
  const _Touch({required this.piece, required this.remote});

  final _Piece piece;
  final StudioRemote remote;

  @override
  State<_Touch> createState() => _TouchState();
}

class _TouchState extends State<_Touch> {
  bool _held = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final act = widget.piece.act;
    void hold(bool held) => setState(() => _held = held);
    void hover(bool hovered) => setState(() => _hovered = hovered);
    return MouseRegion(
      cursor: act == null ? MouseCursor.defer : SystemMouseCursors.click,
      onEnter: (_) => hover(true),
      onExit: (_) => hover(false),
      child: GestureDetector(
        onTapDown: (_) => hold(true),
        onTapUp: (_) => hold(false),
        onTapCancel: () => hold(false),
        onTap: act == null
            ? () {}
            : () => widget.remote.press(act, widget.piece.value),
        child: Springy(
          value: _held ? 0.96 : (_hovered ? 1.03 : 1),
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: widget.piece.child,
        ),
      ),
    );
  }
}

/// What the pieces know of the stage: the scene they belong to, and whether it is night.
class _Around extends InheritedNotifier<StudioRemote> {
  const _Around({
    required StudioRemote remote,
    required this.night,
    required super.child,
  }) : super(notifier: remote);

  final bool night;

  static _Around _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Around>()!;

  /// What the scene shows right now for [act].
  static int now(BuildContext context, StudioAct act) =>
      _of(context).notifier![act];

  static StudioStyle dress(BuildContext context, StudioStyle brand) =>
      brand.at(night: _of(context).night);

  @override
  bool updateShouldNotify(_Around oldWidget) =>
      oldWidget.night != night || super.updateShouldNotify(oldWidget);
}

/// A piece stands in front of the phone, so its shadow is deeper than one on the screen.
List<BoxShadow> _shadowOf(StudioStyle style) =>
    Shadows.lifted(style.night ? style.bg : style.text);

/// The tile most pieces stand on.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.style,
    required this.child,
    this.radius,
    this.padding = EdgeInsets.zero,
  });

  final StudioStyle style;
  final Widget child;
  final double? radius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => StudioLook(
    style: style,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: style.surface,
        borderRadius: BorderRadius.circular(radius ?? style.radius),
        border: style.edge,
        boxShadow: _shadowOf(style),
      ),
      child: Padding(
        padding: padding,
        child: Center(child: child),
      ),
    ),
  );
}

/// The icon of a demo app.
class _Icon extends StatelessWidget {
  const _Icon(this.brand, {required this.size, this.framed = false});

  final StudioStyle brand;
  final double size;

  /// On a tile, for an icon that has nearly the colour of the block behind it.
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, brand);
    return framed
        ? _Tile(
            style: style,
            radius: size * 0.31,
            child: StudioIcon(style, size: size * 0.78),
          )
        : StudioIcon(style, size: size);
  }
}

/// A message, with the corner of a chat bubble. Without a [size] for the words, a small one shows
/// three dots.
class _Chat extends StatelessWidget {
  const _Chat({this.size});

  final double? size;

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, StudioStyle.orbit);
    final size = this.size;
    final round = Radius.circular((size ?? 14) * 1.3);
    final sharp = Radius.circular((size ?? 14) * 0.3);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.primary,
        borderRadius: BorderRadius.only(
          topLeft: round,
          topRight: round,
          // The large one stands at the left of the phone, the small one at the right.
          bottomLeft: size == null ? sharp : round,
          bottomRight: size == null ? round : sharp,
        ),
        border: style.edge,
        boxShadow: _shadowOf(style),
      ),
      child: Center(
        child: size == null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 5,
                children: <Widget>[
                  for (var i = 0; i < 3; i++)
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: StudioStyle.onPrimary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              )
            : Text(
                StudioCopy.messageText,
                maxLines: 1,
                style: style.font(
                  size,
                  weight: 700,
                  color: StudioStyle.onPrimary,
                ),
              ),
      ),
    );
  }
}

/// The two phones the app runs on: one with the island of an iPhone, one with the round camera of
/// an Android phone. Both show the same screen.
class _Phones extends StatelessWidget {
  const _Phones();

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PhonesPainter(_Around.dress(context, StudioStyle.orbit)),
  );
}

class _PhonesPainter extends CustomPainter {
  const _PhonesPainter(this.style);

  final StudioStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final high = size.height * 0.94;
    final wide = high / 2.06;
    // The Android phone stands a little lower, behind the iPhone.
    _phone(
      canvas,
      Rect.fromLTWH(size.width - wide, size.height - high, wide, high),
      island: false,
    );
    _phone(canvas, Rect.fromLTWH(0, 0, wide, high), island: true);
  }

  void _phone(Canvas canvas, Rect box, {required bool island}) {
    final w = box.width;
    final body = RRect.fromRectAndRadius(
      box,
      Radius.circular(w * (island ? 0.2 : 0.14)),
    );
    for (final shadow in _shadowOf(style)) {
      canvas.drawRRect(
        body.shift(shadow.offset * (w / 160)).inflate(shadow.spreadRadius / 3),
        shadow.copyWith(blurRadius: shadow.blurRadius * w / 160).toPaint(),
      );
    }
    final screen = body.deflate(w * 0.055);
    canvas
      ..drawRRect(body, Paint()..color = SiteColors.ink)
      ..drawRRect(screen, Paint()..color = style.ground);
    if (style.night) {
      canvas.drawRRect(
        body.deflate(0.5),
        Paint()
          ..color = const Color(0x3DFFFFFF)
          ..style = PaintingStyle.stroke,
      );
    }
    final camera = Paint()..color = SiteColors.ink;
    final top = box.top + w * 0.17;
    if (island) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(box.center.dx, top),
            width: w * 0.32,
            height: w * 0.1,
          ),
          Radius.circular(w * 0.05),
        ),
        camera,
      );
    } else {
      canvas.drawCircle(Offset(box.center.dx, top), w * 0.05, camera);
    }
    // The same mark on both.
    paintGlyph(
      canvas,
      Rect.fromCenter(center: box.center, width: w * 0.46, height: w * 0.46),
      style.mark,
      style.night ? style.text : style.primary,
    );
  }

  @override
  bool shouldRepaint(_PhonesPainter old) => old.style != style;
}

/// A row of a list: a picture, a name and a line under it.
class _Row extends StatelessWidget {
  const _Row({required this.glyph, required this.title, required this.line});

  final GlyphKind glyph;
  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, StudioStyle.orbit);
    return _Tile(
      style: style,
      radius: 22,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: style.sun,
              borderRadius: BorderRadius.circular(14),
            ),
            child: StudioGlyph(glyph, color: style.onSun, size: 28),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: _Words(style: style, title: title, line: line),
          ),
        ],
      ),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words({required this.style, required this.title, required this.line});

  final StudioStyle style;
  final String title;
  final String line;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(title, maxLines: 1, style: style.font(16, weight: 700, height: 1.2)),
      Text(
        line,
        maxLines: 1,
        style: style.font(13.5, color: style.muted, height: 1.25),
      ),
    ],
  );
}

/// The app before and after the move.
class _Moved extends StatelessWidget {
  const _Moved();

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, StudioStyle.tide);
    return _Tile(
      style: style,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          _Icon(StudioStyle.tideBefore, size: 58),
          const SizedBox(width: 9),
          StudioGlyph(GlyphKind.arrow, color: style.accent, size: 28),
          const SizedBox(width: 9),
          StudioIcon(style, size: 58),
        ],
      ),
    );
  }
}

/// The features of the app, moved one after the other. The last one is still to come.
class _Features extends StatelessWidget {
  const _Features();

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, StudioStyle.tide);
    return _Tile(
      style: style,
      radius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 10,
        children: <Widget>[
          for (final (name, done) in const <(String, bool)>[
            (StudioCopy.watch, true),
            (StudioCopy.pay, true),
            (StudioCopy.chat, false),
          ])
            Row(
              children: <Widget>[
                _Tick(style: style, size: 28, done: done),
                const SizedBox(width: 12),
                Text(name, style: style.font(17, weight: 700)),
              ],
            ),
        ],
      ),
    );
  }
}

/// A round tick, or the empty place for one.
class _Tick extends StatelessWidget {
  const _Tick({required this.style, required this.size, this.done = true});

  final StudioStyle style;
  final double size;
  final bool done;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: done ? style.primary : style.quiet,
      shape: BoxShape.circle,
    ),
    child: done
        ? StudioGlyph(
            GlyphKind.check,
            color: StudioStyle.onPrimary,
            size: size * 0.66,
          )
        : null,
  );
}

/// One tile of the app.
class _Feature extends StatelessWidget {
  const _Feature();

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, StudioStyle.tide);
    return _Tile(
      style: style,
      radius: 24,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          StudioGlyph(GlyphKind.pay, color: style.accent, size: 36),
          const SizedBox(height: 3),
          Text(StudioCopy.pay, style: style.font(15, weight: 700)),
        ],
      ),
    );
  }
}

/// The play button. It plays and pauses the player on the screen.
class _Play extends StatelessWidget {
  const _Play({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, StudioStyle.dusk);
    final playing = _Around.now(context, StudioAct.play) == 1;
    return _Tile(
      style: style,
      radius: size / 2,
      child: StudioGlyph(
        playing ? GlyphKind.pause : GlyphKind.play,
        color: style.accent,
        size: size * 0.5,
      ),
    );
  }
}

/// The switch for a weak network. It is the same switch as on the screen.
class _Weak extends StatelessWidget {
  const _Weak();

  @override
  Widget build(BuildContext context) => _Tile(
    style: _Around.dress(context, StudioStyle.dusk),
    radius: 31,
    padding: const EdgeInsets.fromLTRB(18, 0, 14, 0),
    child: WeakNetworkRow(on: _Around.now(context, StudioAct.weak) == 1),
  );
}

/// The bars of a sound.
class _Sound extends StatelessWidget {
  const _Sound({this.small = false});

  final bool small;

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, StudioStyle.dusk);
    return _Tile(
      style: style,
      radius: small ? 18 : 24,
      child: CustomPaint(
        size: small ? const Size(38, 26) : const Size(68, 42),
        painter: _SoundPainter(style.accent, bars: small ? 5 : 8),
      ),
    );
  }
}

class _SoundPainter extends CustomPainter {
  const _SoundPainter(this.color, {required this.bars});

  final Color color;
  final int bars;

  static const List<double> _heights = <double>[
    0.36, 0.72, 0.5, 1, 0.64, 0.86, 0.42, 0.6, //
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final each = size.width / bars;
    for (var i = 0; i < bars; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset((i + 0.5) * each, size.height / 2),
            width: each * 0.56,
            height: size.height * _heights[i],
          ),
          Radius.circular(each * 0.28),
        ),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_SoundPainter old) =>
      old.color != color || old.bars != bars;
}

/// The card the wallet pays with. The number is not a real one.
class _Card extends StatelessWidget {
  const _Card({this.small = false});

  final bool small;

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, StudioStyle.orbit);
    final s = small ? 0.44 : 1.0;
    final chip = Container(
      width: 34 * s,
      height: 25 * s,
      decoration: BoxDecoration(
        color: style.sun,
        borderRadius: BorderRadius.circular(7 * s),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.ground,
        borderRadius: BorderRadius.circular(small ? 12 : 20),
        border: style.edge,
        boxShadow: _shadowOf(style),
      ),
      child: Padding(
        padding: EdgeInsets.all(small ? 9 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                chip,
                const Spacer(),
                StudioGlyph(
                  style.mark,
                  color: style.accent,
                  size: small ? 16 : 30,
                ),
              ],
            ),
            const Spacer(),
            if (small)
              Row(
                spacing: 3,
                children: <Widget>[
                  for (var i = 0; i < 4; i++)
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: style.text,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              )
            else
              Text(
                '\u2022\u2022\u2022\u2022  4821',
                maxLines: 1,
                style: style.font(17, weight: 700),
              ),
          ],
        ),
      ),
    );
  }
}

/// The payment went through.
class _Paid extends StatelessWidget {
  const _Paid({this.small = false});

  final bool small;

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, StudioStyle.orbit);
    return _Tile(
      style: style,
      radius: 28,
      child: small
          ? _Tick(style: style, size: 38)
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                _Tick(style: style, size: 32),
                const SizedBox(width: 9),
                Text(StudioCopy.paid, style: style.font(18, weight: 700)),
              ],
            ),
    );
  }
}

/// The app in the store, with its new version.
class _StoreTile extends StatelessWidget {
  const _StoreTile();

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, StudioStyle.fern);
    return _Tile(
      style: style,
      radius: 24,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          StudioIcon(style, size: 56),
          const SizedBox(height: 7),
          Text(style.name, style: style.font(15, weight: 700, height: 1.2)),
          const SizedBox(height: 9),
          Container(
            height: 32,
            width: 80,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: style.primary,
              borderRadius: BorderRadius.circular(Corners.full),
            ),
            child: Text(
              StudioCopy.update,
              style: style.font(14, weight: 700, color: StudioStyle.onPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

/// One build that is signed.
class _BuildRow extends StatelessWidget {
  const _BuildRow();

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, StudioStyle.fern);
    return _Tile(
      style: style,
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 0, 12, 0),
      child: Row(
        children: <Widget>[
          _Tick(style: style, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: _Words(
              style: style,
              title: '${style.name} ${StudioCopy.version}',
              line: StudioCopy.signed,
            ),
          ),
        ],
      ),
    );
  }
}

/// How many have the update. It follows the scene step by step, and a tap starts or holds it.
class _Ring extends StatelessWidget {
  const _Ring({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final style = _Around.dress(context, StudioStyle.fern);
    final share = _Around.now(context, StudioAct.release);
    return _Tile(
      style: style,
      radius: size / 2,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          CustomPaint(
            size: Size.square(size * 0.82),
            painter: _RingPainter(style: style, share: share / 100),
          ),
          Text(
            '$share%',
            style: displayStyle(
              size: size * 0.24,
              stretch: 80,
              weight: 740,
              color: style.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.style, required this.share});

  final StudioStyle style;
  final double share;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * 0.12;
    final box = (Offset.zero & size).deflate(width / 2);
    Paint pen(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(box, pen(style.quiet));
    if (share > 0) {
      canvas.drawArc(
        box,
        -math.pi / 2,
        math.pi * 2 * share,
        false,
        pen(style.accent),
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.share != share || old.style != style;
}
