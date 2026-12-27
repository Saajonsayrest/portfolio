import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../content/copy.dart';
import '../design/shape.dart';
import '../design/typography.dart';
import 'studio_clock.dart';
import 'studio_glyph.dart';
import 'studio_scene.dart';
import 'studio_style.dart';
import 'studio_widgets.dart';

/// The icon of a demo app: its mark on the deep colour of its brand.
class StudioIcon extends StatelessWidget {
  const StudioIcon(this.style, {this.size = 44, super.key});

  final StudioStyle style;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: style.primary,
      borderRadius: BorderRadius.circular(
        // As round as the brand's own tiles, on a tile of this size.
        size * (0.16 + style.radius * 0.005),
      ),
      border: style.edge,
      boxShadow: Shadows.soft(style.ground),
    ),
    child: StudioGlyph(
      style.mark,
      color: StudioStyle.onPrimary,
      size: size * 0.62,
    ),
  );
}

/// One screen of a demo app: the icon and the name, a picture to play, three things it can do and a
/// reminder. The move and the brands show this same screen in different styles.
///
/// It is a picture of an app and not a control, so a screen reader skips it.
class StudioApp extends StatelessWidget {
  const StudioApp({required this.free, this.clock, this.nameRoom, super.key});

  /// The space that something else takes from the screen.
  final EdgeInsets free;

  /// Makes the hills in the picture drift. Null draws a still one.
  final StudioClock? clock;

  /// How wide the icon and the name may get together on an upright screen. Null gives them the whole
  /// row.
  final double? nameRoom;

