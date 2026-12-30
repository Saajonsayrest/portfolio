import 'package:flutter/foundation.dart';

/// A phone or a tablet.
bool get isTouchPlatform => switch (defaultTargetPlatform) {
  TargetPlatform.android ||
  TargetPlatform.iOS ||
  TargetPlatform.fuchsia => true,
  _ => false,
};

/// Whether the glass is drawn the light way. A browser draws everything that can be seen again on every
/// frame of a scroll, and each soft edge is then worked out anew. A phone has no time for that.
final bool drawsLight = kIsWeb && isTouchPlatform;
