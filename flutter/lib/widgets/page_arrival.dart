import 'package:flutter/widgets.dart';

/// Tells the widgets of a page whether the page is still arriving, behind the colour it comes out
/// of (see `PageTurn`). What is in view then is shown at once, because the page itself is the
/// entrance.
class PageArrival extends InheritedWidget {
  const PageArrival({required this.arriving, required super.child, super.key});

  final bool arriving;

  /// Reads it once, without listening. False outside a page of the router.
  static bool of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PageArrival>()?.arriving ?? false;

  @override
  bool updateShouldNotify(PageArrival oldWidget) =>
      oldWidget.arriving != arriving;
}
