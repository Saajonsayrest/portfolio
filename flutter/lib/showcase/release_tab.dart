import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../content/copy.dart';
import '../design/motion.dart';
import '../widgets/balanced_text.dart';
import 'studio_app.dart';
import 'studio_glyph.dart';
import 'studio_remote.dart';
import 'studio_style.dart';
import 'studio_widgets.dart';

/// The steps of the rollout: when each one starts, 0 to 1 of the whole run, and how many of a
/// hundred users have the update after it.
const List<(double, int)> _steps = <(double, int)>[
  (0.02, 1),
  (0.24, 10),
  (0.48, 50),
  (0.74, 100),
];

/// How long the users of one step take to light up.
const double _lighting = 0.17;

/// How far step [i] is at [run], 0 to 1.
double _done(int i, double run) =>
    ((run - _steps[i].$1) / _lighting).clamp(0.0, 1.0).toDouble();

/// 1 in the middle of a step and 0 when it is done, for the users that are just getting it.
double _busy(double run) {
  var busy = 0.0;
  for (var i = 0; i < _steps.length; i++) {
    busy = math.max(busy, math.sin(math.pi * _done(i, run)));
  }
  return busy;
}

double _usersAt(double run) {
  var users = 0.0;
  for (var i = 0; i < _steps.length; i++) {
    final before = i == 0 ? 0 : _steps[i - 1].$2;
    users +=
        (_steps[i].$2 - before) * Curves.easeInOut.transform(_done(i, run));
  }
  return users;
}

/// Release: a new version goes out in steps, to 1, 10, 50 and then all of a hundred users. It can be
/// held at any moment, and the line without crashes is drawn along with it.
///
/// Mirrors the staged rollouts on Classic Tech. The app and its users are made up.
class ReleaseTab extends StatefulWidget {
  const ReleaseTab({required this.active, required this.free, super.key});

  /// Whether this is the scene on the screen.
  final bool active;

  /// The space the camera and other things take from the screen.
  final EdgeInsets free;

  @override
  State<ReleaseTab> createState() => _ReleaseTabState();
}

