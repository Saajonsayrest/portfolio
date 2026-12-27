import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'studio_style.dart';

/// What the demo player shows instead of a real video: a sun over hills, drawn here, so there is
/// nothing to license and nothing to download.
///
/// It tells the visitor what the controls do. The sun moves with the seek bar, the hills drift
/// while it plays, and a lower quality shows larger blocks.
@immutable
class Scene {
  const Scene({
    required this.shift,
    required this.from,
    required this.to,
    this.evening = false,
  });

  /// Moves the hills, so no two pictures have the same ones.
  final double shift;

  /// Where the sun stands at the start and at the end, 0 to 1 in both directions.
  final Offset from;
  final Offset to;

  /// A warm sky with a white sun.
  final bool evening;

  /// Morning, midday and evening, in the order of `StudioCopy.sessions`.
  static const List<Scene> all = <Scene>[
    Scene(shift: 0, from: Offset(0.14, 0.66), to: Offset(0.74, 0.14)),
    Scene(shift: 0.37, from: Offset(0.3, 0.2), to: Offset(0.72, 0.26)),
    Scene(
      shift: 0.71,
      from: Offset(0.36, 0.24),
      to: Offset(0.84, 0.64),
      evening: true,
    ),
  ];

  Offset _sun(double progress) => Offset.lerp(
    from,
    to,
    Curves.easeOut.transform(progress.clamp(0, 1).toDouble()),
  )!;

  /// The top edge of hill [i] at [x], both 0 to 1.
  double _hill(int i, double x, double seconds) {
    const base = <double>[0.56, 0.69, 0.83];
    const wave = <double>[0.9, 1.25, 0.8];
    const tall = <double>[0.055, 0.05, 0.045];
    const speed = <double>[0.012, 0.024, 0.045];
    final at = x * wave[i] + shift + i * 0.37 + seconds * speed[i];
    return base[i] +
        tall[i] * math.sin(at * math.pi * 2) +
        tall[i] * 0.35 * math.sin(at * math.pi * 4.6 + i);
  }

  List<Color> _colours(StudioStyle style) {
    if (style.night) {
      // The same hills under the moon.
      final sky = Color.lerp(style.ground, style.bg, evening ? 0.42 : 0.16)!;
      return <Color>[
        sky,
        Color.lerp(sky, style.sun, 0.12)!,
        Color.lerp(sky, style.sun, evening ? 0.6 : 0.78)!,
        Color.lerp(sky, style.primary, 0.5)!,
        Color.lerp(style.primary, style.bg, 0.4)!,
        Color.lerp(style.primary, style.bg, 0.7)!,
      ];
    }
    // A sky is either the brand's or the sun's. The two mixed would be a dull green.
    final sky = Color.lerp(
      evening ? style.sun : style.ground,
      style.surface,
      evening ? 0.18 : 0.34,
    )!;
    return <Color>[
      sky,
      Color.lerp(sky, style.surface, 0.46)!,
      evening ? style.surface : style.sun,
      Color.lerp(style.ground, style.primary, 0.26)!,
      Color.lerp(style.ground, style.primary, 0.62)!,
      Color.lerp(style.primary, style.text, 0.12)!,
    ];
  }

  void paint(
    Canvas canvas,
    Size size,
    StudioStyle style, {
    required double progress,
    double seconds = 0,

    /// How many blocks stand side by side. Null draws the sharp picture.
    int? blocks,
  }) {
    final colours = _colours(style);
    final sun = _sun(progress);
    final centre = Offset(sun.dx * size.width, sun.dy * size.height);
    final radius = size.shortestSide * 0.13;

    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    if (blocks != null) {
      _blocks(canvas, size, colours, centre, radius, seconds, blocks);
      canvas.restore();
      return;
    }

    canvas
      ..drawRect(Offset.zero & size, Paint()..color = colours[0])
      ..drawCircle(centre, radius * 1.8, Paint()..color = colours[1])
      ..drawCircle(centre, radius, Paint()..color = colours[2]);
    const steps = 36;
    for (var i = 0; i < 3; i++) {
      final path = Path()..moveTo(0, size.height);
      for (var step = 0; step <= steps; step++) {
        final x = step / steps;
        path.lineTo(x * size.width, _hill(i, x, seconds) * size.height);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = colours[3 + i]);
    }
    canvas.restore();
  }

