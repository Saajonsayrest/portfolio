import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/motion.dart';
import '../../design/project_colour.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../widgets/reveal.dart';
import '../../widgets/screen_shot.dart';
import '../../widgets/site_link.dart';
import '../home/call_screen.dart';
import 'depth.dart';

/// The phone with the call from Sajon, and the real apps he built on whole phones beside it, in one
/// line. The front one is the largest.
///
/// They come out from behind it once when the page opens, follow the mouse by a few pixels, and then rest. A click on
/// an app opens its project. The same links stand on the Work page, so a screen reader and the Tab
/// key do not meet them here.
class PhoneFan extends StatefulWidget {
  const PhoneFan({
    required this.width,
    required this.margin,
    required this.most,
    super.key,
  });

  /// As wide as the block.
  final double width;

  /// The least room at both ends of the line.
  final double margin;

  /// The front phone gets no wider than this.
  final double most;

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
    unawaited(_rise.forward(from: 0));
  }

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width;
    final count = width < 600 ? 2 : 4;
    // The whole line of three or five phones, in widths of the front one, fits into the block.
    final front = math.min(
      widget.most,
      (width - 2 * widget.margin) / (count == 2 ? 2.31 : 3.3),
    );
    final apps = PhoneFan.apps;
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: PhoneBody.heightFor(front, CallScreen.ratio),
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            // The ones at the outside stand at the back.
            for (var i = count - 1; i >= 0; i--)
              _place(
                away: front * (i.isEven ? 1 : -1) * (i < 2 ? 0.755 : 1.185),
                width: front * (i < 2 ? 0.8 : 0.64),
                order: i < 2 ? 1 : 2,
                child: (width) => _AppPhone(app: apps[i], width: width),
              ),
            _place(
              away: 0,
              width: front,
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
    );
  }

  /// A phone on the ground line, [away] from the middle of the block.
  Widget _place({
    required double away,
    required double width,
    required int order,
    required Widget Function(double width) child,
  }) {
    final arrival = CurvedAnimation(
      parent: _rise,
      curve: Interval(0, 0.8 + order * 0.1, curve: Curves.easeOutCubic),
    );
    return Positioned(
      left: widget.width / 2 + away - width / 2,
      bottom: 0,
      child: AnimatedBuilder(
        animation: arrival,
        // Drawn once. The movement only shifts the picture.
        child: DepthLayer(
          reach: const <double>[10, 6, 3][order],
          child: child(width),
        ),
        // They come out from behind the front phone, which stands still.
        builder: (context, child) => Transform.translate(
          offset: Offset(-(1 - arrival.value) * away, 0),
          child: child,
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
