import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../content/copy.dart';
import '../design/motion.dart';
import '../design/shape.dart';
import '../design/typography.dart';
import 'studio_app.dart';
import 'studio_clock.dart';
import 'studio_glyph.dart';
import 'studio_remote.dart';
import 'studio_scene.dart';
import 'studio_style.dart';
import 'studio_widgets.dart';

/// The parts of the app, in the order in which it is built.
enum AppPart { header, picture, shortcuts, message, reminder, bar }

/// "A new Flutter app": a sketch that becomes an app. The screen begins as an outline of every part,
/// and one after the other they turn into the finished part, each in its own place.
///
/// It builds itself. A visitor who taps a part builds that one and has the rest in hand from then
/// on. For the keyboard and a screen reader the whole screen is one button that builds the next part.
class BuildTab extends StatefulWidget {
  const BuildTab({required this.active, required this.free, super.key});

  final bool active;

  /// The space that the camera and the sheet take from the screen.
  final EdgeInsets free;

  /// Between two parts when it builds itself.
  static const Duration pace = Duration(milliseconds: 500);

  @override
  State<BuildTab> createState() => _BuildTabState();
}

class _BuildTabState extends State<BuildTab>
    with SingleTickerProviderStateMixin {
  final Set<AppPart> _ready = <AppPart>{};

  /// Waits for the next part while the app builds itself.
  late final AnimationController _wait = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _build(_nextPart);
        _goOn(BuildTab.pace);
      }
    });
  bool _started = false;
  StudioRemote? _remote;

  bool get _done => _ready.length == AppPart.values.length;

  AppPart? get _nextPart =>
      AppPart.values.where((part) => !_ready.contains(part)).firstOrNull;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _remote = StudioRemoteScope.of(context);
    if (Motion.reduced(context)) {
      _wait.stop();
      _ready.addAll(AppPart.values);
    } else if (!_started && studioHoldStill) {
      // Half a sketch and half an app: the still picture that explains the idea.
      _ready.addAll(AppPart.values.take(3));
    } else if (!_started) {
      _goOn(const Duration(milliseconds: 900));
    }
    _started = true;
    _tell();
  }

  @override
  void didUpdateWidget(BuildTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _tell();
  }

  void _tell() {
    if (widget.active) {
      // A piece beside the phone builds its part, too.
      _remote
        ?..attach(this, (act, part) => _tap(AppPart.values[part]))
        ..tell(StudioAct.build, _ready.length);
    } else {
      _wait.stop();
      _remote?.detach(this);
    }
  }

  void _goOn(Duration after) {
    if (!_done && mounted) {
      _wait.duration = after;
      unawaited(_wait.forward(from: 0));
    }
  }

  void _build(AppPart? part) {
    if (part != null && _ready.add(part)) {
      setState(() {});
      _remote?.tell(StudioAct.build, _ready.length);
    }
  }

  /// The visitor taps a part, on the screen or beside it.
  void _tap(AppPart part) {
    if (!_ready.contains(part)) {
      _wait.stop();
      _build(part);
    }
  }

  void _clear() {
    setState(_ready.clear);
    _remote?.tell(StudioAct.build, 0);
  }

  /// The keyboard and a screen reader.
  void _press() {
    _wait.stop();
    if (_done) {
      _clear();
    } else {
      _build(_nextPart);
    }
  }

  /// The round button on the finished app: the sketch again. It waits for a tap for a while and
  /// then builds itself.
  void _again() {
    _clear();
    _goOn(const Duration(milliseconds: 2400));
  }

  @override
  void dispose() {
    _remote?.detach(this);
    _wait.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final parts = StudioCopy.buildParts(_ready.length, AppPart.values.length);
    return ColoredBox(
      color: style.bg,
      child: Padding(
        // The ring of the keyboard focus still has room beside it.
        padding: widget.free + const EdgeInsets.symmetric(horizontal: 9),
        child: StudioTap(
          onPressed: _press,
          semanticLabel: _done
              ? '${StudioCopy.buildAgain}. ${StudioCopy.buildReady}.'
              : '${StudioCopy.buildNext}. $parts.',
          focusRadius: 18,
          sink: 0,
          // A tap between two parts does nothing.
          builder: (context, states) => MouseRegion(
            cursor: SystemMouseCursors.basic,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: LayoutBuilder(
                  builder: (context, box) => _screen(style, box.biggest),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _screen(StudioStyle style, Size room) {
    final lies = room.width > room.height * 1.3;
    // From the lowest screen (0) to one with room for everything (1).
    final t = lies
        ? ((room.height - 230) / 110).clamp(0.0, 1.0).toDouble()
        : ((room.height - 340) / 200).clamp(0.0, 1.0).toDouble();
    double size(double least, double most) => lerpDouble(least, most, t)!;
    final gap = SizedBox(height: size(7, 12));

    final header = SizedBox(
      height: size(38, 48),
      child: _part(
        AppPart.header,
        sketch: _sketchHeader,
        content: _Header(style: style, done: _done),
      ),
    );
    final picture = Expanded(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          _part(
            AppPart.picture,
            sketch: _sketchPicture,
            fill: ClipRRect(
              borderRadius: BorderRadius.circular(style.radius),
              child: ScenePicture(Scene.all.first, progress: 0.62),
            ),
            content: Center(
              child: Container(
                width: size(38, 58),
                height: size(38, 58),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: style.primary,
                  shape: BoxShape.circle,
                  boxShadow: Shadows.soft(style.primary),
                ),
                child: StudioGlyph(
                  GlyphKind.play,
                  size: size(18, 27),
                  color: StudioStyle.onPrimary,
                ),
              ),
            ),
          ),
          Positioned(
            right: 2,
            top: 2,
            child: _Again(shown: _done, onPressed: _again),
          ),
        ],
      ),
    );
    final shortcuts = SizedBox(
      height: size(57, 82),
      child: _part(
        AppPart.shortcuts,
        sketch: _sketchShortcuts,
        fill: _Circles(style: style),
        content: _Shortcuts(style: style),
      ),
    );
    Widget row(AppPart part, Widget content) => SizedBox(
      height: size(46, 62),
      child: _part(
        part,
        sketch: _sketchRow,
        fill: const PhoneTile(child: SizedBox.expand()),
        content: content,
      ),
    );
    final message = row(
      AppPart.message,
      StudioRow(
        glyph: GlyphKind.chat,
        title: StudioCopy.message,
        line: StudioCopy.messageText,
        round: true,
        end: Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: style.accent,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
    final reminder = row(AppPart.reminder, const StudioRow.reminder());
    final bar = SizedBox(
      height: size(40, 54),
      child: _part(
        AppPart.bar,
        sketch: _sketchBar,
        fill: const PhoneTile(radius: Corners.full, child: SizedBox.expand()),
        content: _Bar(style: style),
      ),
    );

    if (lies) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(child: Column(children: <Widget>[header, gap, picture])),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[shortcuts, message, reminder, bar],
            ),
          ),
        ],
      );
    }
    return Column(
      children: <Widget>[
        header,
        gap,
        picture,
        gap,
        shortcuts,
        gap,
        message,
        gap,
        reminder,
        gap,
        bar,
      ],
    );
  }

  Widget _part(
    AppPart part, {
    required _Sketch sketch,
    required Widget content,
    Widget? fill,
  }) => _Part(
    key: ValueKey<AppPart>(part),
    ready: _ready.contains(part),
    onPressed: () => _tap(part),
    sketch: sketch,
    fill: fill,
    content: content,
  );
}

