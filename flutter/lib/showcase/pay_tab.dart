import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../content/copy.dart';
import '../design/motion.dart';
import '../design/shape.dart';
import 'studio_clock.dart';
import 'studio_glyph.dart';
import 'studio_remote.dart';
import 'studio_style.dart';
import 'studio_tone.dart';
import 'studio_widgets.dart';

enum _Step { scan, amount, confirm, paid }

/// Pay: tap a code, type an amount on a keypad, confirm with a fingerprint, see the receipt.
///
/// Mirrors the payment flows on NCash (QR payments, the transaction flow, biometric login).
/// Nothing is sent anywhere. The code is not a real QR code.
class PayTab extends StatefulWidget {
  const PayTab({required this.active, required this.free, super.key});

  /// Whether this tab is on the screen.
  final bool active;

  /// The space the camera and the tab bar take from the screen.
  final EdgeInsets free;

  @override
  State<PayTab> createState() => _PayTabState();
}

class _PayTabState extends State<PayTab> with TickerProviderStateMixin {
  static const int _maxLength = 7;

  _Step _step = _Step.scan;
  String _digits = '';
  StudioClock? _clock;
  StudioRemote? _remote;

  /// The reading of the fingerprint.
  late final AnimationController _reading = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  /// How much of the screen the brand colour fills: all of it for the code and the receipt.
  late final AnimationController _filled = AnimationController(
    vsync: this,
    duration: Motion.slow,
    value: 1,
  );

  /// Holds the keyboard focus from one step to the next, and reads digits from a real keyboard.
  final FocusNode _keyboard = FocusNode(debugLabel: 'Pay', skipTraversal: true);

  /// The amount as typed, with a 0 when nothing is typed yet.
  String get amount => _digits.isEmpty ? '0' : _digits;

