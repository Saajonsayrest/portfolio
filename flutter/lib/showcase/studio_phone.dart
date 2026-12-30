import 'dart:async';

import 'package:flutter/material.dart';

import '../content/copy.dart';
import '../design/ground.dart';
import '../design/motion.dart';
import '../design/shape.dart';
import '../design/tokens.dart';
import 'brand_tab.dart';
import 'build_tab.dart';
import 'move_tab.dart';
import 'pay_tab.dart';
import 'release_tab.dart';
import 'studio_clock.dart';
import 'studio_remote.dart';
import 'studio_style.dart';
import 'watch_tab.dart';

/// The six demo apps, in the order of the services in profile.dart.
enum DemoScene {
  build,
  move,
  player,
  pay,
  release,
  brands;

  StudioStyle get style => switch (this) {
    DemoScene.build || DemoScene.pay => StudioStyle.orbit,
    DemoScene.move => StudioStyle.tide,
    DemoScene.player => StudioStyle.dusk,
    DemoScene.release => StudioStyle.fern,
    DemoScene.brands => StudioStyle.brands.first,
  };
}

/// One demo app in its own colours.
class StudioSceneView extends StatelessWidget {
  const StudioSceneView(
    this.scene, {
    required this.night,
    required this.active,
    required this.free,
    required this.barFree,
    super.key,
  });

  final DemoScene scene;
  final bool night;

  /// Whether it is the one that is seen and used.
  final bool active;

  /// The space that the camera, the edge and a sheet over the phone take.
  final EdgeInsets free;

  /// The same for an app with a bar at its lower edge, which keeps a little space to the sheet.
  final EdgeInsets barFree;

  @override
  Widget build(BuildContext context) => StudioLook(
    style: scene.style.at(night: night),
    child: switch (scene) {
      DemoScene.build => BuildTab(active: active, free: barFree),
      DemoScene.move => MoveTab(active: active, free: free),
      DemoScene.player => WatchTab(active: active, free: free),
      DemoScene.pay => PayTab(active: active, free: free),
      DemoScene.release => ReleaseTab(active: active, free: free),
      DemoScene.brands => BrandTab(active: active, free: barFree),
    },
  );
}

/// The live phone on the Services page. It runs one [scene], and a new one comes up softly over the
/// old one. It can stand upright or lie on its side.
///
/// Every scene is a small demo built for this site, and the words around the phone say so. A scene
/// starts fresh each time it opens. Only the open one is mounted, and the one before it until it is
/// covered.
class StudioPhone extends StatefulWidget {
  const StudioPhone({
    required this.scene,
    required this.size,
    this.ground = SiteColors.ink,
    this.covered = 0,
    this.night = false,
    this.remote,
    super.key,
  });

  final DemoScene scene;

  /// Whether the phone is in its dark mode.
  final bool night;

  /// The whole phone with its body.
  final Size size;

  /// What the phone stands on, for the tint of its shadow.
  final Color ground;

  /// How much of the lower part something lies over. The scenes keep clear of it.
  final double covered;

  /// Ties the open scene to its pieces outside the phone.
  final StudioRemote? remote;

  @override
  State<StudioPhone> createState() => _StudioPhoneState();
}

