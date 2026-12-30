import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'content/copy.dart';
import 'pages/home/call_screen.dart';
import 'platform/quiet_semantics.dart';

/// The longest the first frame waits for its pictures. On a slow line the site opens without them, and
/// each one lights up when it comes.
const Duration _patience = Duration(seconds: 4);

/// Keeps the loading screen of the page until the pictures of the first screen are there, so nothing
/// on it arrives late. The pictures of the other pages come after that, one by one, while the visitor
/// reads.
///
/// Call it before `runApp`.
void startWithPictures() {
  final binding = WidgetsBinding.instance..deferFirstFrame();
  final first = <String>{
    CallScreen.portrait,
    for (final app in heroApps) ...<String>[app.screen, app.icon],
  };
  unawaited(
    Future.wait(first.map(_decode))
        .timeout(_patience, onTimeout: () => const <void>[])
        .whenComplete(() {
          binding.allowFirstFrame();
          unawaited(_fetchTheRest(first));
        }),
  );
}

/// Puts a picture into the image cache, where the page finds it.
Future<void> _decode(String asset) {
  final done = Completer<void>();
  final stream = AssetImage(asset).resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  void end() {
    stream.removeListener(listener);
    if (!done.isCompleted) {
      done.complete();
    }
  }

  listener = ImageStreamListener(
    (image, _) {
      image.dispose();
      end();
    },
    // The page shows its own ground where a picture is missing.
    onError: (_, _) => end(),
  );
  stream.addListener(listener);
  return done.future;
}

/// Brings the other pictures into the cache of the browser. They are not decoded, so they take no
/// memory until a page shows them.
Future<void> _fetchTheRest(Set<String> known) async {
  await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
  await Future<void>.delayed(const Duration(seconds: 2));
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  for (final asset in manifest.listAssets()) {
    final isPicture = asset.endsWith('.webp') || asset.endsWith('.png');
    if (!isPicture || known.contains(asset)) {
      continue;
    }
    // Never while the page moves, or the scroll stutters.
    while (semanticsHeld) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    try {
      await rootBundle.load(asset);
    } on Object {
      // The line is gone. The page asks for the picture again when it needs it.
      return;
    }
  }
}
