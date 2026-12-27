import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/motion.dart';
import '../../design/project_colour.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../platform/dom.dart';
import '../../widgets/reveal.dart';
import '../../widgets/screen_shot.dart';
import '../../widgets/site_link.dart';
import '../home/call_screen.dart';
import 'depth.dart';

/// The phone with the call from Sajon, and the real apps he built on phones beside it, spread like
/// cards in a hand. The lower edge of the block cuts them.
///
/// They rise once when the page opens, follow the mouse by a few pixels, and then rest. A click on
/// an app opens its project. The same links stand on the Work page, so a screen reader and the Tab
/// key do not meet them here.
class PhoneFan extends StatefulWidget {
  const PhoneFan({required this.size, super.key});

  /// As wide as the block, and the part of the phones that can be seen.
  final Size size;

  /// From the middle to the outside: right, left, right, left.
  static const List<String> _apps = <String>[
    'luminate',
    'classic-tech',
    'wipray',
    'jeewit-bachan',
  ];

  /// The apps in the order they stand beside the call.
  static List<HeroApp> get apps => <HeroApp>[
    for (final slug in _apps) heroApps.firstWhere((app) => app.slug == slug),
  ];

  @override
  State<PhoneFan> createState() => _PhoneFanState();
}

class _PhoneFanState extends State<PhoneFan>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: 1,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    if (Motion.reduced(context) || RevealScope.showAllOf(context)) {
      return;
    }
    _rise.value = 0;
    // The start-up page may still cover the app.
    onceAppShown(() {
      if (mounted) {
        _rise.forward();
      }
    });
  }

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Size(:width, :height) = widget.size;
    // Of the front phone the block shows his face and ends above the two buttons of the call.
    final front = math.min(height / 1.6, width * (width < 600 ? 0.5 : 0.33));
    final count = width < 600 ? 2 : 4;
    final near = math.min(front * 1.0, width * 0.35);
    final far = math.min(front * 1.9, width * 0.45);
    final apps = PhoneFan.apps;
    return ExcludeSemantics(
      child: ClipRect(
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              // The ones at the outside stand at the back.
              for (var i = count - 1; i >= 0; i--)
                _place(
                  middle:
                      width / 2 + (i.isEven ? 1 : -1) * (i < 2 ? near : far),
                  top: height * (i < 2 ? 0.13 : 0.29),
                  width: front * (i < 2 ? 0.9 : 0.8),
                  turn: (i.isEven ? 1 : -1) * (i < 2 ? 0.065 : 0.125),
                  order: i < 2 ? 1 : 2,
                  child: (width) => _AppPhone(app: apps[i], width: width),
                ),
              _place(
                middle: width / 2,
                top: height * 0.02,
                width: front,
                turn: 0,
                order: 0,
                child: (width) => _Lifted(
                  color: SiteColors.popInk,
                  width: width,
                  child: PhoneBody(
                    width: width,
                    ratio: CallScreen.ratio,
                    child: const IgnorePointer(child: CallScreen()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _place({
    required double middle,
    required double top,
    required double width,
    required double turn,
    required int order,
    required Widget Function(double width) child,
  }) {
    final arrival = CurvedAnimation(
      parent: _rise,
      curve: Interval(
        order * 0.14,
        0.72 + order * 0.14,
        curve: Curves.easeOutCubic,
      ),
    );
    return Positioned(
      left: middle - width / 2,
      top: top,
      child: AnimatedBuilder(
        animation: arrival,
        // Drawn once. The movement only shifts the picture.
        child: DepthLayer(
          reach: const <double>[10, 6, 3][order],
          child: child(width),
        ),
        builder: (context, child) => Transform.translate(
          offset: Offset(0, (1 - arrival.value) * widget.size.height),
          child: Transform.rotate(angle: turn * arrival.value, child: child),
        ),
      ),
    );
  }
}

/// A real app on its phone.
class _AppPhone extends StatelessWidget {
  const _AppPhone({required this.app, required this.width});

  final HeroApp app;
  final double width;

  @override
  Widget build(BuildContext context) {
    final project = projectBySlug(app.slug)!;
    final still = Motion.reduced(context);
    return ExcludeFocus(
      child: SiteLink(
        href: project.path,
        minSize: Size.zero,
        builder: (context, states) => AnimatedSlide(
          offset: Offset(0, states.hovered && !still ? -0.025 : 0),
          duration: Motion.base,
          curve: Motion.standard,
          child: _Lifted(
            color: projectGround(project),
            width: width,
            child: PhoneShot(app.screen, width: width, ratio: CallScreen.ratio),
          ),
        ),
      ),
    );
  }
}

/// The soft shadow under a phone, in the colour of its app.
class _Lifted extends StatelessWidget {
  const _Lifted({
    required this.color,
    required this.width,
    required this.child,
  });

  final Color color;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(width * 0.15),
      boxShadow: Shadows.lifted(color),
    ),
    child: child,
  );
}
