import 'package:flutter/widgets.dart';

import '../platform/dom.dart';

/// Holds the theme choice. `value` is true for light.
///
/// Light is the default on a first visit. Choosing dark stores `theme=dark` in localStorage,
/// choosing light removes the key. The stored value is read synchronously at start, so the very
/// first Flutter frame already has the right theme.
class ThemeController extends ValueNotifier<bool> {
  ThemeController({bool? initialLight})
    : super(initialLight ?? !readStoredDarkTheme());

  bool get isLight => value;

  void setLight(bool light) {
    if (light == value) {
      return;
    }
    value = light;
    writeStoredDarkTheme(dark: !light);
  }

  void toggle() => setLight(!value);
}

/// Makes the controller reachable from any widget with `ThemeScope.of(context)`.
class ThemeScope extends InheritedNotifier<ThemeController> {
  const ThemeScope({
    required ThemeController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemeScope>();
    assert(scope != null, 'ThemeScope is missing above this widget');
    return scope!.notifier!;
  }
}
