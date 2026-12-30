import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/routes.dart';
import '../../content/site.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../motion/moved.dart';
import '../../motion/when_seen.dart';
import '../../widgets/glass.dart';
import '../../widgets/pressable.dart';
import '../../widgets/screen_shot.dart';
import '../../widgets/site_link.dart';
import '../home/call_screen.dart';

/// Rings three times when it comes into the window: it shakes a little, and the sound goes out as
/// waves in the shape of [radius]. Then it is still. It rings again only after it has been away.
class Rings extends StatefulWidget {
  const Rings({required this.radius, required this.child, super.key});

  /// Of the corners of [child].
  final double radius;
  final Widget child;

  @override
  State<Rings> createState() => _RingsState();
}

class _RingsState extends State<Rings>
    with SingleTickerProviderStateMixin, WhenSeen {
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3900),
  );

  @override
  double get seenFrom => 0.72;

  @override
  void onSeen() {
    if (!holdStill(context)) {
      _ring.forward(from: 0);
    }
  }

  @override
  void onGone() => _ring.value = 0;

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _WavesPainter(
      ring: _ring,
      radius: widget.radius,
      color: context.colors.text,
    ),
    child: MatrixTransition(
      animation: _ring,
      onTransform: (at) => Matrix4.rotationZ(_shake(at)),
      child: RepaintBoundary(child: widget.child),
    ),
  );

  static const double _tilt = 1.2 * math.pi / 180;

  /// Fast to and fro in the first half of each of the three rings.
  static double _shake(double at) {
    final one = at * 3 % 1;
    if (at >= 1 || one > 0.5) {
      return 0;
    }
    return _tilt * math.sin(one * math.pi * 16) * math.sin(one * math.pi * 2);
  }
}

class _WavesPainter extends CustomPainter {
  _WavesPainter({required this.ring, required this.radius, required this.color})
    : super(repaint: ring);

  final Animation<double> ring;
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (ring.value <= 0 || ring.value >= 1) {
      return;
    }
    final one = ring.value * 3 % 1;
    final reach = (size.shortestSide * 0.2).clamp(14.0, 34.0);
    for (final late in <double>[0, 0.2]) {
      final gone = (one - late) / 0.8;
      if (gone <= 0 || gone >= 1) {
        continue;
      }
      final far = Curves.easeOutCubic.transform(gone) * reach;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).inflate(far),
          Radius.circular(radius + far),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: 0.5 * (1 - gone)),
      );
    }
  }

  @override
  bool shouldRepaint(_WavesPainter old) =>
      old.ring != ring || old.radius != radius || old.color != color;
}

/// The phone of the first screen once more. Here it rings.
class RingingPhone extends StatelessWidget {
  const RingingPhone({required this.width, super.key});

  final double width;

  static double heightFor(double width) =>
      PhoneBody.heightFor(width, CallScreen.ratio);

  @override
  Widget build(BuildContext context) => Rings(
    radius: width * 0.15,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(width * 0.15),
        boxShadow: Shadows.lifted(context.colors.bg),
      ),
      child: PhoneBody(
        width: width,
        ratio: CallScreen.ratio,
        child: const CallScreen(),
      ),
    ),
  );
}

/// The same call as a phone shows it while it is in use: a card at the top, with who calls and the
/// green button. The whole card opens the form.
///
/// With a pointer only. The button under the title is the same way for the keyboard and for a screen
/// reader.
class CallCard extends StatelessWidget {
  const CallCard({super.key});

  static const double _round = 46;
  static const double _corner = 26;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return ExcludeFocus(
      child: ExcludeSemantics(
        child: Rings(
          radius: _corner,
          child: SiteLink(
            href: contactPath,
            focusRadius: _corner,
            builder: (context, states) => PressMotion(
              states: states,
              child: Glass.still(
                tint: context.colors.bg,
                radius: _corner,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: <Widget>[
                      const _Face(size: _round),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(site.name, maxLines: 1, style: type.button),
                            Text(
                              HomeCopy.callRole,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type.small,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          color: CallScreen.answer,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(
                          dimension: _round,
                          child: Center(
                            child: CustomPaint(
                              size: Size.square(24),
                              painter: ReceiverPainter(Colors.white),
                            ),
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
  }
}

/// His face, cut out of the portrait.
class _Face extends StatelessWidget {
  const _Face({required this.size});

  final double size;

  /// Where the face is in the photo and how much of its width it takes, and the shape of the photo.
  static const Offset _middle = Offset(0.632, 0.614);
  static const double _share = 0.4;
  static const double _ratio = 968 / 1276;

  @override
  Widget build(BuildContext context) {
    final width = size / _share;
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Positioned(
              left: size / 2 - width * _middle.dx,
              top: size / 2 - width / _ratio * _middle.dy,
              width: width,
              child: const Image(
                image: AssetImage(CallScreen.portrait),
                fit: BoxFit.fitWidth,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
