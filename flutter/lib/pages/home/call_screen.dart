import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/routes.dart';
import '../../content/site.dart';
import '../../design/motion.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/pressable.dart';
import '../../widgets/site_link.dart';

/// The screen of a phone that rings, with Sajon calling. A live widget, no picture of a screen.
///
/// It is drawn at one fixed size and scaled to the phone it stands in, the way a screenshot is, so
/// a larger text setting does not break it. The two round buttons work with a pointer. They are
/// left out of the Tab order and of the screen reader, because the same two links stand beside the
/// title.
class CallScreen extends StatelessWidget {
  const CallScreen({super.key});

  static const String portrait = 'assets/photo/cover.webp';

  /// Where his hair starts, as a share of the height of the photo.
  static const double hair = 0.489;

  /// The size everything below is drawn for.
  static const Size _drawn = Size(300, 650);

  /// Width divided by height of the screen, the shape of the screenshots beside it.
  static double get ratio => _drawn.width / _drawn.height;

  /// The photo is as tall as the screen and wider than it. The face stands in the middle.
  static const double _portraitWidth = 494;
  static const double _portraitLeft = -164;

  /// The green of the answer button. Deep enough for a white icon.
  static const Color _answer = Color(0xFF15893F);

  @override
  Widget build(BuildContext context) {
    return ExcludeFocus(
      child: ExcludeSemantics(
        child: SelectionContainer.disabled(
          child: MediaQuery.withNoTextScaling(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox.fromSize(
                size: _drawn,
                child: ColoredBox(
                  color: SiteColors.popFill,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      const Positioned(
                        left: _portraitLeft,
                        bottom: 0,
                        width: _portraitWidth,
                        child: Image(
                          image: AssetImage(portrait),
                          fit: BoxFit.fitWidth,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                      const Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: 44,
                        child: CustomPaint(painter: _StatusBarPainter()),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        top: 66,
                        child: Column(
                          children: <Widget>[
                            Text(
                              site.name,
                              maxLines: 1,
                              style: _words(35, 700, height: 1.15),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              HomeCopy.callRole,
                              maxLines: 1,
                              style: _words(17, 550),
                            ),
                          ],
                        ),
                      ),
                      // Dusk over the jacket, the way a phone darkens a photo behind the buttons of
                      // a call. White words need it.
                      const Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 215,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                Color(0x0006182A),
                                Color(0xB306182A),
                                Color(0xE606182A),
                              ],
                              stops: <double>[0, 0.55, 1],
                            ),
                          ),
                        ),
                      ),
                      const Positioned(
                        left: 4,
                        bottom: 28,
                        child: _CallButton(
                          label: HomeCopy.callWork,
                          href: '/work/',
                          // Clear glass over the jacket.
                          fill: Color(0x47FFFFFF),
                          icon: _AppsPainter(Colors.white),
                        ),
                      ),
                      const Positioned(
                        right: 4,
                        bottom: 28,
                        child: _CallButton(
                          label: HomeCopy.callStart,
                          href: contactPath,
                          fill: _answer,
                          icon: _RingingPainter(Colors.white),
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
  }

  static TextStyle _words(
    double size,
    double weight, {
    double height = 1.3,
    Color color = SiteColors.ink,
  }) => TextStyle(
    fontFamily: kTextFamily,
    fontSize: size,
    height: height,
    color: color,
    fontVariations: <FontVariation>[FontVariation('wght', weight)],
  );
}

/// One round button of the call, with its label under it. A real link.
class _CallButton extends StatelessWidget {
  const _CallButton({
    required this.label,
    required this.href,
    required this.fill,
    required this.icon,
  });

  final String label;
  final String href;
  final Color fill;
  final CustomPainter icon;

  static const double _round = 68;

  @override
  Widget build(BuildContext context) {
    return SiteLink(
      href: href,
      // The label belongs to the button, so a tap on it counts too.
      minSize: const Size(96, 104),
      builder: (context, states) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AnimatedScale(
            scale: _scale(context, states),
            duration: Motion.fast,
            curve: Motion.standard,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                // The light edge that makes it look like glass. No real blur: the phone already
                // moves with the row, and what lies behind is one plain colour.
                border: Border.all(color: const Color(0x73FFFFFF), width: 1.5),
              ),
              child: SizedBox.square(
                dimension: _round,
                child: Center(
                  child: CustomPaint(
                    size: const Size.square(34),
                    painter: icon,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            style: CallScreen._words(16, 600, height: 1.2, color: Colors.white),
          ),
        ],
      ),
    );
  }

  static double _scale(BuildContext context, PressStates states) {
    if (Motion.reduced(context)) {
      return 1;
    }
    return states.pressed ? 0.95 : (states.active ? 1.07 : 1);
  }
}

/// The status bar of the phone: the time, the camera, signal, wifi and battery.
class _StatusBarPainter extends CustomPainter {
  const _StatusBarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const middle = 27.0;
    final fill = Paint()..color = SiteColors.ink;

    final time = TextPainter(
      text: TextSpan(
        text: '9:41',
        style: CallScreen._words(16, 700, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    time.paint(canvas, Offset(32, middle - time.height / 2));
    time.dispose();

    canvas.drawCircle(Offset(size.width / 2, middle), 9, fill);

    // Signal: four bars, each a little taller.
    for (var i = 0; i < 4; i++) {
      final tall = 4.5 + i * 2.5;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(203 + i * 4.8, middle + 6 - tall, 3.2, tall),
          const Radius.circular(1),
        ),
        fill,
      );
    }

    // Wifi: two arcs over a dot.
    final line = Paint()
      ..color = SiteColors.ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2;
    const foot = Offset(235, middle + 4.6);
    for (final radius in <double>[5.2, 9.4]) {
      canvas.drawArc(
        Rect.fromCircle(center: foot, radius: radius),
        -math.pi * 0.75,
        math.pi * 0.5,
        false,
        line,
      );
    }
    canvas.drawCircle(foot, 1.6, fill);

    // Battery.
    final battery = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(260, middle), width: 20, height: 11),
      const Radius.circular(3.4),
    );
    canvas.drawRRect(battery, line..strokeWidth = 1.4);
    canvas.drawRRect(battery.deflate(2.2), fill);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(271.6, middle - 2, 1.8, 4),
        const Radius.circular(1),
      ),
      fill,
    );
  }

