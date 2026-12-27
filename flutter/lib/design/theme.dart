import 'package:flutter/material.dart';

import 'tokens.dart';

/// Material 3 underneath, every colour and shape set by the site's own tokens.
ThemeData buildTheme(SiteColors c) {
  final scheme = ColorScheme(
    brightness: c.brightness,
    primary: c.accent,
    onPrimary: c.onAccent,
    secondary: c.pop,
    onSecondary: c.onPop,
    error: c.danger,
    onError: c.bg,
    surface: c.surface,
    onSurface: c.text,
    surfaceContainerHighest: c.surfaceHigh,
    outline: c.line,
    outlineVariant: c.line,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: c.brightness,
    colorScheme: scheme,
    fontFamily: 'Figtree',
  );

  return base.copyWith(
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.bg,
    dividerColor: c.line,
    // No Material ripples. Hover, focus and press are drawn by the site's own widgets.
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    focusColor: Colors.transparent,
    textTheme: base.textTheme.apply(
      bodyColor: c.text,
      displayColor: c.text,
      fontFamily: 'Figtree',
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.accent,
      selectionColor: c.accent.withValues(alpha: 0.28),
      selectionHandleColor: c.accent,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll<double>(6),
      radius: const Radius.circular(3),
      thumbColor: WidgetStatePropertyAll<Color>(
        c.textFaint.withValues(alpha: 0.45),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: c.surfaceHigh,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.line),
      ),
      textStyle: TextStyle(fontFamily: 'Figtree', fontSize: 13, color: c.text),
    ),
    extensions: <ThemeExtension<dynamic>>[c],
  );
}