  /// What the app can do.
  static const List<(String, GlyphKind)> things = <(String, GlyphKind)>[
    (StudioCopy.watch, GlyphKind.watch),
    (StudioCopy.pay, GlyphKind.pay),
    (StudioCopy.chat, GlyphKind.chat),
  ];

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return ExcludeSemantics(
      child: ColoredBox(
        color: style.bg,
        child: Padding(
          padding: free + const EdgeInsets.symmetric(horizontal: 16),
          child: LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth > box.maxHeight * 1.3) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(child: _Player(clock: clock)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        children: <Widget>[
                          _Head(style: style),
                          const Spacer(),
                          const _Tiles(things: things),
                          if (box.maxHeight > 216) ...<Widget>[
                            const SizedBox(height: 10),
                            const _Reminder(),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              }
              // Low and narrow: beside the icons of the brands on a phone on its side.
              if (box.maxHeight < 270) {
                return Column(
                  children: <Widget>[
                    _Head(style: style, room: nameRoom),
                    const SizedBox(height: 10),
                    Expanded(child: _Player(clock: clock, words: false)),
                    const SizedBox(height: 10),
                    const _Tiles(things: things),
                  ],
                );
              }
              final roomy = box.maxHeight > 400;
              return Column(
                children: <Widget>[
                  _Head(style: style, room: nameRoom),
                  SizedBox(height: roomy ? 16 : 10),
                  Expanded(child: _Player(clock: clock)),
                  const SizedBox(height: 10),
                  const _Tiles(things: things),
                  if (roomy) ...<Widget>[
                    const SizedBox(height: 10),
                    const _Reminder(),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.style, this.room});

  final StudioStyle style;
  final double? room;

  static const double _icon = 44;
  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    final name = PhoneTitle(style.name, size: 36);
    final room = this.room;
    return Row(
      children: <Widget>[
        StudioIcon(style, size: _icon),
        const SizedBox(width: _gap),
        if (room == null)
          Expanded(child: name)
        else
          SizedBox(width: room - _icon - _gap, child: name),
      ],
    );
  }
}

class _Player extends StatelessWidget {
  const _Player({required this.clock, this.words = true});

  final StudioClock? clock;

  /// The title and the round button under the picture.
  final bool words;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final moving = clock;
    return PhoneTile(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: <Widget>[
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                math.max(style.radius - 8, 8),
              ),
              child: moving == null
                  ? ScenePicture(Scene.all.first, progress: 0.62)
                  : RepaintBoundary(
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _DriftingPainter(style, moving),
                      ),
                    ),
            ),
          ),
          if (words) const SizedBox(height: 8),
          if (words)
            Row(
              children: <Widget>[
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        StudioCopy.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style.font(15, weight: 700),
                      ),
                      Text(
                        StudioCopy.subtitle,
                        maxLines: 1,
                        style: style.font(13, color: style.muted),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: style.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const StudioGlyph(
                    GlyphKind.play,
                    size: 18,
                    color: StudioStyle.onPrimary,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DriftingPainter extends CustomPainter {
  _DriftingPainter(this.style, this.clock) : super(repaint: clock);

  final StudioStyle style;
  final StudioClock clock;

  @override
  void paint(Canvas canvas, Size size) => Scene.all.first.paint(
    canvas,
    size,
    style,
    progress: 0.62,
    seconds: clock.seconds,
  );

  @override
  bool shouldRepaint(_DriftingPainter old) =>
      old.style != style || old.clock != clock;
}

class _Tiles extends StatelessWidget {
  const _Tiles({required this.things});

  final List<(String, GlyphKind)> things;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return Row(
      spacing: 8,
      children: <Widget>[
        for (final (label, glyph) in things)
          Expanded(
            child: PhoneTile(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    StudioGlyph(glyph, color: style.accent, size: 26),
                    const SizedBox(height: 4),
                    Text(label, style: style.font(13, weight: 650)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Reminder extends StatelessWidget {
  const _Reminder();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 60,
    child: PhoneTile(padding: EdgeInsets.zero, child: StudioRow.reminder()),
  );
}

/// What stands on a row of a list: a sign, a name, a line under it and something at the end. It
/// fills the height it gets.
class StudioRow extends StatelessWidget {
  const StudioRow({
    required this.glyph,
    required this.title,
    required this.line,
    this.round = false,
    this.end,
    super.key,
  });

  /// A bell and the time.
  const StudioRow.reminder({super.key})
    : glyph = GlyphKind.bell,
      title = StudioCopy.reminder,
      line = StudioCopy.title,
      round = false,
      end = const _Time();

  final GlyphKind glyph;
  final String title;
  final String line;

  /// A circle in the calm colour of the brand behind the sign. Otherwise a tile in its warm one.
  final bool round;
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => _row(context, narrow: box.maxWidth < 240),
    );
  }

  /// On a [narrow] row the end stands behind the name, so the line below has all the room.
  Widget _row(BuildContext context, {required bool narrow}) {
    final style = StudioStyle.of(context);
    final end = this.end;
    final name = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style.font(narrow ? 14 : 14.5, weight: 700, height: 1.14),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(8, 7, narrow ? 12 : 14, 7),
      child: Row(
        children: <Widget>[
          AspectRatio(
            aspectRatio: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: round ? style.ground : style.sun,
                borderRadius: BorderRadius.circular(
                  round ? Corners.full : math.max(style.radius - 10, 8),
                ),
              ),
              child: Center(
                child: StudioGlyph(
                  glyph,
                  color: round ? style.text : style.onSun,
                  size: 23,
                ),
              ),
            ),
          ),
          SizedBox(width: narrow ? 9 : 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (narrow && end != null)
                  Row(
                    children: <Widget>[
                      Expanded(child: name),
                      const SizedBox(width: 4),
                      SizedBox(
                        height: 16,
                        child: FittedBox(fit: BoxFit.scaleDown, child: end),
                      ),
                    ],
                  )
                else
                  name,
                Text(
                  line,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style.font(12.5, color: style.muted, height: 1.14),
                ),
              ],
            ),
          ),
          if (!narrow && end != null) ...<Widget>[
            const SizedBox(width: 8),
            end,
          ],
        ],
      ),
    );
  }
}

class _Time extends StatelessWidget {
  const _Time();

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return Text(
      StudioCopy.reminderTime,
      style: displayStyle(
        size: 22,
        stretch: math.min(style.widest, 84),
        weight: style.weight,
        color: style.accent,
      ),
    );
  }
}
