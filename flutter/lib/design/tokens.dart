import 'package:flutter/material.dart';

/// Every colour of the site, light and dark. The reasons are in plan/10-every-app-its-colour.md.
///
/// The blues are the three blues of the Flutter logo, the same values as in Flutter's own
/// flutter_logo.dart: [popFill] is the light one, [popDeep] the middle one and [popInk] the dark one.
///
/// The light blue is a fill, never text on the light page (it fails WCAG AA there). Text links,
/// labels and the focus ring use [accent], the dark blue in light and the light blue in dark.
/// test/tokens_test.dart checks every pair.
@immutable
class SiteColors extends ThemeExtension<SiteColors> {
  const SiteColors({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.surfaceHigh,
    required this.line,
    required this.text,
    required this.textMuted,
    required this.textFaint,
    required this.accent,
    required this.onAccent,
    required this.button,
    required this.onButton,
    required this.pop,
    required this.onPop,
    required this.band,
    required this.onBand,
    required this.love,
    required this.danger,
    required this.success,
  });

  /// Text, buttons and phone bodies: a navy so dark it reads as black beside the Flutter blues.
  static const Color ink = Color(0xFF06182A);

  /// The page between the coloured grounds: white with a breath of the same blue.
  static const Color paper = Color(0xFFF3F8FC);

  /// The light blue of the Flutter logo: the loud colour of the site.
  static const Color popFill = Color(0xFF54C5F8);

  /// The middle blue of the logo: the shade in the circle behind the phone and in the last band.
  static const Color popDeep = Color(0xFF29B6F6);

  /// The dark blue of the logo: links and labels on the light page.
  static const Color popInk = Color(0xFF01579B);

  final Brightness brightness;
  final Color bg;
  final Color surface;
  final Color surfaceHigh;

  /// Hairlines, 1px.
  final Color line;
  final Color text;
  final Color textMuted;

  /// Meta only, never body copy.
  final Color textFaint;

  /// Links, labels, the focus ring and selected states.
  final Color accent;
  final Color onAccent;

  /// The main button.
  final Color button;
  final Color onButton;

  /// The loud fill: the marker stroke, the circles, the last band.
  final Color pop;
  final Color onPop;

  /// The strip of installs under the hero, and an open service row.
  final Color band;
  final Color onBand;

  /// The footer heart only.
  final Color love;

  /// Form errors.
  final Color danger;

  /// Success text.
  final Color success;

  bool get isDark => brightness == Brightness.dark;

