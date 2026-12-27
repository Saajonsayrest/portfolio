import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'content/site.dart';
import 'design/theme.dart';
import 'design/theme_controller.dart';
import 'design/tokens.dart';
import 'router/router.dart';
import 'showcase/theme_reveal.dart';

/// The whole site. Dark by default, light when the visitor chose it before.
class SiteApp extends StatefulWidget {
  const SiteApp({this.router, this.themeController, super.key});

  /// Tests pass their own router to start on a chosen location.
  final GoRouter? router;
  final ThemeController? themeController;

  @override
  State<SiteApp> createState() => _SiteAppState();
}

class _SiteAppState extends State<SiteApp> {
  late final ThemeController _theme =
      widget.themeController ?? ThemeController();
  late final GoRouter _router = widget.router ?? buildRouter();
  final ThemeData _lightTheme = buildTheme(SiteColors.light);
  final ThemeData _darkTheme = buildTheme(SiteColors.dark);

  @override
  void dispose() {
    if (widget.themeController == null) {
      _theme.dispose();
    }
    if (widget.router == null) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      controller: _theme,
      child: ValueListenableBuilder<bool>(
        valueListenable: _theme,
        builder: (context, light, _) => MaterialApp.router(
          title: site.title,
          debugShowCheckedModeBanner: false,
          routerConfig: _router,
          theme: _lightTheme,
          darkTheme: _darkTheme,
          // The choice is the visitor's own: the operating system setting is not followed.
          themeMode: light ? ThemeMode.light : ThemeMode.dark,
          // The reveal circle shows the new theme at once, so Material must not blend to it.
          themeAnimationDuration: kThemeReveal
              ? Duration.zero
              : kThemeAnimationDuration,
          builder: (context, child) => ThemeReveal(child: child!),
        ),
      ),
    );
  }
}
