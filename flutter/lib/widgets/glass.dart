import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../design/glass_tone.dart';
import '../design/shape.dart';
import '../design/tokens.dart';
import '../motion/frame_watch.dart';

/// How a pane of glass is cut.
@immutable
class GlassCut {
  const GlassCut({this.soft = 6});

  /// A large window with many words on it: calmer in the middle.
  static const GlassCut window = GlassCut(soft: 20);

  /// How soft the things behind the pane are.
  final double soft;

  @override
  bool operator ==(Object other) => other is GlassCut && other.soft == soft;

  @override
  int get hashCode => soft.hashCode;
}

/// A pane of clear glass that floats over the page.
///
/// It is made the way glass looks and not as a grey film: the colours behind it stay strong, only
/// the shapes get soft; light catches the rim at the top left, and a fine dark line inside the far
/// edge shows how thick the pane is; and the shadow is only outside, so the glass stays clean.
///
/// The words on it can be read whatever is behind, see [GlassTone].
///
/// It looks at the page behind it once per frame. Each look makes the graphics chip stop, copy that
/// part of the page and start again, so an edge that bends the page (three looks more for every
/// pane) made the scroll of a phone stutter and is gone.
///
/// For things that float over the page: the two bars, the search window, a toast. Two small panes at
/// once are the limit. On a device that is too slow for it (see [calmGlass]) the same pane is drawn
/// without a look at the page.
///
/// A pane that scrolls with the page is a [Glass.still]. All panels of the site and the card by the
/// phone of the hero are made of it, so they look the same as the bars.
class Glass extends StatelessWidget {
  const Glass({
    required this.child,
    this.radius = Corners.full,
    this.tint,
    this.words,
    this.tone,
    this.body,
    this.cut = const GlassCut(),
    this.shadow = true,
    this.pieces = false,
    super.key,
  }) : still = false;

  /// The same glass with nothing but the plain page behind it, or a block of the colour [tint]. What
  /// it shows never changes, so it does not look at the page at all and costs a scroll nothing.
  const Glass.still({
    required this.child,
    this.radius = Corners.tile,
    this.tint,
    super.key,
  }) : still = true,
       words = null,
       tone = null,
       body = null,
       cut = const GlassCut(),
       shadow = true,
       pieces = false;

  final bool still;

  /// The glass is only where a [GlassPiece] stands inside it, and nothing is drawn between them. All
  /// of them share one look at the page, so three pieces cost a scroll as much as one pane.
  final bool pieces;

  /// The colours on glass that stands on the plain [page], with the pane itself as `bg`. White glass
  /// on white paper cannot be seen, and neither can the light on its rim, so by day it is a light,
  /// clear blue. The quiet buttons on it are white.
  static SiteColors onPage(SiteColors page) => page.isDark
      ? page.copyWith(bg: page.surface)
      : page.copyWith(
          bg: const Color(0xFFDDEEFC),
          surfaceHigh: const Color(0xFFFFFFFF),
        );

  /// The glass of [onPage].
  static GlassTone toneOnPage(SiteColors page) => page.isDark
      ? GlassTone.of(page.surface, <Color>[page.text])
      : GlassTone.of(page.bg, <Color>[page.text], pane: onPage(page).bg);

  /// What [Glass.still] looks like, for a tile that has to blend to another colour.
  static Color stillFill(SiteColors page) => toneOnPage(page).over(page.bg);

  final Widget child;
  final double radius;

  /// The ground the glass floats over. Null on the plain page, see [onPage].
  final Color? tint;

  /// Every colour of the words on it. The text colour of the page when null.
  final List<Color>? words;

  /// Overrides [tint], [words] and [body].
  final GlassTone? tone;

  /// How much of a pane it is on its own ground, 0 to 1.
  final double? body;
  final GlassCut cut;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ground = tint ?? onPage(c).bg;
    // What stands on glass on the plain page gets the colours for it.
    final content = tint != null || tone != null
        ? child
        : Theme(
            data: Theme.of(context)
                .copyWith(extensions: <ThemeExtension<dynamic>>[onPage(c)]),
            child: child,
          );
    // Somebody who asked the system for strong contrast gets a solid pane with a clear edge.
    if (MediaQuery.highContrastOf(context)) {
      return pieces
          ? content
          : DecoratedBox(
              decoration: _solidPane(ground, c.text, radius),
              child: content,
            );
    }
    final glass =
        tone ??
        (tint == null
            ? toneOnPage(c)
            : GlassTone.of(
                ground,
                words ?? <Color>[c.text],
                body: body ?? 0.2,
              ));
    final around = shadow && !pieces
        ? ShadowAround(
            radius: radius,
            layers: Shadows.soft(c.isDark ? null : c.bg),
          )
        : null;
    if (still) {
      return CustomPaint(
        painter: around,
        child: DecoratedBox(
          decoration: BoxDecoration(
            // On a block a little of what is behind shines through: the light of the night, or the
            // foot of the phone.
            color: tint == null
                ? stillFill(c)
                : glass.over(ground).withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: DecoratedBox(
            decoration: GlassLight(radius: radius, shine: GlassLight.of(c)),
            child: content,
          ),
        ),
      );
    }
    return CustomPaint(
      painter: around,
      child: ValueListenableBuilder<bool>(
        valueListenable: calmGlass,
        child: content,
        builder: (context, calm, child) => _Pane(
          radius: radius,
          cut: cut,
          tone: glass,
          shine: GlassLight.of(c),
          solid: calm ? glass.over(ground).withValues(alpha: 0.95) : null,
          pieces: pieces,
          child: child,
        ),
      ),
    );
  }
}