/// One part of the screen. It is an outline until it is [ready]. Then the outline fills with its
/// colour, and the content comes up in it.
class _Part extends StatefulWidget {
  const _Part({
    required this.ready,
    required this.onPressed,
    required this.sketch,
    required this.fill,
    required this.content,
    super.key,
  });

  final bool ready;
  final VoidCallback onPressed;
  final _Sketch sketch;
  final Widget? fill;
  final Widget content;

  /// How far the content rises.
  static const double rise = 8;

  @override
  State<_Part> createState() => _PartState();
}

class _PartState extends State<_Part> {
  bool _held = false;
  bool _hovered = false;

  void _hold(bool held) => setState(() => _held = held);
  void _hover(bool hovered) => setState(() => _hovered = hovered);

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final sketch = RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _SketchPainter(widget.sketch, style, strong: _hovered),
      ),
    );
    final fill = widget.fill;
    final fillLayer = fill == null ? null : RepaintBoundary(child: fill);
    final content = RepaintBoundary(child: widget.content);
    return MouseRegion(
      cursor: widget.ready
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => _hover(true),
      onExit: (_) => _hover(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _hold(true),
        onTapUp: (_) => _hold(false),
        onTapCancel: () => _hold(false),
        onTap: widget.onPressed,
        child: Springy(
          value: _held ? 0.97 : 1,
          duration: const Duration(milliseconds: 300),
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Springy(
            value: widget.ready ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            builder: (context, t, _) {
              final filled = (t / 0.7).clamp(0.0, 1.0).toDouble();
              final shown = ((t - 0.25) / 0.75).clamp(0.0, 1.0).toDouble();
              return Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Opacity(opacity: 1 - filled, child: sketch),
                  if (fillLayer != null)
                    Opacity(opacity: filled, child: fillLayer),
                  Opacity(
                    opacity: shown,
                    child: Transform.translate(
                      offset: Offset(0, _Part.rise * (1 - shown)),
                      child: content,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Shows the sketch again, on the picture of the finished app. For the mouse and a finger. The
/// keyboard has the one button of the screen.
class _Again extends StatefulWidget {
  const _Again({required this.shown, required this.onPressed});

  final bool shown;
  final VoidCallback onPressed;

  @override
  State<_Again> createState() => _AgainState();
}

class _AgainState extends State<_Again> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return IgnorePointer(
      ignoring: !widget.shown,
      child: AnimatedOpacity(
        opacity: widget.shown ? 1 : 0,
        duration: Motion.reduced(context) ? Duration.zero : Motion.base,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPressed,
            child: SizedBox.square(
              dimension: 48,
              child: Center(
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: style.surface.withValues(alpha: _hovered ? 1 : 0.86),
                    shape: BoxShape.circle,
                  ),
                  child: StudioGlyph(
                    GlyphKind.renew,
                    size: 19,
                    color: style.text,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.style, required this.done});

  final StudioStyle style;

  /// Whether the whole app is there. Then a small line says where it runs.
  final bool done;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final height = box.maxHeight;
      return Row(
        children: <Widget>[
          StudioIcon(style, size: height),
          const SizedBox(width: 12),
          Expanded(
            child: Springy(
              value: done ? 1 : 0,
              builder: (context, t, name) {
                final shown = ((t - 0.4) / 0.6).clamp(0.0, 1.0).toDouble();
                // In a narrow header the line takes two rows and the place of the name.
                final narrow = box.maxWidth - height - 12 < 172;
                return Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    // The name makes room for the line.
                    Opacity(
                      opacity: narrow
                          ? (1 - t / 0.5).clamp(0.0, 1.0).toDouble()
                          : 1,
                      child: Transform.translate(
                        offset: Offset(0, narrow ? 0 : -height * 0.21 * t),
                        child: name,
                      ),
                    ),
                    Align(
                      alignment: narrow
                          ? Alignment.centerLeft
                          : Alignment.bottomLeft,
                      child: Opacity(
                        opacity: shown,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            narrow
                                ? StudioCopy.sameApp.replaceFirst(', ', ',\n')
                                : StudioCopy.sameApp,
                            maxLines: 2,
                            style: style.font(
                              13,
                              weight: narrow ? 650 : 550,
                              color: narrow ? style.text : style.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  style.name,
                  maxLines: 1,
                  style: displayStyle(
                    size: height * 0.62,
                    stretch: 110,
                    weight: style.weight,
                    color: style.text,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// The places of the three shortcuts: a circle with a word under it.
Rect _circleAt(int i, Size size) {
  final circle = size.height - _shortcutWord;
  final each = size.width / 3;
  return Rect.fromLTWH(each * (i + 0.5) - circle / 2, 0, circle, circle);
}

/// What the word under a shortcut takes.
const double _shortcutWord = 20;

/// The three circles in their colour.
class _Circles extends StatelessWidget {
  const _Circles({required this.style});

  final StudioStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Stack(
      children: <Widget>[
        for (var i = 0; i < 3; i++)
          Positioned.fromRect(
            rect: _circleAt(i, box.biggest),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: style.surface,
                shape: BoxShape.circle,
                border: style.edge,
                boxShadow: Shadows.soft(style.ground),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.style});

  final StudioStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final circle = box.maxHeight - _shortcutWord;
      return Row(
        children: <Widget>[
          for (final (label, glyph) in StudioApp.things)
            Expanded(
              child: Column(
                children: <Widget>[
                  SizedBox.square(
                    dimension: circle,
                    child: Center(
                      child: StudioGlyph(
                        glyph,
                        size: circle * 0.5,
                        color: style.accent,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    label,
                    maxLines: 1,
                    style: style.font(12.5, weight: 650, height: 1.2),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

/// The bar with the pages of the app. The first one is open.
class _Bar extends StatelessWidget {
  const _Bar({required this.style});

  final StudioStyle style;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      for (final (i, glyph) in const <GlyphKind>[
        GlyphKind.home,
        GlyphKind.search,
        GlyphKind.person,
      ].indexed)
        Expanded(
          child: Center(
            child: Container(
              width: 56,
              height: 32,
              alignment: Alignment.center,
              decoration: i == 0
                  ? BoxDecoration(
                      color: style.primary,
                      borderRadius: BorderRadius.circular(Corners.full),
                    )
                  : null,
              child: StudioGlyph(
                glyph,
                size: 22,
                color: i == 0 ? StudioStyle.onPrimary : style.muted,
              ),
            ),
          ),
        ),
    ],
  );
}

/// Draws the outline of one part. [round] is how round the tiles of the brand are.
typedef _Sketch = void Function(_Pencil pencil, Size size, double round);

/// Draws rounded outlines in the pale colour of the brand.
class _Pencil {
  const _Pencil(this._canvas, this._line, this._fill);

  final Canvas _canvas;
  final Paint _line;
  final Paint _fill;

  static const double width = 2;

  void box(Rect rect, double radius) {
    final shape = RRect.fromRectAndRadius(
      rect.deflate(width / 2),
      Radius.circular(math.min(radius, rect.shortestSide / 2)),
    );
    _canvas
      ..drawRRect(shape, _fill)
      ..drawRRect(shape, _line);
  }

  void circle(Offset centre, double radius) =>
      box(Rect.fromCircle(center: centre, radius: radius), radius);

  /// A line of text that is not there yet.
  void words(double left, double middle, double long, [double high = 10]) =>
      box(Rect.fromLTWH(left, middle - high / 2, long, high), high);

  void path(Path path) => _canvas.drawPath(path, _line);
}

class _SketchPainter extends CustomPainter {
  const _SketchPainter(this.sketch, this.style, {required this.strong});

  final _Sketch sketch;
  final StudioStyle style;

  /// Under the mouse.
  final bool strong;

  @override
  void paint(Canvas canvas, Size size) => sketch(
    _Pencil(
      canvas,
      Paint()
        ..color = Color.lerp(style.ground, style.accent, strong ? 0.6 : 0.12)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = _Pencil.width
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
      Paint()..color = Color.lerp(style.bg, style.ground, strong ? 0.3 : 0.14)!,
    ),
    size,
    style.radius,
  );

  @override
  bool shouldRepaint(_SketchPainter old) =>
      old.sketch != sketch || old.style != style || old.strong != strong;
}

void _sketchHeader(_Pencil pencil, Size size, double round) {
  final high = size.height;
  pencil
    ..box(Rect.fromLTWH(0, 0, high, high), high * (0.16 + round * 0.005))
    ..words(high + 12, high / 2, size.width * 0.38, high * 0.36);
}

void _sketchPicture(_Pencil pencil, Size size, double round) {
  final all = Offset.zero & size;
  pencil.box(all, round);
  final w = size.width;
  final h = size.height;
  final low = h * 0.74;
  pencil
    ..circle(Offset(w * 0.76, h * 0.27), math.min(w, h) * 0.1)
    // Two hills from edge to edge.
    ..path(
      Path()
        ..moveTo(1, low)
        ..cubicTo(w * 0.18, h * 0.5, w * 0.3, h * 0.5, w * 0.48, low)
        ..cubicTo(w * 0.62, h * 0.6, w * 0.8, h * 0.56, w - 1, low),
    )
    ..circle(Offset(w / 2, h / 2), math.min(29, h * 0.24));
}

void _sketchShortcuts(_Pencil pencil, Size size, double round) {
  for (var i = 0; i < 3; i++) {
    final circle = _circleAt(i, size);
    pencil
      ..box(circle, circle.width)
      ..words(circle.center.dx - 17, size.height - 7, 34, 9);
  }
}

void _sketchRow(_Pencil pencil, Size size, double round) {
  final high = size.height;
  final icon = high - 18;
  pencil
    ..box(Offset.zero & size, round)
    ..box(Rect.fromLTWH(9, 9, icon, icon), 12)
    ..words(icon + 21, high * 0.35, size.width * 0.36)
    ..words(icon + 21, high * 0.66, size.width * 0.24, 8);
}

void _sketchBar(_Pencil pencil, Size size, double round) {
  pencil.box(Offset.zero & size, size.height);
  for (var i = 0; i < 3; i++) {
    pencil.circle(
      Offset(size.width * (i + 0.5) / 3, size.height / 2),
      math.min(10, size.height * 0.22),
    );
  }
}