class _StudioPhoneState extends State<StudioPhone>
    with TickerProviderStateMixin {
  late final StudioClock _clock = StudioClock(this);

  /// From the old scene (0) to the new one (1).
  late final AnimationController _turn =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 520),
        value: 1,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _leaving != null) {
          setState(() => _leaving = null);
        }
      });
  DemoScene? _leaving;

  /// 1 when the new scene comes from the right, -1 from the left.
  int _way = 1;

  /// How far the new scene comes from the side.
  static const double _slide = 26;

  double get _t => Motion.standard.transform(_turn.value);

  /// The new scene covers the old one in the first half of its way, so two screens are never seen
  /// through each other for long.
  static const Curve _cover = Interval(0, 0.5, curve: Curves.easeOut);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _clock.update(reducedMotion: Motion.reduced(context));
  }

  @override
  void didUpdateWidget(StudioPhone oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene == widget.scene) {
      return;
    }
    if (Motion.reduced(context)) {
      _leaving = null;
      _turn.value = 1;
      return;
    }
    // When a third scene is picked before the second one can be seen, the first one stays under it.
    final under = _leaving;
    if (under == null || under == widget.scene || _t >= 0.5) {
      _leaving = oldWidget.scene;
    }
    _way = widget.scene.index > oldWidget.scene.index ? 1 : -1;
    _turn.value = 0;
    // The new scene is built and painted in this frame. It starts to move in the next one, so the
    // movement never begins with a long frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_turn.forward());
      }
    });
  }

  @override
  void dispose() {
    _turn.dispose();
    _clock.dispose();
    super.dispose();
  }

  Widget _layer(DemoScene scene, double radius, EdgeInsets free) {
    final open = scene == widget.scene;
    // A bar at the lower edge keeps a little space to the sheet that lies over the phone.
    final barFree = widget.covered > 0
        ? free + const EdgeInsets.only(bottom: 8)
        : free;
    return AnimatedBuilder(
      key: ValueKey<DemoScene>(scene),
      animation: _turn,
      // Painted once and then only moved.
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: TickerMode(
            enabled: open,
            child: IgnorePointer(
              ignoring: !open,
              child: ExcludeFocus(
                excluding: !open,
                child: StudioSceneView(
                  scene,
                  night: widget.night,
                  active: open,
                  free: free,
                  barFree: barFree,
                ),
              ),
            ),
          ),
        ),
      ),
      builder: (context, child) => Opacity(
        opacity: open ? _cover.transform(_turn.value) : 1,
        child: Transform.translate(
          offset: Offset(open ? _way * _slide * (1 - _t) : 0, 0),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final short = size.shortestSide;
    final lies = size.width > size.height;
    // The same thin body as the other phones on the site, see PhoneBody.
    final bezel = short * 0.032;
    final radius = short * 0.15;
    final covered = widget.covered > 0 ? widget.covered - bezel : 0.0;
    final free = lies
        ? const EdgeInsets.fromLTRB(42, 14, 12, 14)
        : EdgeInsets.fromLTRB(0, 44, 0, covered > 0 ? covered : 22);
    final leaving = _leaving;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: PhoneCopy.demoLabel,
      // An app is not a text to select, and a mouse has to drag inside it.
      child: SelectionContainer.disabled(
        child: SizedBox.fromSize(
          size: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: Shadows.lifted(widget.ground),
            ),
            child: _Body(
              bezel: bezel,
              radius: radius,
              child: StudioClockScope(
                clock: _clock,
                child: StudioRemoteScope(
                  remote: widget.remote,
                  child: RepaintBoundary(
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        if (leaving != null)
                          _layer(leaving, radius - bezel, free),
                        _layer(widget.scene, radius - bezel, free),
                        StudioCamera(lies: lies),
                      ],
                    ),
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

/// The dark body with an edge that catches the light, like PhoneBody. It takes the size it gets,
/// because this phone can also lie on its side.
class _Body extends StatelessWidget {
  const _Body({required this.bezel, required this.radius, required this.child});

  final double bezel;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(bezel),
    decoration: BoxDecoration(
      color: SiteColors.ink,
      borderRadius: BorderRadius.circular(radius),
    ),
    foregroundDecoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: const Color(0xFFFFFFFF)
            .withValues(alpha: Ground.isNight(context) ? 0.3 : 0.12),
        width: bezel * 0.19,
      ),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius - bezel),
      child: child,
    ),
  );
}

/// The camera of the phone, at the top or at the left on a phone on its side.
class StudioCamera extends StatelessWidget {
  const StudioCamera({this.lies = false, super.key});

  final bool lies;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Align(
      alignment: lies ? Alignment.centerLeft : Alignment.topCenter,
      child: Container(
        margin: EdgeInsets.fromLTRB(lies ? 11 : 0, lies ? 0 : 11, 0, 0),
        width: lies ? 21 : 68,
        height: lies ? 68 : 21,
        decoration: const BoxDecoration(
          color: SiteColors.ink,
          borderRadius: BorderRadius.all(Radius.circular(11)),
        ),
      ),
    ),
  );
}