  bool get hasAmount => (double.tryParse(amount) ?? 0) > 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _clock = StudioClockScope.of(context);
    _remote = StudioRemoteScope.of(context);
    _askForClock();
    _takeRemote();
    _tellTone();
  }

  @override
  void didUpdateWidget(PayTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _askForClock();
    _takeRemote();
  }

  /// The card beside the phone does the next step.
  void _takeRemote() => widget.active
      ? _remote?.attach(this, (act, value) => _next())
      : _remote?.detach(this);

  /// The code and the receipt fill the screen with the brand colour.
  bool get _onBrand => _step == _Step.scan || _step == _Step.paid;

  void _tellTone() =>
      StudioTone(deep: _onBrand || StudioStyle.of(context).night)
          .dispatch(context);

  /// Only the scan line moves by itself.
  void _askForClock() =>
      _clock?.need(this, wanted: widget.active && _step == _Step.scan);

  void _go(_Step step) {
    setState(() {
      _step = step;
      if (step == _Step.scan) {
        _digits = '';
        _reading.value = 0;
      }
    });
    _askForClock();
    _tellTone();
    final target = _onBrand ? 1.0 : 0.0;
    if (Motion.reduced(context)) {
      _filled.value = target;
    } else {
      unawaited(_filled.animateTo(target, curve: Motion.standard));
    }
    _keyboard.requestFocus();
  }

  void _key(String key) {
    setState(() {
      if (key == 'back') {
        if (_digits.isNotEmpty) {
          _digits = _digits.substring(0, _digits.length - 1);
        }
        return;
      }
      if (_digits.length >= _maxLength) {
        return;
      }
      if (key == '.') {
        if (_digits.contains('.')) {
          return;
        }
        _digits = _digits.isEmpty ? '0.' : '$_digits.';
        return;
      }
      // At most two decimals, no leading zeros.
      final dot = _digits.indexOf('.');
      if (dot != -1 && _digits.length - dot > 2) {
        return;
      }
      _digits = _digits == '0' ? key : '$_digits$key';
    });
  }

  void _confirm() {
    if (_reading.isAnimating) {
      return;
    }
    if (Motion.reduced(context) || studioHoldStill) {
      _go(_Step.paid);
      return;
    }
    unawaited(
      _reading.forward(from: 0).whenComplete(() {
        if (mounted && _reading.isCompleted) {
          _go(_Step.paid);
        }
      }),
    );
  }

  void _next() {
    switch (_step) {
      case _Step.scan:
        _go(_Step.amount);
      case _Step.amount:
        if (hasAmount) {
          _go(_Step.confirm);
        }
      case _Step.confirm:
        _confirm();
      case _Step.paid:
        _go(_Step.scan);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final keys = HardwareKeyboard.instance;
    if (event is KeyUpEvent ||
        keys.isControlPressed ||
        keys.isMetaPressed ||
        keys.isAltPressed) {
      return KeyEventResult.ignored;
    }
    // Enter belongs to a button that has the focus. Only between two steps nothing has it.
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.enter &&
        node.hasPrimaryFocus) {
      _next();
      return KeyEventResult.handled;
    }
    if (_step != _Step.amount) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _key('back');
      return KeyEventResult.handled;
    }
    final typed = event.character;
    if (typed != null && RegExp(r'^[0-9.]$').hasMatch(typed)) {
      _key(typed);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _remote?.detach(this);
    _clock?.need(this, wanted: false);
    _reading.dispose();
    _filled.dispose();
    _keyboard.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final reduced = Motion.reduced(context);
    return Focus(
      focusNode: _keyboard,
      onKeyEvent: _onKey,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final free = widget.free;
          final wide = size.width > size.height;
          final step = switch (_step) {
            _Step.scan => _Scan(wide: wide, onScanned: _next),
            _Step.amount => _Amount(
              wide: wide,
              amount: amount,
              onKey: _key,
              onContinue: hasAmount ? _next : null,
            ),
            _Step.confirm => _Confirm(
              wide: wide,
              amount: amount,
              reading: _reading,
              onConfirm: _next,
            ),
            _Step.paid => _Paid(wide: wide, amount: amount, onDone: _next),
          };
          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              CustomPaint(
                painter: _FillPainter(
                  filled: _filled,
                  from: style.bg,
                  to: style.flood,
                  // The colour comes out of the button that was pressed.
                  centre: Offset(
                    wide
                        ? (_step == _Step.confirm || _step == _Step.paid
                              ? 0.75
                              : 0.35)
                        : 0.5,
                    wide ? 0.5 : 0.56,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  free.left + 18,
                  free.top + (wide ? 0 : 6),
                  free.right + 18,
                  free.bottom,
                ),
                child: StudioOn(
                  color: _onBrand ? style.flood : style.bg,
                  child: AnimatedSwitcher(
                    duration: Motion.base,
                    reverseDuration: Motion.fast,
                    switchInCurve: Motion.standard,
                    layoutBuilder: (current, previous) => Stack(
                      fit: StackFit.expand,
                      children: <Widget>[...previous, ?current],
                    ),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: AnimatedBuilder(
                        animation: animation,
                        builder: (context, child) => Transform.translate(
                          offset: Offset(
                            0,
                            reduced ? 0 : 22 * (1 - animation.value),
                          ),
                          child: child,
                        ),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey<_Step>(_step),
                      child: step,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The brand colour as a circle that grows out of a button until it fills the screen.
class _FillPainter extends CustomPainter {
  _FillPainter({
    required this.filled,
    required this.from,
    required this.to,
    required this.centre,
  }) : super(repaint: filled);

  final Animation<double> filled;
  final Color from;
  final Color to;

  /// 0 to 1 in both directions.
  final Offset centre;

  @override
  void paint(Canvas canvas, Size size) {
    final t = filled.value;
    final all = Offset.zero & size;
    canvas.drawRect(all, Paint()..color = t >= 1 ? to : from);
    if (t > 0 && t < 1) {
      final at = Offset(centre.dx * size.width, centre.dy * size.height);
      canvas
        ..save()
        ..clipRect(all)
        ..drawCircle(
          at,
          size.bottomRight(Offset.zero).distance * t,
          Paint()..color = to,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_FillPainter old) =>
      old.from != from || old.to != to || old.centre != centre;
}

/// Two halves side by side on a phone on its side.
class _Halves extends StatelessWidget {
  const _Halves({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(child: left),
      const SizedBox(width: 18),
      Expanded(child: right),
    ],
  );
}

class _Scan extends StatelessWidget {
  const _Scan({required this.wide, required this.onScanned});

  final bool wide;
  final VoidCallback onScanned;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final head = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const PhoneTitle(
          StudioCopy.pay,
          size: 40,
          color: StudioStyle.onPrimary,
        ),
        const SizedBox(height: 4),
        Text(
          StudioCopy.store,
          style: style.font(16, weight: 550, color: StudioStyle.onPrimary),
        ),
      ],
    );
    final hint = Text(
      StudioCopy.scanHint,
      style: style.font(16, weight: 700, color: StudioStyle.onPrimary),
    );
    final code = Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: StudioTap(
          onPressed: onScanned,
          semanticLabel: StudioCopy.scanHint,
          focusRadius: 32,
          minSize: Size.zero,
          sink: 0.05,
          builder: (context, states) => CustomPaint(
            painter: const _CornersPainter(),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: style.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: style.edge,
                  boxShadow: Shadows.lifted(style.flood),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      RepaintBoundary(
                        child: CustomPaint(painter: _CodePainter(style.text)),
                      ),
                      RepaintBoundary(
                        child: CustomPaint(
                          painter: _ScanLinePainter(
                            StudioClockScope.of(context),
                            style.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (wide) {
      return _Halves(
        left: code,
        right: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[head, const SizedBox(height: 18), hint],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        head,
        const SizedBox(height: 10),
        Expanded(child: code),
        const SizedBox(height: 10),
        Center(child: hint),
        const SizedBox(height: 14),
      ],
    );
  }
}

/// The four round corners of a camera's view around the code.
class _CornersPainter extends CustomPainter {
  const _CornersPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const radius = 34.0;
    const inset = 2.0;
    final leg = size.width * 0.06;
    final pen = Paint()
      ..color = StudioStyle.onPrimary.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var quarter = 0; quarter < 4; quarter++) {
      canvas
        ..save()
        ..translate(size.width / 2, size.height / 2)
        ..rotate(quarter * math.pi / 2)
        ..translate(-size.width / 2 + inset, -size.height / 2 + inset)
        ..drawPath(
          Path()
            ..moveTo(0, radius + leg)
            ..lineTo(0, radius)
            ..arcToPoint(
              const Offset(radius, 0),
              radius: const Radius.circular(radius),
            )
            ..lineTo(radius + leg, 0),
          pen,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_CornersPainter oldDelegate) => false;
}

/// A made-up code: three finder squares and a fixed scatter of dots. Not a real QR code.
class _CodePainter extends CustomPainter {
  const _CodePainter(this.color);

  final Color color;

  static const int _n = 21;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _n;
    final fill = Paint()..color = color;

    bool inFinder(int x, int y) =>
        (x < 8 && y < 8) || (x >= _n - 8 && y < 8) || (x < 8 && y >= _n - 8);

    var seed = 11;
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        if (!inFinder(x, y) && (seed >> 16) % 100 < 48) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                (x + 0.06) * cell,
                (y + 0.06) * cell,
                cell * 0.88,
                cell * 0.88,
              ),
              Radius.circular(cell * 0.34),
            ),
            fill,
          );
        }
      }
    }
    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = cell;
    for (final origin in <Offset>[
      Offset.zero,
      Offset((_n - 7) * cell, 0),
      Offset(0, (_n - 7) * cell),
    ]) {
      final box = origin & Size.square(cell * 7);
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(
            box.deflate(cell / 2),
            Radius.circular(cell * 1.7),
          ),
          ring,
        )
        ..drawRRect(
          RRect.fromRectAndRadius(
            box.deflate(cell * 2),
            Radius.circular(cell * 0.9),
          ),
          fill,
        );
    }
  }

  @override
  bool shouldRepaint(_CodePainter oldDelegate) => oldDelegate.color != color;
}

/// A line that goes up and down over the code, once every 2.4 seconds.
class _ScanLinePainter extends CustomPainter {
  _ScanLinePainter(this.clock, this.color) : super(repaint: clock);

  final StudioClock clock;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * (0.5 + 0.47 * math.sin(clock.seconds * 2.6));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-9, y - 2.5, size.width + 18, 5),
        const Radius.circular(3),
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_ScanLinePainter old) =>
      old.color != color || old.clock != clock;
}

/// Who is paid and how much. In the same place while the amount is typed and confirmed.
class _Sum extends StatelessWidget {
  const _Sum({required this.amount, this.size = 60, this.onBrand = false});

  final String amount;

  /// Font size of the number.
  final double size;
  final bool onBrand;

  /// The height the sum gets on a screen of [room], when the keypad stands under it.
  static double heightFor(double room) =>
      math.max(92, room - _Amount.button - _Amount.tallestKeypad);

  /// The largest number that stands well in [height].
  static double sizeFor(double height) =>
      (height * 0.56).clamp(56, 88).toDouble();

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          StudioCopy.store,
          style: style.font(
            15,
            weight: 550,
            color: onBrand ? StudioStyle.onPrimary : style.muted,
          ),
        ),
        const SizedBox(height: 4),
        Semantics(
          label: StudioCopy.amount,
          value: '\$$amount',
          child: ExcludeSemantics(
            child: PhoneTitle(
              '\$$amount',
              size: size,
              color: onBrand ? StudioStyle.onPrimary : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount({
    required this.wide,
    required this.amount,
    required this.onKey,
    required this.onContinue,
  });

  final bool wide;
  final String amount;
  final ValueChanged<String> onKey;
  final VoidCallback? onContinue;

  /// The button with the space around it, and the tallest the four rows of keys get.
  static const double button = 66;
  static const double tallestKeypad = 4 * 82;

  static const List<List<String>> _keys = <List<String>>[
    <String>['1', '2', '3'],
    <String>['4', '5', '6'],
    <String>['7', '8', '9'],
    <String>['.', '0', 'back'],
  ];

  @override
  Widget build(BuildContext context) {
    final keypad = Column(
      children: <Widget>[
        for (final row in _keys)
          Expanded(
            child: Row(
              children: <Widget>[
                for (final key in row)
                  Expanded(
                    child: _Key(label: key, onKey: onKey),
                  ),
              ],
            ),
          ),
      ],
    );
    final go = PhoneButton(
      label: StudioCopy.continueLabel,
      onPressed: onContinue,
    );
    if (wide) {
      return _Halves(
        left: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Sum(amount: amount),
            go,
          ],
        ),
        right: keypad,
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final sum = _Sum.heightFor(box.maxHeight);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: sum,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _Sum(amount: amount, size: _Sum.sizeFor(sum)),
              ),
            ),
            Expanded(child: keypad),
            const SizedBox(height: 8),
            go,
            const SizedBox(height: 6),
          ],
        );
      },
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onKey});

  final String label;
  final ValueChanged<String> onKey;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final isBack = label == 'back';
    return StudioTap(
      onPressed: () => onKey(label),
      semanticLabel: isBack ? StudioCopy.delete : label,
      focusRadius: style.radius,
      sink: 0.1,
      builder: (context, states) => SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: AnimatedContainer(
            duration: Motion.fast,
            decoration: BoxDecoration(
              color: Color.lerp(
                style.bg,
                style.ground,
                states.pressed ? 0.85 : (states.active ? 0.6 : 0.3),
              ),
              borderRadius: BorderRadius.circular(style.radius),
            ),
            alignment: Alignment.center,
            child: isBack
                ? StudioGlyph(GlyphKind.backspace, size: 24, color: style.text)
                : Text(label, style: style.font(24, weight: 600, height: 1)),
          ),
        ),
      ),
    );
  }
}