  /// The same picture in large squares, like a video with too little data. Squares of one colour
  /// that stand side by side are drawn as one.
  void _blocks(
    Canvas canvas,
    Size size,
    List<Color> colours,
    Offset centre,
    double radius,
    double seconds,
    int across,
  ) {
    final cell = size.width / across;
    int colourAt(double x, double y) {
      for (var i = 2; i >= 0; i--) {
        if (y / size.height > _hill(i, x / size.width, seconds)) {
          return 3 + i;
        }
      }
      final distance = (Offset(x, y) - centre).distance;
      return distance < radius ? 2 : (distance < radius * 1.8 ? 1 : 0);
    }

    for (var y = 0.0; y < size.height; y += cell) {
      var start = 0;
      var colour = colourAt(cell / 2, y + cell / 2);
      for (var x = 1; x <= across; x++) {
        final next = x == across
            ? -1
            : colourAt((x + 0.5) * cell, y + cell / 2);
        if (next != colour) {
          canvas.drawRect(
            // Half a pixel more, so no line of light shows between two rows.
            Rect.fromLTWH(
              start * cell,
              y,
              (x - start) * cell + 0.5,
              cell + 0.5,
            ),
            Paint()..color = colours[colour],
          );
          start = x;
          colour = next;
        }
      }
    }
  }
}

/// A still picture of one session, for the list behind the small player.
class ScenePicture extends StatelessWidget {
  const ScenePicture(this.scene, {required this.progress, super.key});

  final Scene scene;
  final double progress;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      painter: _StillPainter(scene, StudioStyle.of(context), progress),
      size: Size.infinite,
    ),
  );
}

class _StillPainter extends CustomPainter {
  const _StillPainter(this.scene, this.style, this.progress);

  final Scene scene;
  final StudioStyle style;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) =>
      scene.paint(canvas, size, style, progress: progress);

  @override
  bool shouldRepaint(_StillPainter old) =>
      old.scene != scene || old.style != style || old.progress != progress;
}

/// The player's picture. It repaints when [repaint] says so and reads the state then, so nothing
/// is rebuilt while a video plays.
class PlayerPainter extends CustomPainter {
  PlayerPainter({
    required this.scene,
    required this.style,
    required this.progress,
    required this.seconds,
    required this.drop,
    required this.coarse,
    required this.playing,
    required this.seen,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final Scene scene;
  final StudioStyle style;
  final double Function() progress;
  final double Function() seconds;

  /// From the picture (0) to sound only (1). In between the picture breaks into larger blocks.
  final double Function() drop;

  /// The picture of a low quality.
  final bool coarse;
  final bool playing;

  /// The edges of the picture that something lies over. The bars of the sound stand between them.
  final EdgeInsets seen;

  /// Blocks side by side at the lowest quality.
  static const int _lowQuality = 26;
  static const int _bars = 11;

  @override
  void paint(Canvas canvas, Size size) {
    final gone = drop().clamp(0.0, 1.0).toDouble();
    final breaking = (gone / 0.55).clamp(0.0, 1.0).toDouble();
    if (gone < 1) {
      scene.paint(
        canvas,
        size,
        style,
        progress: progress(),
        seconds: seconds(),
        blocks: gone > 0
            ? (_lowQuality + (_bars - _lowQuality) * breaking).round()
            : (coarse ? _lowQuality : null),
      );
    }
    final sound = ((gone - 0.45) / 0.55).clamp(0.0, 1.0).toDouble();
    if (sound > 0) {
      _sound(canvas, size, sound);
    }
  }

  void _sound(Canvas canvas, Size size, double shown) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = Color.lerp(
          style.ground,
          style.night ? style.bg : style.surface,
          0.34,
        )!.withValues(alpha: shown),
    );
    var area = Offset.zero & size;
    // In the small player nothing lies over the picture, and it is far too small for the edges.
    if (size.width >= 120) {
      area = seen.deflateRect(area);
      if (area.height < 200) {
        // On a small phone the bars keep clear of the quality over them and of the round button.
        area = Rect.fromLTRB(
          area.left,
          area.top + 32,
          area.right - 58,
          area.bottom,
        );
      }
    }
    final cell = area.width / (_bars + 1);
    final tallest = math.min(area.height * 0.62, 150.0);
    final at = seconds();
    for (var i = 0; i < _bars; i++) {
      final wave = playing
          ? 0.5 + 0.5 * math.sin(i * 0.9 + at * 5) * math.cos(i * 0.4 + at * 2)
          : 0.24 + 0.16 * math.sin(i * 1.7);
      final height = (cell * 0.6 + (tallest - cell * 0.6) * wave) * shown;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(area.left + cell * (i + 1), area.center.dy),
            width: cell * 0.56,
            height: math.max(height, cell * 0.56 * shown),
          ),
          Radius.circular(cell * 0.28),
        ),
        Paint()..color = style.accent.withValues(alpha: shown),
      );
    }
  }

  @override
  bool shouldRepaint(PlayerPainter old) =>
      old.scene != scene ||
      old.style != style ||
      old.coarse != coarse ||
      old.playing != playing ||
      old.seen != seen;
}