  @override
  bool shouldRepaint(_StatusBarPainter oldDelegate) => false;
}

/// A telephone receiver with two rings beside it. Drawn on a square of 24.
class _RingingPainter extends CustomPainter {
  const _RingingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 24);
    final fill = Paint()..color = color;

    // The receiver is drawn lying down, then turned the way it stands in a hand.
    canvas
      ..save()
      ..translate(10.4, 13.6)
      ..rotate(-math.pi * 0.75);
    final receiver = Path()
      ..moveTo(-10.2, 1.4)
      ..cubicTo(-9.6, -5.4, 9.6, -5.4, 10.2, 1.4)
      ..lineTo(4.6, 1.4)
      ..cubicTo(4.4, -0.6, -4.4, -0.6, -4.6, 1.4)
      ..close();
    canvas.drawPath(receiver, fill);
    for (final side in <double>[-1, 1]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(side * 7.4, 1.9),
            width: 5.6,
            height: 5.4,
          ),
          const Radius.circular(1.7),
        ),
        fill,
      );
    }
    canvas.restore();

    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    for (final radius in <double>[4.2, 8.4]) {
      canvas.drawArc(
        Rect.fromCircle(center: const Offset(13, 11), radius: radius),
        -math.pi / 2,
        math.pi / 2,
        false,
        line,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RingingPainter oldDelegate) => oldDelegate.color != color;
}

/// Four app icons, two by two. Drawn on a square of 24.
class _AppsPainter extends CustomPainter {
  const _AppsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    final fill = Paint()..color = color;
    for (final x in <double>[3.4, 13.2]) {
      for (final y in <double>[3.4, 13.2]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x * u, y * u, 7.4 * u, 7.4 * u),
            Radius.circular(2.2 * u),
          ),
          fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_AppsPainter oldDelegate) => oldDelegate.color != color;
}
