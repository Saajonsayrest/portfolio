import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind, lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../content/copy.dart';
import '../design/motion.dart';
import '../design/shape.dart';
import 'studio_clock.dart';
import 'studio_glyph.dart';
import 'studio_remote.dart';
import 'studio_scene.dart';
import 'studio_style.dart';
import 'studio_widgets.dart';

/// Watch: play and pause, seek, pick a quality, simulate a weak network and see the player drop
/// from video to audio, and shrink the player into a mini bar.
///
/// Mirrors the playback work on We Preach. It plays no real video, see [Scene].
class WatchTab extends StatefulWidget {
  const WatchTab({required this.active, required this.free, super.key});

  /// Whether this tab is on the screen.
  final bool active;

  /// The space the camera and the tab bar take from the screen.
  final EdgeInsets free;

  @override
  State<WatchTab> createState() => _WatchTabState();
}

class _WatchTabState extends State<WatchTab> with TickerProviderStateMixin {
  final ValueNotifier<double> _progress = ValueNotifier<double>(0.24);

  /// Seconds the picture has moved.
  final ValueNotifier<double> _moved = ValueNotifier<double>(0);

  /// 0 is the open player, 1 the small one. A spring moves it, or the mouse that drags it.
  late final AnimationController _shrink = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  /// From picture (0) to sound only (1).
  late final AnimationController _drop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  int _session = 0;
  bool _started = false;
  bool _playing = false;
  int _quality = 0;
  bool _weak = false;
  StudioClock? _clock;
  StudioRemote? _remote;

  double get _total => StudioCopy.sessionSeconds[_session].toDouble();

  /// On Auto and a weak network the player gives up the picture and keeps the sound.
  bool get audioOnly => _weak && _quality == 0;

  /// A fixed 1080p on a weak network cannot keep up and waits for data.
  bool get stalled => _weak && _quality == 1;

  String get qualityLabel {
    if (audioOnly) {
      return StudioCopy.audioOnly;
    }
    if (stalled) {
      return StudioCopy.buffering;
    }
    return _quality == 0 ? '1080p' : StudioCopy.qualities[_quality];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final clock = StudioClockScope.of(context);
    if (clock != _clock) {
      _clock?.removeListener(_onTick);
      _clock = clock..addListener(_onTick);
    }
    _remote = StudioRemoteScope.of(context);
    if (!_started) {
      _started = true;
      // It opens playing, like the next video in a real player. There is no sound in it.
      _playing = widget.active && !studioHoldStill && !Motion.reduced(context);
      _askForClock();
    }
    _tellRemote();
  }