class _Confirm extends StatelessWidget {
  const _Confirm({
    required this.wide,
    required this.amount,
    required this.reading,
    required this.onConfirm,
  });

  final bool wide;
  final String amount;
  final AnimationController reading;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final finger = StudioTap(
      onPressed: onConfirm,
      semanticLabel: StudioCopy.fingerprint,
      focusRadius: 80,
      sink: 0.08,
      builder: (context, states) => Container(
        width: 152,
        height: 152,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: states.active
              ? Color.lerp(style.surface, style.ground, 0.2)
              : style.surface,
          border: style.edge,
          boxShadow: Shadows.lifted(style.ground),
        ),
        padding: const EdgeInsets.all(30),
        child: AnimatedBuilder(
          animation: reading,
          builder: (context, _) => CustomPaint(
            painter: FingerprintPainter(
              color: style.accent,
              progress: reading.value,
            ),
          ),
        ),
      ),
    );
    final hint = Text(
      StudioCopy.confirmHint,
      textAlign: wide ? TextAlign.start : TextAlign.center,
      style: style.font(15, weight: 600, color: style.muted),
    );
    if (wide) {
      return _Halves(
        left: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Sum(amount: amount),
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerLeft, child: hint),
          ],
        ),
        right: Center(child: finger),
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final sum = _Sum.heightFor(box.maxHeight);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: sum,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _Sum(amount: amount, size: _Sum.sizeFor(sum)),
              ),
            ),
            Expanded(child: Center(child: finger)),
            hint,
            const SizedBox(height: 22),
          ],
        );
      },
    );
  }
}

