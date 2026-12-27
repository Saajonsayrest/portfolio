import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../design/glass_tone.dart';
import '../design/shape.dart';
import '../design/tokens.dart';

/// How a pane of glass is cut.
@immutable
class GlassCut {
  const GlassCut({this.soft = 9});

  /// A large window with many words on it: calmer in the middle.
  static const GlassCut window = GlassCut(soft: 26);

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
/// the shapes get soft; light catches the rim at the top left and leaves it at the bottom right; and
/// the shadow is only outside, so the glass stays clean.
///
/// The words on it can be read whatever is behind, see [GlassTone].
///
/// It looks at the page behind it once per frame. Each look makes the graphics chip stop, copy that
/// part of the page and start again, so an edge that bends the page (three looks more for every
/// pane) made the scroll of a phone stutter and is gone.
///
/// For things that float over the page: the two bars, the search window, a toast, the caption under
/// the phones. Two or three small panes at once are the limit.
///
/// A pane that stands on the plain page and scrolls with it is a [Glass.still]. All white panels of
/// the site are made of it, so they look the same as the bars.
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
    super.key,
  }) : still = false;

  /// The same glass with nothing but the plain page behind it. What it shows never changes, so it
  /// does not look at the page at all and costs a scroll nothing.
  const Glass.still({
    required this.child,
    this.radius = Corners.tile,
    super.key,
  }) : still = true,
       tint = null,
       words = null,
       tone = null,
       body = null,
       cut = const GlassCut(),
       shadow = true;

  final bool still;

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
      return DecoratedBox(
        decoration: BoxDecoration(
          color: ground,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: c.text, width: 1.5),
        ),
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
    final around = shadow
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
            color: stillFill(c),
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
      child: _Pane(
        radius: radius,
        cut: cut,
        tone: glass,
        shine: GlassLight.of(c),
        child: content,
      ),
    );
  }
}

/// The light on a pane of glass: a soft shine near the upper edge, a glow inside the lower one, and
/// a thin bright line around the rim that is strongest where the light comes from.
class GlassLight extends Decoration {
  const GlassLight({required this.radius, this.shine = 1});

  final double radius;
  final double shine;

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
              white.withValues(alpha: 0.34 * shine),
              white.withValues(alpha: 0),
              white.withValues(alpha: 0),
              white.withValues(alpha: 0.16 * shine),
            ],
            stops: <double>[0, reach, 1 - reach, 1],
          ).createShader(box),
      )
      ..drawRRect(
        shape(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          // The light comes from above and a little from the left. On a long pill it must not run
          // from end to end, so it leans with the height of the pane and not with its width.
          ..shader = ui.Gradient.linear(
            box.topCenter - Offset(box.height * 0.1, 0),
            box.bottomCenter + Offset(box.height * 0.1, 0),
            <Color>[
              white.withValues(alpha: 0.98 * shine),
              white.withValues(alpha: 0.42 * shine),
              white.withValues(alpha: 0.18 * shine),
              white.withValues(alpha: 0.72 * shine),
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
    required super.child,
  });

  final double radius;
  final GlassCut cut;
  final GlassTone tone;
  final double shine;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPane(radius, cut, tone, shine);

  @override
  void updateRenderObject(BuildContext context, _RenderPane renderObject) {
    renderObject
      ..radius = radius
      ..cut = cut
      ..tone = tone
      ..shine = shine;
  }
}

class _RenderPane extends RenderProxyBox {
  _RenderPane(this._radius, this._cut, this._tone, this._shine);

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
  bool get alwaysNeedsCompositing => true;

  RRect _shape(Offset offset) => RRect.fromRectAndRadius(
    offset & size,
    Radius.circular(_radius),
  ).scaleRadii();

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) {
      return;
    }
    // The page behind it, soft and in the tone of the glass.
    context.pushClipRRect(
      true,
      Offset.zero,
      offset & size,
      // In the place of the whole layer already.
      _shape(offset),
      (context, _) => context.pushLayer(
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
      ),
    );
    GlassLight(
      radius: _radius,
      shine: _shine,
    ).paint(context.canvas, offset & size);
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