BoxDecoration _solidPane(Color ground, Color edge, double radius) =>
    BoxDecoration(
      color: ground,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: edge, width: 1.5),
    );

/// One round piece of a [Glass] with [Glass.pieces], as large as its child.
class GlassPiece extends StatelessWidget {
  const GlassPiece({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (MediaQuery.highContrastOf(context)) {
      return DecoratedBox(
        decoration: _solidPane(c.bg, c.text, Corners.full),
        child: child,
      );
    }
    return CustomPaint(
      painter: ShadowAround(
        radius: Corners.full,
        layers: Shadows.soft(c.isDark ? null : c.bg),
      ),
      child: _PieceBox(child: child),
    );
  }
}

/// Tells the pane around it where it stands.
class _PieceBox extends SingleChildRenderObjectWidget {
  const _PieceBox({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPiece();
}

class _RenderPiece extends RenderProxyBox {
  _RenderPane? _pane;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    RenderObject? up = parent;
    while (up != null && up is! _RenderPane) {
      up = up.parent;
    }
    _pane = up as _RenderPane?;
    _pane?._add(this);
  }

  @override
  void detach() {
    _pane?._remove(this);
    _pane = null;
    super.detach();
  }
}

/// The light on a pane of glass: a soft shine near the upper edge, a glow inside the lower one, a
/// thin bright line around the rim that is strongest where the light comes from, and a fine dark line
/// inside the edge on the other side.
class GlassLight extends Decoration {
  const GlassLight({required this.radius, this.shine = 1});

  final double radius;
  final double shine;

  /// The dark line inside the far edge.
  static const Color _deep = Color(0x2E06182A);

  /// How strong it is on a page with [colours]. At night the full light would be a neon tube.
  static double of(SiteColors colours) => colours.isDark ? 0.62 : 1;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _LightPainter(this);

  void paint(Canvas canvas, Rect box) {
    const white = Color(0xFFFFFFFF);
    RRect shape(double inset) => RRect.fromRectAndRadius(
      box.deflate(inset),
      Radius.circular(math.max(0, radius - inset)),
    ).scaleRadii();
    // The shine keeps to the first and last pixels of a tall window, and leaves the middle, where
    // the words are, alone.
    final reach = math.min(0.3, 16 / box.height);
    canvas
      ..drawRRect(
        shape(0),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              white.withValues(alpha: 0.4 * shine),
              white.withValues(alpha: 0),
              white.withValues(alpha: 0),
              white.withValues(alpha: 0.12 * shine),
            ],
            stops: <double>[0, reach, 1 - reach, 1],
          ).createShader(box),
      )
      ..drawRRect(
        shape(1.9),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..shader = ui.Gradient.linear(
            box.topCenter,
            box.bottomCenter + Offset(box.height * 0.1, 0),
            const <Color>[Color(0x0006182A), Color(0x0006182A), _deep],
            const <double>[0, 0.5, 1],
          ),
      )
      ..drawRRect(
        shape(0.7),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          // The light comes from above and a little from the left. On a long pill it must not run
          // from end to end, so it leans with the height of the pane and not with its width.
          ..shader = ui.Gradient.linear(
            box.topCenter - Offset(box.height * 0.1, 0),
            box.bottomCenter + Offset(box.height * 0.1, 0),
            <Color>[
              white.withValues(alpha: shine),
              white.withValues(alpha: 0.46 * shine),
              white.withValues(alpha: 0.12 * shine),
              white.withValues(alpha: 0.66 * shine),
            ],
            const <double>[0, 0.34, 0.62, 1],
          ),
      );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassLight && other.radius == radius && other.shine == shine;

  @override
  int get hashCode => Object.hash(radius, shine);
}

class _LightPainter extends BoxPainter {
  _LightPainter(this.light);

  final GlassLight light;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size != null && !size.isEmpty) {
      light.paint(canvas, offset & size);
    }
  }
}

class _Pane extends SingleChildRenderObjectWidget {
  const _Pane({
    required this.radius,
    required this.cut,
    required this.tone,
    required this.shine,
    required this.solid,
    required this.pieces,
    required super.child,
  });

  final double radius;
  final GlassCut cut;
  final GlassTone tone;
  final double shine;

  /// The colour of the pane when it does not look at the page. Null is real glass.
  final Color? solid;

