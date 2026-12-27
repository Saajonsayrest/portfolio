import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The Flutter binding of the site. It keeps the page for screen readers next to the canvas, and
/// leaves that page alone while the visitor scrolls.
///
/// Flutter web writes the place of every word and button to that page again on each frame that
/// moves something. On a phone this cost more than half of the time a frame has, and nobody can use
/// it while everything is on its way. So it waits, and is brought up to date in one go as soon as
/// the page stands still.
class SiteBinding extends WidgetsFlutterBinding {
  static SiteBinding? _instance;

  static SiteBinding ensureInitialized() => _instance ??= SiteBinding();

  final _QuietOwner _owner = _QuietOwner();

  @override
  PipelineOwner createRootPipelineOwner() => _owner;
}

/// How long the page has to stand still. Shorter than it takes to reach for the next thing, longer
/// than the gaps between two turns of a mouse wheel.
const Duration kSemanticsRest = Duration(milliseconds: 200);

Timer? _rest;

/// Something large moves on this frame. Call it on every frame that does.
void holdSemantics() {
  final owner = SiteBinding._instance?._owner;
  if (owner == null) {
    // A widget test has a binding of its own, and there every frame is checked.
    return;
  }
  owner.held = true;
  _rest?.cancel();
  _rest = Timer(kSemanticsRest, () {
    owner.held = false;
    WidgetsBinding.instance.scheduleFrame();
  });
}

/// Whether the page for screen readers may still show the places from before the movement.
bool get semanticsHeld => SiteBinding._instance?._owner.held ?? false;

/// The root of all render trees. Flutter asks it for the semantics at the end of every frame, and
/// what is not taken then stays noted for the next time.
base class _QuietOwner extends PipelineOwner {
  // Without a callback it would not take part in the semantics at all, and neither would the owners
  // below it. It has nothing of its own to report.
  _QuietOwner() : super(onSemanticsUpdate: (_) {});

  bool held = false;

  @override
  void flushSemantics() {
    if (!held) {
      super.flushSemantics();
    }
  }
}
