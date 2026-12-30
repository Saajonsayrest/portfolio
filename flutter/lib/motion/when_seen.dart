import 'package:flutter/widgets.dart';

/// Tells a widget when it has come into the window, and when it has left it.
mixin WhenSeen<T extends StatefulWidget> on State<T> {
  ScrollPosition? _page;
  bool _waiting = false;
  bool _seen = false;

  /// How far up in the window the top edge has to be, as a share of its height.
  double get seenFrom;

  void onSeen();

  void onGone() {}

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (next != _page) {
      _page?.removeListener(_look);
      _page = next;
      _page?.addListener(_look);
    }
    _look();
  }

  /// Looks after the frame, when the page stands at its new place.
  void _look() {
    if (_waiting) {
      return;
    }
    _waiting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _waiting = false;
      final box = mounted ? context.findRenderObject() : null;
      if (box is! RenderBox || !box.attached || !box.hasSize) {
        return;
      }
      final window = MediaQuery.sizeOf(context).height;
      final top = box.localToGlobal(Offset.zero).dy;
      if (top >= window || top + box.size.height <= 0) {
        if (_seen) {
          _seen = false;
          onGone();
        }
      } else if (!_seen && top < window * seenFrom) {
        _seen = true;
        onSeen();
      }
    });
  }

  @override
  void dispose() {
    _page?.removeListener(_look);
    super.dispose();
  }
}