  /// See [Glass.pieces].
  final bool pieces;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPane(radius, cut, tone, shine, solid, pieces);

  @override
  void updateRenderObject(BuildContext context, _RenderPane renderObject) {
    renderObject
      ..radius = radius
      ..cut = cut
      ..tone = tone
      ..shine = shine
      ..solid = solid
      ..inPieces = pieces;
  }
}

class _RenderPane extends RenderProxyBox {
  _RenderPane(
    this._radius,
    this._cut,
    this._tone,
    this._shine,
    this._solid,
    this._inPieces,
  );

  final List<_RenderPiece> _pieces = <_RenderPiece>[];

  void _add(_RenderPiece piece) {
    _pieces.add(piece);
    markNeedsPaint();
  }

  void _remove(_RenderPiece piece) {
    _pieces.remove(piece);
    markNeedsPaint();
  }

  bool _inPieces;
  set inPieces(bool value) {
    if (value != _inPieces) {
      _inPieces = value;
      markNeedsPaint();
    }
  }

  Color? _solid;
  set solid(Color? value) {
    if (value != _solid) {
      if ((value == null) != (_solid == null)) {
        markNeedsCompositingBitsUpdate();
      }
      _solid = value;
      markNeedsPaint();
    }
  }

  double _radius;
  set radius(double value) {
    if (value != _radius) {
      _radius = value;
      markNeedsPaint();
    }
  }

  GlassCut _cut;
  set cut(GlassCut value) {
    if (value != _cut) {
      _cut = value;
      markNeedsPaint();
    }
  }

  GlassTone _tone;
  set tone(GlassTone value) {
    if (value != _tone) {
      _tone = value;
      markNeedsPaint();
    }
  }

  double _shine;
  set shine(double value) {
    if (value != _shine) {
      _shine = value;
      markNeedsPaint();
    }
  }

  @override
  bool get alwaysNeedsCompositing => _solid == null;

  RRect _shape(Rect box) =>
      RRect.fromRectAndRadius(box, Radius.circular(_radius)).scaleRadii();

  /// Where the glass is: the whole pane, or each of its pieces.
  List<Rect> _boxes(Offset offset) => _inPieces
      ? <Rect>[
          for (final piece in _pieces)
            if (!piece.size.isEmpty)
              MatrixUtils.transformRect(
                piece.getTransformTo(this),
                Offset.zero & piece.size,
              ).shift(offset),
        ]
      : <Rect>[offset & size];

  // The page behind it, soft and in the tone of the glass.
  void _look(PaintingContext context, Offset _) => context.pushLayer(
    BackdropFilterLayer(
      filter: ui.ImageFilter.compose(
        outer: _tone.filter,
        inner: ui.ImageFilter.blur(
          sigmaX: _cut.soft,
          sigmaY: _cut.soft,
          tileMode: TileMode.mirror,
        ),
      ),
    ),
    (_, _) {},
    Offset.zero,
  );

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) {
      return;
    }
    final boxes = _boxes(offset);
    if (_solid case final colour?) {
      for (final box in boxes) {
        context.canvas.drawRRect(_shape(box), Paint()..color = colour);
      }
    } else if (boxes.length == 1) {
      // In the place of the whole layer already.
      context.pushClipRRect(
        true,
        Offset.zero,
        boxes.single,
        _shape(boxes.single),
        _look,
      );
    } else if (boxes.isNotEmpty) {
      final all = Path();
      for (final box in boxes) {
        all.addRRect(_shape(box));
      }
      context.pushClipPath(
        true,
        Offset.zero,
        boxes.reduce((a, b) => a.expandToInclude(b)),
        all,
        _look,
      );
    }
    final light = GlassLight(radius: _radius, shine: _shine);
    for (final box in boxes) {
      light.paint(context.canvas, box);
    }
    super.paint(context, offset);
  }
}

/// Draws shadows only outside a round pane, because a shadow under clear glass makes it dirty.
///
/// [BlurStyle.outer] cannot do this: it cuts at the edge of the moved shadow, not at the edge of the
/// pane, and that leaves a second line under the glass.
class ShadowAround extends CustomPainter {
  const ShadowAround({required this.radius, required this.layers});

  final double radius;
  final List<BoxShadow> layers;

  @override
  void paint(Canvas canvas, Size size) {
    final pane = BorderRadius.circular(radius)
        .toRRect(Offset.zero & size)
        .scaleRadii();
    var reach = Offset.zero & size;
    for (final layer in layers) {
      reach = reach.expandToInclude(
        pane.outerRect
            .shift(layer.offset)
            .inflate(layer.spreadRadius.abs() + layer.blurRadius * 2),
      );
    }
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(reach)
          ..addRRect(pane),
      );
    for (final layer in layers) {
      canvas.drawRRect(
        pane.shift(layer.offset).inflate(layer.spreadRadius),
        layer.toPaint(),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ShadowAround old) =>
      old.radius != radius || !listEquals(old.layers, layers);
}