  @override
  void didUpdateWidget(WatchTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _askForClock();
      _tellRemote();
    }
  }

  void _tellRemote() {
    if (!widget.active) {
      _remote?.detach(this);
      return;
    }
    _remote
      ?..attach(this, _onPiece)
      ..tell(StudioAct.play, _playing ? 1 : 0)
      ..tell(StudioAct.weak, _weak ? 1 : 0);
  }

  void _onPiece(StudioAct act, int value) {
    if (act == StudioAct.play) {
      _togglePlay();
    } else if (act == StudioAct.weak) {
      _set(() => _weak = !_weak);
    }
  }

  void _askForClock() => _clock?.need(this, wanted: widget.active && _playing);

  void _onTick() {
    if (!_playing || stalled || !widget.active) {
      return;
    }
    final step = _clock?.lastDelta ?? 0;
    _moved.value += step;
    final next = _progress.value + step / _total;
    if (next >= 1) {
      _progress.value = 1;
      _set(() => _playing = false);
    } else {
      _progress.value = next;
    }
  }

  /// Every change goes through here, so the clock and the drop to sound follow the new state.
  void _set(VoidCallback change) {
    setState(change);
    _askForClock();
    _tellRemote();
    final target = audioOnly ? 1.0 : 0.0;
    if (Motion.reduced(context)) {
      _drop.value = target;
    } else {
      _drop.animateTo(target);
    }
  }

  void _setMini(bool value) {
    if (Motion.reduced(context)) {
      _shrink.value = value ? 1 : 0;
    } else {
      springTo(_shrink, value ? 1 : 0);
    }
  }

  void _togglePlay() => _set(() {
    if (_progress.value >= 1) {
      _progress.value = 0;
    }
    _playing = !_playing;
  });

  void _open(int session) {
    _set(() {
      if (session != _session) {
        _session = session;
        _progress.value = 0;
      }
      _playing = true;
    });
    _setMini(false);
  }

  @override
  void dispose() {
    _remote?.detach(this);
    _clock
      ?..removeListener(_onTick)
      ..need(this, wanted: false);
    _progress.dispose();
    _moved.dispose();
    _shrink.dispose();
    _drop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final shape = _Shape(box.biggest, widget.free);
        final picture = RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: PlayerPainter(
              scene: Scene.all[_session],
              style: style,
              progress: () => _progress.value,
              seconds: () => _moved.value,
              drop: () => _drop.value,
              coarse: _quality == 2,
              playing: _playing,
              seen: shape.seen,
              repaint: Listenable.merge(<Listenable>[_progress, _moved, _drop]),
            ),
          ),
        );
        final controls = _Controls(state: this, shape: shape);
        final buttons = _PictureButtons(state: this, shape: shape);
        final small = _MiniBar(state: this);

        // Only a mouse can drag the player down. A finger that starts here scrolls the page, and
        // the button in the corner does the same job.
        return GestureDetector(
          supportedDevices: const <PointerDeviceKind>{PointerDeviceKind.mouse},
          onVerticalDragUpdate: (drag) {
            final way = shape.mini.top;
            _shrink.value = (_shrink.value + drag.delta.dy / way)
                .clamp(0.0, 1.0)
                .toDouble();
          },
          onVerticalDragEnd: (drag) {
            final speed = drag.velocity.pixelsPerSecond.dy;
            _setMini(speed.abs() > 400 ? speed > 0 : _shrink.value > 0.4);
          },
          child: AnimatedBuilder(
            animation: _shrink,
            builder: (context, _) {
              final t = _shrink.value;
              final outer = Rect.lerp(Offset.zero & shape.size, shape.mini, t)!;
              final rounding = 24 * t.clamp(0.0, 1.0);
              return Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  if (t > 0.001)
                    Positioned.fill(
                      child: _Browse(state: this, free: widget.free),
                    ),
                  Positioned.fromRect(
                    rect: outer,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color.lerp(style.bg, style.surface, t),
                        borderRadius: BorderRadius.circular(rounding),
                        boxShadow: t > 0.001
                            ? Shadows.lifted(style.ground)
                            : null,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(rounding),
                        child: Stack(
                          children: <Widget>[
                            Positioned.fromRect(
                              rect: Rect.lerp(shape.picture, _Shape.thumb, t)!,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  16 * t.clamp(0.0, 1.0),
                                ),
                                child: picture,
                              ),
                            ),
                            if (t < 0.5) ...<Widget>[
                              _Faded(
                                rect: shape.picture,
                                opacity: 1 - t * 2,
                                child: buttons,
                              ),
                              _Faded(
                                rect: shape.sheet,
                                opacity: 1 - t * 2,
                                child: controls,
                              ),
                            ] else
                              _Faded(
                                rect: Offset.zero & outer.size,
                                opacity: t * 2 - 1,
                                child: small,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _Faded extends StatelessWidget {
  const _Faded({
    required this.rect,
    required this.opacity,
    required this.child,
  });

  final Rect rect;
  final double opacity;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned.fromRect(
    rect: rect,
    child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: child),
  );
}

/// Where the parts of the player stand. On a phone held upright the picture is on top and the
/// controls lie over its lower edge. On its side they stand next to each other.
class _Shape {
  _Shape(this.size, EdgeInsets free) : wide = size.width > size.height {
    if (wide) {
      final half = (size.width + free.left) * 0.48;
      sheet = Rect.fromLTRB(half, 0, size.width, size.height);
      picture = Rect.fromLTRB(0, 0, half + lap, size.height);
      seen = EdgeInsets.fromLTRB(free.left, 12, lap + 12, 12);
      air = 1;
      mini = Rect.fromLTRB(
        free.left + 4,
        size.height - 64 - 12,
        size.width - 12,
        size.height - 12,
      );
    } else {
      air = ((size.height - 520) / 150).clamp(0.0, 1.0).toDouble();
      final top = size.height - free.bottom - 244 - 42 * air;
      sheet = Rect.fromLTRB(0, top, size.width, size.height);
      picture = Rect.fromLTRB(0, 0, size.width, top + lap);
      seen = EdgeInsets.fromLTRB(12, free.top - 4, 12, lap + 12);
      mini = Rect.fromLTRB(
        10,
        size.height - free.bottom - 64 - 4,
        size.width - 10,
        size.height - free.bottom - 4,
      );
    }
  }

  /// How far the controls lie over the picture.
  static const double lap = 28;

  /// The picture inside the small player.
  static const Rect thumb = Rect.fromLTWH(8, 8, 48, 48);

  final Size size;
  final bool wide;
  late final Rect picture;
  late final Rect sheet;
  late final Rect mini;

  /// Kept free inside the picture, because something lies over it.
  late final EdgeInsets seen;

  /// 0 on the smallest phone, 1 where there is room for more space between the rows.
  late final double air;
}

/// What lies on the picture: the quality, the button that shrinks the player, play and pause.
class _PictureButtons extends StatelessWidget {
  const _PictureButtons({required this.state, required this.shape});

  final _WatchTabState state;
  final _Shape shape;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final area = shape.seen.deflateRect(Offset.zero & shape.picture.size);
    return StudioOn(
      color: style.ground,
      child: Stack(
        children: <Widget>[
          Positioned(
            left: area.left,
            top: area.top,
            child: _Quality(label: state.qualityLabel),
          ),
          Positioned(
            left: area.right - 48,
            top: area.top - 8,
            child: StudioTap(
              semanticLabel: StudioCopy.minimise,
              onPressed: () => state._setMini(true),
              builder: (context, states) => Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: style.surface.withValues(
                    alpha: states.active ? 1 : 0.86,
                  ),
                  shape: BoxShape.circle,
                ),
                child: StudioGlyph(
                  GlyphKind.chevronDown,
                  size: 20,
                  color: style.text,
                ),
              ),
            ),
          ),
          // In the middle while it waits, out of the way while it plays.
          Springy(
            value: state._playing ? 1 : 0,
            builder: (context, t, button) {
              final size = 76 - 20 * t;
              final centre = Offset.lerp(
                area.center,
                area.bottomRight - const Offset(32, 32),
                t,
              )!;
              return Positioned.fromRect(
                rect: Rect.fromCenter(
                  center: centre,
                  width: size,
                  height: size,
                ),
                child: button!,
              );
            },
            child: _PlayButton(state: state),
          ),
        ],
      ),
    );
  }
}

/// The quality the player shows right now. It changes by itself on a weak network.
class _Quality extends StatelessWidget {
  const _Quality({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: style.surface.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(Corners.full),
      ),
      child: Center(
        widthFactor: 1,
        child: AnimatedSize(
          duration: Motion.reduced(context) ? Duration.zero : Motion.base,
          curve: Motion.standard,
          child: Text(label, style: style.font(13, weight: 650)),
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.state});

  final _WatchTabState state;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return StudioTap(
      onPressed: state._togglePlay,
      semanticLabel: state._playing ? StudioCopy.pause : StudioCopy.play,
      focusRadius: 40,
      sink: 0.1,
      builder: (context, states) => LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest.shortestSide;
          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: states.active
                  ? Color.lerp(style.primary, StudioStyle.onPrimary, 0.14)
                  : style.primary,
              shape: BoxShape.circle,
              boxShadow: Shadows.soft(style.ground),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                if (state.stalled)
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: CustomPaint(
                        painter: _WaitingPainter(state._clock!),
                      ),
                    ),
                  ),
                StudioGlyph(
                  state._playing ? GlyphKind.pause : GlyphKind.play,
                  size: size * 0.44,
                  color: StudioStyle.onPrimary,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The turning line in the play button while the player waits for data.
class _WaitingPainter extends CustomPainter {
  _WaitingPainter(this.clock) : super(repaint: clock);

  final StudioClock clock;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawArc(
      Offset.zero & size,
      clock.seconds * 5,
      math.pi * 1.3,
      false,
      Paint()
        ..color = StudioStyle.onPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_WaitingPainter old) => old.clock != clock;
}

/// The white sheet with the title, the seek bar, the quality and the switch for a weak network.
class _Controls extends StatelessWidget {
  const _Controls({required this.state, required this.shape});

  final _WatchTabState state;
  final _Shape shape;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final wide = shape.wide;
    final gap = 4 + 14 * shape.air * (wide ? 0.4 : 1);
    const corner = Radius.circular(_Shape.lap);
    final rows = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PhoneTitle(StudioCopy.sessions[state._session], size: 34),
        Text(
          StudioCopy.subtitle,
          style: style.font(14, color: style.muted, height: 1.2),
        ),
        SizedBox(height: gap * 0.6),
        // Moves on every frame of a playing video, so it paints on its own.
        RepaintBoundary(
          child: ValueListenableBuilder<double>(
            valueListenable: state._progress,
            builder: (context, value, _) => _Scrubber(
              value: value,
              total: state._total,
              onChanged: (next) => state._progress.value = next,
            ),
          ),
        ),
        SizedBox(height: gap),
        PhoneSegments(
          labels: StudioCopy.qualities,
          selected: state._quality,
          onSelect: (index) => state._set(() => state._quality = index),
        ),
        SizedBox(height: gap * 0.6),
        _WeakNetwork(
          on: state._weak,
          onPressed: () => state._set(() => state._weak = !state._weak),
        ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: wide
            ? const BorderRadius.horizontal(left: corner)
            : const BorderRadius.vertical(top: corner),
      ),
      child: wide
          ? Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: shape.sheet.width < 260 ? 15 : 24,
                ),
                child: rows,
              ),
            )
          : Padding(
              padding: EdgeInsets.fromLTRB(18, 16 + 6 * shape.air, 18, 0),
              child: rows,
            ),
    );
  }
}

