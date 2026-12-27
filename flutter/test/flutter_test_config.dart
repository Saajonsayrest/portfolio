import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/showcase/studio_clock.dart';

/// Runs before every test file. Loads the site's real fonts, so golden images show them
/// instead of the blocky test font, and text widths match the browser.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The live phone holds still, so the golden images are always the same. Nothing in it ticks
  // unless a test asks for it.
  studioHoldStill = true;

  await _load('Anybody', <String>['assets/fonts/Anybody-Variable.ttf']);
  await _load('Figtree', <String>['assets/fonts/Figtree-Variable.ttf']);

  await testMain();
}

Future<void> _load(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(
      Future<ByteData>.value(ByteData.sublistView(Uint8List.fromList(bytes))),
    );
  }
  await loader.load();
}
