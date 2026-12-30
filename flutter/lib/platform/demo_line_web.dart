// The browser side of lib/platform/demo_line.dart.
import 'dart:async';
import 'dart:js_interop';
import 'dart:ui' show FramePhase, TimingsCallback;
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'demo_state.dart';

@JS('siteDemo')
external set _siteDemo(_Line line);

/// `window.siteDemo` in web/demo.js.
extension type _Line._(JSObject _) implements JSObject {
  external factory _Line({JSFunction show, JSFunction rest});
}

/// The page owns the address. Without this the engine writes its own into it.
void leaveAddressAlone() => ui_web.urlStrategy = null;

/// Hands the page two functions. `show(scene, night, covered)` opens a demo and lets it run, and the
/// page hears `demo-drawn` when its picture is there. `rest()` holds everything still.
///
/// The page hears `demo-started` when the very first picture is there.
void connectDemo(ValueNotifier<DemoState> state) {
  void Function()? stopWaiting;
  _onceOnCanvas(() => web.window.dispatchEvent(web.Event('demo-started')));

  void show(int scene, bool night, double covered) {
    stopWaiting?.call();
    state.value = DemoState(
      scene: scene,
      night: night,
      covered: covered,
      runs: true,
    );
    stopWaiting = _onceOnCanvas(
      () => web.window.dispatchEvent(web.Event('demo-drawn')),
    );
  }

  void rest() {
    stopWaiting?.call();
    stopWaiting = null;
    state.value = state.value.resting();
  }

  _siteDemo = _Line(show: show.toJS, rest: rest.toJS);
}

/// Tells the page that the ground of the open demo has turned deep or light.
void tellTone({required bool deep}) => web.window.dispatchEvent(
  web.CustomEvent(
    'demo-tone',
    web.CustomEventInit(detail: (deep ? 'deep' : 'light').toJS),
  ),
);

/// Calls [then] when a frame that begins after this moment is on the canvas. Returns a function that
/// stops the waiting.
///
/// The end of a frame in Dart is too early. The picture is painted after it, on some phones a good
/// while after it, and until then the canvas still shows the demo before. The engine tells when a
/// picture was really painted, but only with a later frame, so this asks for frames until it does.
void Function() _onceOnCanvas(void Function() then) {
  final binding = WidgetsBinding.instance;
  final from = (web.window.performance.now() * 1000).floor();
  late final TimingsCallback onTimings;
  late final Timer frames;
  var waits = true;

  void stop() {
    if (waits) {
      waits = false;
      frames.cancel();
      binding.removeTimingsCallback(onTimings);
    }
  }

  onTimings = (timings) {
    final painted = timings.any(
      (each) => each.timestampInMicroseconds(FramePhase.buildStart) >= from,
    );
    if (waits && painted) {
      stop();
      then();
    }
  };
  binding
    ..addTimingsCallback(onTimings)
    ..scheduleFrame();
  frames = Timer.periodic(const Duration(milliseconds: 40), (timer) {
    // After ten seconds the graphics have stopped. The picture of the page stays.
    timer.tick < 250 ? binding.scheduleFrame() : stop();
  });
  return stop;
}
