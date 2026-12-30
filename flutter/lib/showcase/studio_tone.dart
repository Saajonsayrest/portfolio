import 'package:flutter/widgets.dart';

/// A demo says this when the ground of its screen turns deep or light. The page lays glass over the
/// lower part of the screen, and the words on the glass have to follow.
class StudioTone extends Notification {
  const StudioTone({required this.deep});

  final bool deep;
}