class _Paid extends StatelessWidget {
  const _Paid({required this.wide, required this.amount, required this.onDone});

  final bool wide;
  final String amount;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final check = Center(
      child: _PopIn(
        child: Container(
          width: 104,
          height: 104,
          decoration: BoxDecoration(
            color: style.surface,
            shape: BoxShape.circle,
            border: style.edge,
            boxShadow: Shadows.lifted(style.flood),
          ),
          alignment: Alignment.center,
          child: StudioGlyph(GlyphKind.check, color: style.accent, size: 56),
        ),
      ),
    );
    final receipt = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          StudioCopy.paid,
          style: style.font(18, weight: 700, color: StudioStyle.onPrimary),
        ),
        const SizedBox(height: 2),
        _Sum(amount: amount, onBrand: true),
        Text(
          StudioCopy.reference,
          style: style.font(15, weight: 550, color: StudioStyle.onPrimary),
        ),
      ],
    );
    final done = PhoneButton(
      label: StudioCopy.done,
      onPressed: onDone,
      light: true,
    );
    if (wide) {
      return _Halves(
        left: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[receipt, done],
        ),
        right: check,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(child: check),
        receipt,
        const SizedBox(height: 18),
        done,
        const SizedBox(height: 6),
      ],
    );
  }
}

/// Grows to its full size once.
class _PopIn extends StatefulWidget {
  const _PopIn({required this.child});

  final Widget child;

  @override
  State<_PopIn> createState() => _PopInState();
}

class _PopInState extends State<_PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _scale = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && !Motion.reduced(context)) {
      _scale.value = 0.8;
      springTo(_scale, 1, duration: Motion.slow);
    }
    _started = true;
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}