class _ReleaseTabState extends State<ReleaseTab> with TickerProviderStateMixin {
  /// The tick of the signed build. It comes by itself when the scene opens.
  late final AnimationController _sign = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 6000),
  )..addListener(_look);

  /// The step that has started, 0 before the first one. The words change only with it.
  final ValueNotifier<int> _step = ValueNotifier<int>(0);
  bool _going = false;
  StudioRemote? _remote;

  int get _share => _step.value == 0 ? 0 : _steps[_step.value - 1].$2;

  @override
  void didUpdateWidget(ReleaseTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _takeRemote();
  }

  /// The ring beside the phone shows the same share, and a tap on it is a tap on the button.
  void _takeRemote() => widget.active
      ? (_remote
          ?..attach(this, (act, value) => _onButton())
          ..tell(StudioAct.release, _share))
      : _remote?.detach(this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _remote = StudioRemoteScope.of(context);
    _takeRemote();
    if (_sign.isDismissed) {
      if (Motion.reduced(context)) {
        _sign.value = 1;
      } else {
        unawaited(_sign.forward());
      }
    }
  }

  void _look() {
    _step.value = _steps.where((step) => _run.value >= step.$1).length;
    if (widget.active) {
      _remote?.tell(StudioAct.release, _share);
    }
    if (_run.value >= 1 && _going) {
      setState(() => _going = false);
    }
  }

  void _onButton() {
    if (_run.value >= 1) {
      _run.value = 0;
      setState(() => _going = false);
      return;
    }
    if (_going) {
      _run.stop();
      setState(() => _going = false);
      return;
    }
    if (Motion.reduced(context)) {
      _run.value = 1;
      setState(() {});
      return;
    }
    setState(() => _going = true);
    unawaited(_run.forward());
  }

  @override
  void dispose() {
    _remote?.detach(this);
    _sign.dispose();
    _run.dispose();
    _step.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final (status, button) = switch (_run.value) {
      >= 1 => (StudioCopy.everyone, StudioCopy.again),
      <= 0 when !_going => (StudioCopy.signed, StudioCopy.release),
      _ when _going => (StudioCopy.rollingOut, StudioCopy.pause),
      _ => (StudioCopy.onHold, StudioCopy.goOn),
    };

    final head = Row(
      children: <Widget>[
        StudioIcon(style),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${style.name} ${StudioCopy.version}',
                maxLines: 1,
                style: style.font(17, weight: 700),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style.font(14, color: style.muted),
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final steps = Column(
      children: <Widget>[
        RepaintBoundary(
          child: CustomPaint(
            size: const Size(double.infinity, 30),
            painter: _StepsPainter(style: style, sign: _sign, run: _run),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: <Widget>[
            for (final label in StudioCopy.rollout)
              Expanded(
                // "Signed" is a little wider than its step on the narrowest phone.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: style.font(13, weight: 600, color: style.muted),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
    final crashes = PhoneTile(
      padding: const EdgeInsets.fromLTRB(16, 9, 14, 9),
      child: Row(
        children: <Widget>[
          Text(StudioCopy.crashFree, style: style.font(14, weight: 650)),
          const SizedBox(width: 14),
          Expanded(
            child: RepaintBoundary(
              child: CustomPaint(
                size: const Size(double.infinity, 26),
                painter: _CalmLinePainter(style: style, run: _run),
              ),
            ),
          ),
        ],
      ),
    );
    final go = PhoneButton(label: button, onPressed: _onButton);
    final users = RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _UsersPainter(style: style, run: _run),
      ),
    );

    return ColoredBox(
      color: style.bg,
      child: Padding(
        padding: widget.free + const EdgeInsets.symmetric(horizontal: 18),
        child: LayoutBuilder(
          builder: (context, box) {
            final height = box.maxHeight;
            if (box.maxWidth > height * 1.3) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _Share(step: _step, size: math.min(72, height * 0.26)),
                        const SizedBox(height: 12),
                        Expanded(child: users),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[head, steps, crashes, go],
                    ),
                  ),
                ],
              );
            }
            // More air between the parts on a taller phone.
            final gap = (height * 0.028).clamp(8, 22).toDouble();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                head,
                SizedBox(height: gap),
                _Share(
                  step: _step,
                  size: (height * 0.155).clamp(54, 104).toDouble(),
                  // On a short screen the words stand beside the number, so the users get the room.
                  beside: height < 430,
                ),
                SizedBox(height: gap),
                Expanded(child: users),
                SizedBox(height: gap * 1.2),
                steps,
                SizedBox(height: gap),
                crashes,
                SizedBox(height: gap),
                go,
                SizedBox(height: math.min(gap, 10)),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// How many have the update, in letters as wide as the number needs.
class _Share extends StatelessWidget {
  const _Share({required this.step, required this.size, this.beside = false});

  final ValueNotifier<int> step;
  final double size;

  /// The words stand beside the number and not under it.
  final bool beside;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: step,
      builder: (context, step, _) {
        final share = step == 0 ? 0 : _steps[step - 1].$2;
        final number = PhoneTitle('$share%', size: size);
        final words = BalancedText(
          StudioCopy.users,
          style: style.font(15, weight: 550, color: style.muted),
        );
        return MergeSemantics(
          child: beside
              ? Row(
                  children: <Widget>[
                    // As wide as the longest number, so the words stand still.
                    SizedBox(width: size * 2.1, child: number),
                    const SizedBox(width: 12),
                    // Breaks into two even lines.
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 112),
                        child: words,
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[number, words],
                ),
        );
      },
    );
  }
}

/// A hundred users. Each one lights up when the update reaches it.
class _UsersPainter extends CustomPainter {
  _UsersPainter({required this.style, required this.run}) : super(repaint: run);

  final StudioStyle style;
  final Animation<double> run;

  static const int _all = 100;

  /// The order in which the users of a grid with that many columns get the update: it spreads from
  /// the first one, and not quite evenly.
  static final Map<int, List<int>> _orders = <int, List<int>>{};

  static List<int> _orderFor(int columns) => _orders[columns] ??= () {
    final rows = _all ~/ columns;
    var seed = 7;
    final near = <double>[
      for (var i = 0; i < _all; i++)
        () {
          seed = (seed * 1103515245 + 12345) & 0x7fffffff;
          final x = (i % columns - columns * 0.3) / columns;
          final y = (i ~/ columns - rows * 0.4) / rows;
          return math.sqrt(x * x + y * y) + (seed >> 16) % 100 / 420;
        }(),
    ];
    final order = List<int>.generate(_all, (i) => i)
      ..sort((a, b) => near[a].compareTo(near[b]));
    // Turned around: for each user its place in the row.
    final places = List<int>.filled(_all, 0);
    for (final (place, user) in order.indexed) {
      places[user] = place;
    }
    return places;
  }();

  @override
  void paint(Canvas canvas, Size size) {
    var columns = 10;
    var cell = 0.0;
    for (final option in const <int>[10, 20, 25]) {
      final fits = math.min(size.width / option, size.height / (_all / option));
      if (fits > cell) {
        cell = fits;
        columns = option;
      }
    }
    final rows = _all ~/ columns;
    // The columns reach from edge to edge. The rows get the same step where there is room for it.
    final across = size.width / columns;
    final down = math.min(size.height / rows, across * 1.12);
    final top = (size.height - down * rows) / 2;
    // Each user fills its place, so on a low screen they are wider than high.
    final high = math.min(across, down) * 0.74;
    final wide = math.min(across * 0.74, high * 2.2);
    final places = _orderFor(columns);
    final users = _usersAt(run.value);
    final quiet = Paint()..color = style.quiet;
    // While a step runs, the last few that got it are still growing.
    final growing = 1 + users * 0.12 * _busy(run.value);
    for (var i = 0; i < _all; i++) {
      final lit = ((users - places[i]) / growing).clamp(0.0, 1.0).toDouble();
      final centre = Offset(
        (i % columns + 0.5) * across,
        top + (i ~/ columns + 0.5) * down,
      );
      void tile(double grown, Paint paint) => canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: centre,
            width: wide * grown,
            height: high * grown,
          ),
          Radius.circular(high * grown * 0.4),
        ),
        paint,
      );
      if (lit < 1) {
        tile(1, quiet);
      }
      if (lit > 0) {
        tile(Curves.easeOut.transform(lit), Paint()..color = style.primary);
      }
    }
  }

  @override
  bool shouldRepaint(_UsersPainter old) => old.style != style || old.run != run;
}

/// The signed build and the four steps, each with a tick when it is done, on a line that fills up.
class _StepsPainter extends CustomPainter {
  _StepsPainter({required this.style, required this.sign, required this.run})
    : super(repaint: Listenable.merge(<Listenable>[sign, run]));

  final StudioStyle style;
  final Animation<double> sign;
  final Animation<double> run;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 5;
    final each = size.width / count;
    final middle = size.height / 2;
    double xOf(int i) => (i + 0.5) * each;
    Paint pen(Color color) => Paint()
      ..color = color
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(xOf(0), middle),
      Offset(xOf(count - 1), middle),
      pen(style.quiet),
    );
    final signed = ((sign.value - 0.45) / 0.55).clamp(0.0, 1.0).toDouble();
    for (var i = 1; i < count; i++) {
      final along = _done(i - 1, run.value);
      if (along > 0) {
        canvas.drawLine(
          Offset(xOf(i - 1), middle),
          Offset(xOf(i - 1) + each * along, middle),
          pen(style.primary),
        );
      }
    }
    for (var i = 0; i < count; i++) {
      final done = i == 0
          ? signed
          : ((_done(i - 1, run.value) - 0.6) / 0.4).clamp(0.0, 1.0).toDouble();
      final centre = Offset(xOf(i), middle);
      canvas
        ..drawCircle(centre, 15, Paint()..color = style.bg)
        ..drawCircle(centre, 12, Paint()..color = style.quiet);
      if (done > 0) {
        final grown = Curves.easeOut.transform(done);
        canvas.drawCircle(centre, 14 * grown, Paint()..color = style.primary);
        paintGlyph(
          canvas,
          Rect.fromCircle(center: centre, radius: 10 * grown),
          GlyphKind.check,
          StudioStyle.onPrimary,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_StepsPainter old) =>
      old.style != style || old.sign != sign || old.run != run;
}

/// The share of visits without a crash: a line that stays high and calm while the update goes out.
class _CalmLinePainter extends CustomPainter {
  _CalmLinePainter({required this.style, required this.run})
    : super(repaint: run);

  final StudioStyle style;
  final Animation<double> run;

  @override
  void paint(Canvas canvas, Size size) {
    double yOf(double x) =>
        size.height *
        (0.42 +
            0.10 * math.sin(x * 17) * math.sin(x * 5 + 1) +
            0.07 * math.sin(x * 41));
    Paint pen(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Path upTo(double end) {
      final path = Path()..moveTo(0, yOf(0));
      const steps = 60;
      for (var i = 1; i <= steps * end; i++) {
        path.lineTo(i / steps * size.width, yOf(i / steps));
      }
      return path..lineTo(end * size.width, yOf(end));
    }

    canvas.drawPath(upTo(1), pen(style.quiet));
    if (run.value > 0) {
      canvas
        ..drawPath(upTo(run.value), pen(style.accent))
        ..drawCircle(
          Offset(run.value * size.width, yOf(run.value)),
          5.5,
          Paint()..color = style.accent,
        );
    }
  }

  @override
  bool shouldRepaint(_CalmLinePainter old) =>
      old.style != style || old.run != run;
}