  static const SiteColors light = SiteColors(
    brightness: Brightness.light,
    bg: paper,
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFDFECF6),
    line: Color(0x2606182A),
    text: ink,
    textMuted: Color(0xFF3E5367),
    textFaint: Color(0xFF4E6275),
    accent: popInk,
    onAccent: Color(0xFFFFFFFF),
    button: ink,
    onButton: Color(0xFFFFFFFF),
    pop: popFill,
    onPop: ink,
    band: ink,
    onBand: Color(0xFFFFFFFF),
    love: Color(0xFFE5485F),
    danger: Color(0xFFB3261E),
    success: Color(0xFF1B6B45),
  );

  static const SiteColors dark = SiteColors(
    brightness: Brightness.dark,
    // Nearly black with a breath of blue. The colour of the dark theme comes from the light behind
    // the phones (see `nightOf` in ground.dart), and light only glows in a dark room.
    bg: Color(0xFF070B13),
    surface: Color(0xFF111827),
    surfaceHigh: Color(0xFF1C2739),
    line: Color(0x24DCEFFF),
    text: Color(0xFFF1F6FB),
    textMuted: Color(0xFFB6C4D3),
    textFaint: Color(0xFF94A6B8),
    accent: popFill,
    onAccent: ink,
    button: popFill,
    onButton: ink,
    pop: popFill,
    onPop: ink,
    band: Color(0xFF1C2739),
    onBand: Color(0xFFF1F6FB),
    love: Color(0xFFFF6B81),
    danger: Color(0xFFFF8A7A),
    success: Color(0xFF8FD6A3),
  );

  /// The colours for everything that stands on a full [ground] of colour: white words on a deep
  /// ground, ink words on a bright one. Use it through `Ground`, never by hand.
  factory SiteColors.on(Color ground) {
    final deep = ground.computeLuminance() < 0.24;
    final words = deep ? const Color(0xFFFFFFFF) : ink;
    Color mix(double share) =>
        Color.alphaBlend(words.withValues(alpha: share), ground);
    // Lighter than a deep ground, whiter than a bright one, so a surface always lifts off it.
    Color lift(double share) => Color.alphaBlend(
      const Color(0xFFFFFFFF).withValues(alpha: deep ? share * 0.4 : share),
      ground,
    );
    return SiteColors(
      brightness: deep ? Brightness.dark : Brightness.light,
      bg: ground,
      surface: lift(0.22),
      surfaceHigh: lift(0.36),
      line: words.withValues(alpha: deep ? 0.28 : 0.22),
      text: words,
      textMuted: mix(0.92),
      textFaint: mix(0.88),
      accent: words,
      onAccent: deep ? ink : const Color(0xFFFFFFFF),
      button: words,
      onButton: deep ? ink : const Color(0xFFFFFFFF),
      pop: words,
      onPop: deep ? ink : const Color(0xFFFFFFFF),
      band: deep ? const Color(0xFFFFFFFF) : ink,
      onBand: deep ? ink : const Color(0xFFFFFFFF),
      love: words,
      danger: words,
      success: words,
    );
  }

  /// The ground of the hero, the loudest place on the site: the light Flutter blue, or the dark
  /// one in the dark theme.
  Color get heroGround => isDark ? popInk : popFill;

  /// For everything that stands on the loud band, in both themes. Wrap the band in [OnPop].
  static const SiteColors popBand = SiteColors(
    brightness: Brightness.light,
    bg: popFill,
    surface: popDeep,
    surfaceHigh: popDeep,
    line: Color(0x4006182A),
    text: ink,
    textMuted: Color(0xFF21394F),
    textFaint: Color(0xFF263F57),
    accent: ink,
    onAccent: popFill,
    button: ink,
    onButton: Color(0xFFFFFFFF),
    pop: popDeep,
    onPop: ink,
    band: ink,
    onBand: Color(0xFFFFFFFF),
    love: ink,
    danger: ink,
    success: ink,
  );

  @override
  SiteColors copyWith({
    Brightness? brightness,
    Color? bg,
    Color? surface,
    Color? surfaceHigh,
    Color? line,
    Color? text,
    Color? textMuted,
    Color? textFaint,
    Color? accent,
    Color? onAccent,
    Color? button,
    Color? onButton,
    Color? pop,
    Color? onPop,
    Color? band,
    Color? onBand,
    Color? love,
    Color? danger,
    Color? success,
  }) {
    return SiteColors(
      brightness: brightness ?? this.brightness,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      line: line ?? this.line,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      textFaint: textFaint ?? this.textFaint,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      button: button ?? this.button,
      onButton: onButton ?? this.onButton,
      pop: pop ?? this.pop,
      onPop: onPop ?? this.onPop,
      band: band ?? this.band,
      onBand: onBand ?? this.onBand,
      love: love ?? this.love,
      danger: danger ?? this.danger,
      success: success ?? this.success,
    );
  }

  @override
  SiteColors lerp(ThemeExtension<SiteColors>? other, double t) {
    if (other is! SiteColors) {
      return this;
    }
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return SiteColors(
      brightness: t < 0.5 ? brightness : other.brightness,
      bg: mix(bg, other.bg),
      surface: mix(surface, other.surface),
      surfaceHigh: mix(surfaceHigh, other.surfaceHigh),
      line: mix(line, other.line),
      text: mix(text, other.text),
      textMuted: mix(textMuted, other.textMuted),
      textFaint: mix(textFaint, other.textFaint),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      button: mix(button, other.button),
      onButton: mix(onButton, other.onButton),
      pop: mix(pop, other.pop),
      onPop: mix(onPop, other.onPop),
      band: mix(band, other.band),
      onBand: mix(onBand, other.onBand),
      love: mix(love, other.love),
      danger: mix(danger, other.danger),
      success: mix(success, other.success),
    );
  }
}

/// Gives the widgets below it the colours that can be read on the loud band. `context.colors`
/// and `context.type` follow, so buttons and links need no special case.
class OnPop extends StatelessWidget {
  const OnPop({required this.builder, super.key});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        extensions: const <ThemeExtension<dynamic>>[SiteColors.popBand],
      ),
      child: Builder(builder: builder),
    );
  }
}

extension SiteColorsContext on BuildContext {
  /// The site's colours for the current theme.
  SiteColors get colors =>
      Theme.of(this).extension<SiteColors>() ?? SiteColors.light;
}
