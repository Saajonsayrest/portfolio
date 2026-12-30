import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../design/ground.dart';
import '../design/motion.dart';
import '../design/tokens.dart';

/// A real screenshot in a thin phone body.
///
/// The screen always has the exact shape of the picture, so nothing is cut off or stretched, and
/// there is no drawn camera, because the screenshot already shows the phone's own status bar.
class PhoneShot extends StatelessWidget {
  const PhoneShot(
    this.asset, {
    required this.width,
    required this.ratio,
    super.key,
  });

  final String asset;

  /// Outer width, the body included. Keep it under half the picture's own width, or it looks
  /// soft on a sharp screen.
  final double width;

  /// Width divided by height of the picture.
  final double ratio;

  @override
  Widget build(BuildContext context) =>
      PhoneBody(width: width, ratio: ratio, child: ScreenPicture(asset));
}

/// The thin phone body itself, around any [child] with the shape of a screen.
class PhoneBody extends StatelessWidget {
  const PhoneBody({
    required this.width,
    required this.ratio,
    required this.child,
    super.key,
  });

  /// Outer width.
  final double width;

  /// Width divided by height of the screen.
  final double ratio;
  final Widget child;

  static const double _bezel = 0.032;

  /// Outer height of a body of [width].
  static double heightFor(double width, double ratio) =>
      width * (1 - _bezel * 2) / ratio + width * _bezel * 2;

  @override
  Widget build(BuildContext context) {
    final bezel = width * _bezel;
    final radius = width * 0.15;
    return Container(
      width: width,
      padding: EdgeInsets.all(bezel),
      decoration: BoxDecoration(
        color: SiteColors.ink,
        borderRadius: BorderRadius.circular(radius),
      ),
      // The edge of the metal catches the light, so the phone keeps its shape on a dark ground.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: const Color(0xFFFFFFFF)
              .withValues(alpha: Ground.isNight(context) ? 0.3 : 0.12),
          width: width * 0.006,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - bezel),
        child: AspectRatio(aspectRatio: ratio, child: child),
      ),
    );
  }
}

/// A store poster: a picture that already holds a phone and its own background, so it gets a
/// white edge and no second phone around it. 9 by 16.
class PosterShot extends StatelessWidget {
  const PosterShot(this.asset, {required this.width, super.key});

  final String asset;
  final double width;

  static const double ratio = 9 / 16;

  @override
  Widget build(BuildContext context) {
    // A thin rim of glass and no white mount around the picture (Sajon, 2026-12-30).
    final edge = width * 0.012;
    final radius = width * 0.11;
    return Container(
      width: width,
      padding: EdgeInsets.all(edge),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - edge),
        child: AspectRatio(aspectRatio: ratio, child: ScreenPicture(asset)),
      ),
    );
  }
}

/// A screenshot without a phone around it. It fills the box it gets.
///
/// Until the picture has arrived the screen is dark, like a phone that is waking up, and then it
/// lights up. A picture that is already there is shown at once.
class ScreenPicture extends StatelessWidget {
  const ScreenPicture(this.asset, {super.key});

  final String asset;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0D1B2A),
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        filterQuality: ui.FilterQuality.medium,
        excludeFromSemantics: true,
        gaplessPlayback: true,
        frameBuilder: (context, child, frame, atOnce) => atOnce
            ? child
            : AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: Motion.base,
                curve: Curves.easeOut,
                child: child,
              ),
      ),
    );
  }
}
