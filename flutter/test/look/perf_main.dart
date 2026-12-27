import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:sajon_portfolio/app.dart';
import 'package:sajon_portfolio/design/licenses.dart';
import 'package:sajon_portfolio/platform/dom.dart';

// The real site with a stopwatch, for measuring in a browser. Never deployed.
//   flutter build web --wasm --release -t test/look/perf_main.dart
// `window.__perf()` gives the build and raster time of every frame since the last call, in
// microseconds. `?sem=0` in the address starts without the accessible page next to the canvas.
void main() {
  installUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  if (Uri.base.queryParameters['sem'] != '0') {
    SemanticsBinding.instance.ensureSemantics();
  }
  registerFontLicences();

  final frames = <List<int>>[];
  SchedulerBinding.instance.addTimingsCallback((timings) {
    for (final t in timings) {
      frames.add(<int>[
        t.buildDuration.inMicroseconds,
        t.rasterDuration.inMicroseconds,
        t.totalSpan.inMicroseconds,
      ]);
    }
  });
  globalContext['__perf'] = (() {
    final text = jsonEncode(frames);
    frames.clear();
    return text.toJS;
  }).toJS;

  runApp(const SiteApp());
}
