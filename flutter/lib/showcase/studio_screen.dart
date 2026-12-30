import 'package:flutter/material.dart';

import '../design/motion.dart';
import 'studio_clock.dart';
import 'studio_phone.dart';
import 'studio_remote.dart';

/// The screen of the live phone on /services/, without its body: the page draws the phone, and this
/// is what runs in it (lib/main_demo.dart). The pictures of the six demos on the page are taken of
/// the same widget, so the live one comes up over its own picture.
///
/// It always has the same size inside and is scaled to the phone of the page, so a demo looks the
/// same on every one.
class StudioScreen extends StatefulWidget {
  const StudioScreen({
    required this.scene,
    this.night = false,
    this.covered = 0,
    super.key,
  });

  /// As high for its width as the screens on the site (`.sh-screen` in web/index.html).
  static const Size size = Size(318, 318 * 2346 / 1080);

  /// What the tray covers of it on a phone. The pictures for a small window are taken with this much.
  static const double usuallyCovered = 210;

  /// The scenes need this much, so a tray never takes more than the rest.
  static const double _least = 404;

  final DemoScene scene;
  final bool night;

  /// How much of the lower part the tray of the page lies over, of [size].
  final double covered;

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen>
    with TickerProviderStateMixin {
  late final StudioClock _clock = StudioClock(this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _clock.update(reducedMotion: Motion.reduced(context));
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final covered = widget.covered
        .clamp(0.0, StudioScreen.size.height - StudioScreen._least)
        .toDouble();
    final free = EdgeInsets.fromLTRB(0, 44, 0, covered > 0 ? covered : 22);
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.fromSize(
        size: StudioScreen.size,
        child: StudioClockScope(
          clock: _clock,
          child: StudioRemoteScope(
            remote: null,
            // There is no page of the app under it, so it brings the ground of the text itself.
            child: Material(
              type: MaterialType.transparency,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  // Every demo starts fresh.
                  KeyedSubtree(
                    key: ValueKey<DemoScene>(widget.scene),
                    child: StudioSceneView(
                      widget.scene,
                      night: widget.night,
                      active: true,
                      free: free,
                      barFree: covered > 0
                          ? free + const EdgeInsets.only(bottom: 8)
                          : free,
                    ),
                  ),
                  const StudioCamera(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