class _WeakNetwork extends StatelessWidget {
  const _WeakNetwork({required this.on, required this.onPressed});

  final bool on;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return StudioTap(
      onPressed: onPressed,
      toggled: on,
      sink: 0.02,
      builder: (context, states) =>
          SizedBox(height: 48, child: WeakNetworkRow(on: on)),
    );
  }
}

/// The signal, the words and the switch. The sheet of the player shows it, and so does the piece
/// beside the phone.
class WeakNetworkRow extends StatelessWidget {
  const WeakNetworkRow({required this.on, super.key});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return Row(
      children: <Widget>[
        Springy(
          value: on ? 0.25 : 1,
          builder: (context, strength, _) => CustomPaint(
            size: const Size(22, 18),
            painter: SignalPainter(color: style.text, strength: strength),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                StudioCopy.weakNetwork,
                maxLines: 1,
                style: style.font(15, weight: 600),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Springy(
          value: on ? 1 : 0,
          builder: (context, t, _) {
            final shown = t.clamp(0.0, 1.0).toDouble();
            return Container(
              width: 54,
              height: 32,
              decoration: BoxDecoration(
                color: Color.lerp(
                  Color.lerp(style.quiet, style.text, 0.24),
                  style.primary,
                  shown,
                ),
                borderRadius: BorderRadius.circular(Corners.full),
              ),
              alignment: Alignment(lerpDouble(-0.76, 0.76, t)!, 0),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: StudioStyle.onPrimary,
                  shape: BoxShape.circle,
                  boxShadow: Shadows.soft(style.ground),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

String _clockText(double seconds) {
  final s = seconds.round();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// A seek bar. Drag or tap to move, arrow keys move it by 5 per cent.
class _Scrubber extends StatefulWidget {
  const _Scrubber({
    required this.value,
    required this.total,
    required this.onChanged,
  });

  final double value;
  final double total;
  final ValueChanged<double> onChanged;

  @override
  State<_Scrubber> createState() => _ScrubberState();
}

class _ScrubberState extends State<_Scrubber> {
  static const double _knob = 26;
  bool _focused = false;
  bool _held = false;

  double _moved(double by) => (widget.value + by).clamp(0.0, 1.0).toDouble();

  void _setFrom(Offset local, double width) => widget.onChanged(
    ((local.dx - _knob / 2) / (width - _knob)).clamp(0.0, 1.0).toDouble(),
  );

  void _hold(bool held) => setState(() => _held = held);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }
    final by = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => 0.05,
      LogicalKeyboardKey.arrowLeft => -0.05,
      _ => null,
    };
    if (by == null) {
      return KeyEventResult.ignored;
    }
    widget.onChanged(_moved(by));
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final times = style.font(12, color: style.muted, weight: 550);
    return Semantics(
      label: StudioCopy.seek,
      slider: true,
      value: _clockText(widget.value * widget.total),
      increasedValue: _clockText(_moved(0.05) * widget.total),
      decreasedValue: _clockText(_moved(-0.05) * widget.total),
      onIncrease: () => widget.onChanged(_moved(0.05)),
      onDecrease: () => widget.onChanged(_moved(-0.05)),
      child: Focus(
        onKeyEvent: _onKey,
        onFocusChange: (focused) => setState(() => _focused = focused),
        child: ExcludeSemantics(
          child: LayoutBuilder(
            builder: (context, box) {
              final width = box.maxWidth;
              final at = _knob / 2 + (width - _knob) * widget.value;
              return MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // On the way up, so a finger that scrolls the page never moves the video.
                  onTapUp: (d) => _setFrom(d.localPosition, width),
                  onHorizontalDragStart: (_) => _hold(true),
                  onHorizontalDragUpdate: (d) =>
                      _setFrom(d.localPosition, width),
                  onHorizontalDragEnd: (_) => _hold(false),
                  onHorizontalDragCancel: () => _hold(false),
                  child: SizedBox(
                    height: 54,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 13,
                          height: 12,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: style.quiet,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          width: at,
                          top: 13,
                          height: 12,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: style.accent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                        Positioned(
                          left: at - _knob / 2,
                          top: 19 - _knob / 2,
                          child: Springy(
                            value: _held ? 1.24 : 1,
                            builder: (context, scale, knob) =>
                                Transform.scale(scale: scale, child: knob),
                            child: Container(
                              width: _knob,
                              height: _knob,
                              decoration: BoxDecoration(
                                color: style.surface,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: style.accent,
                                  width: _focused ? 6 : 3,
                                ),
                                boxShadow: Shadows.soft(style.ground),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          bottom: 0,
                          child: Text(
                            _clockText(widget.value * widget.total),
                            style: times,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Text(_clockText(widget.total), style: times),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// What lies behind the small player: the sessions, each one opens the player.
class _Browse extends StatelessWidget {
  const _Browse({required this.state, required this.free});

  final _WatchTabState state;
  final EdgeInsets free;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final wide = free.left > 0;
    Widget words(int i) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          StudioCopy.sessions[i],
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style.font(wide ? 14 : 15, weight: 650),
        ),
        Text(
          _clockText(StudioCopy.sessionSeconds[i].toDouble()),
          style: style.font(13, color: style.muted),
        ),
      ],
    );
    Widget scene(int i) => ClipRRect(
      borderRadius: BorderRadius.circular(math.max(style.radius - 8, 8)),
      child: ScenePicture(Scene.all[i], progress: 0.5),
    );

    // The picture over the words, for the three that stand side by side.
    Widget card(int i) => StudioTap(
      onPressed: () => state._open(i),
      sink: 0.03,
      focusRadius: style.radius,
      builder: (context, states) => SizedBox.expand(
        child: PhoneTile(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: scene(i)),
              const SizedBox(height: 5),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: words(i),
              ),
            ],
          ),
        ),
      ),
    );

    Widget row(int i, double picture) => StudioTap(
      onPressed: () => state._open(i),
      sink: 0.03,
      focusRadius: style.radius,
      builder: (context, states) => PhoneTile(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: <Widget>[
            SizedBox(width: picture, height: picture, child: scene(i)),
            const SizedBox(width: 12),
            Expanded(child: words(i)),
          ],
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        wide ? free.left + 4 : 16,
        wide ? 14 : free.top + 8,
        wide ? 12 : 16,
        // Down to the small player on a phone on its side, see _Shape.mini.
        wide ? 64 + 12 + 10 : 0,
      ),
      child: wide
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const PhoneTitle(StudioCopy.appName, size: 34),
                const SizedBox(height: 8),
                Expanded(
                  child: Row(
                    spacing: 10,
                    children: <Widget>[
                      for (var i = 0; i < StudioCopy.sessions.length; i++)
                        Expanded(child: card(i)),
                    ],
                  ),
                ),
              ],
            )
          : LayoutBuilder(
              builder: (context, box) {
                // The three rows fill the screen down to the small player.
                final room = box.maxHeight - free.bottom - 74 - 58;
                final picture = (room / StudioCopy.sessions.length - 26)
                    .clamp(56, 104)
                    .toDouble();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const PhoneTitle(StudioCopy.appName, size: 40),
                    const SizedBox(height: 13),
                    for (var i = 0; i < StudioCopy.sessions.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: row(i, picture),
                      ),
                  ],
                );
              },
            ),
    );
  }
}

/// The small player over the tab bar.
class _MiniBar extends StatelessWidget {
  const _MiniBar({required this.state});

  final _WatchTabState state;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: StudioTap(
            onPressed: () => state._setMini(false),
            semanticLabel: StudioCopy.openPlayer,
            sink: 0.02,
            builder: (context, states) => SizedBox.expand(
              child: Padding(
                padding: const EdgeInsets.only(left: 68, right: 56),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    StudioCopy.sessions[state._session],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style.font(15, weight: 650),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 6,
          top: 0,
          bottom: 0,
          child: Center(
            child: StudioTap(
              onPressed: state._togglePlay,
              semanticLabel: state._playing
                  ? StudioCopy.pause
                  : StudioCopy.play,
              focusRadius: 24,
              sink: 0.12,
              builder: (context, states) => SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: StudioGlyph(
                    state._playing ? GlyphKind.pause : GlyphKind.play,
                    size: 26,
                    color: style.accent,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
