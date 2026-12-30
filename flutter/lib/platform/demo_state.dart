import 'package:flutter/foundation.dart';

/// What the page says to the live phone.
@immutable
class DemoState {
  const DemoState({
    this.scene = 0,
    this.night = false,
    this.covered = 0,
    this.runs = false,
  });

  /// The number of the demo, in the order of `DemoScene`.
  final int scene;
  final bool night;

  /// How much of the screen the tray of the page lies over, in the units of `StudioScreen.size`.
  final double covered;

  /// Whether the live screen is seen. If not, nothing in it moves.
  final bool runs;

  DemoState resting() =>
      DemoState(scene: scene, night: night, covered: covered);
}
