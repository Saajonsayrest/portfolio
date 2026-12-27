import 'package:flutter/material.dart';

import '../content/copy.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import 'studio_glyph.dart';

/// How a demo app looks for one brand: its mark, its colours, how round its corners are and how its
/// titles are drawn. The same app takes any of these, which is the white-label work in miniature.
///
/// test/phone_test.dart checks the contrast of every pair of colours.
@immutable
class StudioStyle extends ThemeExtension<StudioStyle> {
  const StudioStyle({
    required this.name,
    required this.mark,
    required this.ground,
    required this.primary,
    required this.text,
    required this.muted,
    required this.bg,
    required this.sun,
    required this.radius,
    required this.weight,
    required this.widest,
    this.night = false,
    this.surface = const Color(0xFFFFFFFF),
    this._accent,
    this._flood,
    this._onSun,
  });

  final String name;

  /// Whether this is the phone in its dark mode, see [at].
  final bool night;

  /// What stands on the icon of the app.
  final GlyphKind mark;

  /// The calm colour of the brand: the sky and the empty parts.
  final Color ground;

  /// The deep colour of the brand: the buttons and the icon. White words on it pass 4.5 to 1.
  final Color primary;
  final Color text;
  final Color muted;

  /// The page of the app, a breath of the brand colour.
  final Color bg;

  /// The warm colour that lifts the pictures.
  final Color sun;

  /// Corner radius of tiles and keys.
  final double radius;

  /// Weight and largest width of the titles, see `displayStyle`.
  final double weight;
  final double widest;

  /// Keys, rows and cards.
  final Color surface;
  static const Color onPrimary = Color(0xFFFFFFFF);

  final Color? _accent;
  final Color? _flood;
  final Color? _onSun;

  /// The brand colour as a line, a sign or a word on [bg] and [surface]. By day it is [primary],
  /// at night it has to be lighter.
  Color get accent => _accent ?? primary;

  /// The brand colour when it fills the whole screen. White words on it pass 4.5 to 1.
  Color get flood => _flood ?? primary;

  /// Signs on [sun].
  Color get onSun => _onSun ?? text;

  /// A quiet fill between [bg] and the brand colour: tracks, empty parts, a disabled button.
  Color get quiet => Color.lerp(bg, ground, night ? 0.6 : 0.42)!;

  /// The thin line of light around tiles at night, where a shadow cannot be seen.
  Border? get edge => night ? Border.all(color: const Color(0x24FFFFFF)) : null;

  /// The same brand by day or with the phone in its dark mode.
  StudioStyle at({required bool night}) =>
      night && !this.night ? _nights[this] ??= _darkened() : this;

  static final Map<StudioStyle, StudioStyle> _nights =
      <StudioStyle, StudioStyle>{};

  StudioStyle _darkened() {
    final brand = HSLColor.fromColor(primary);
    // An app with little colour keeps it that way.
    final share = (brand.saturation / 0.6).clamp(0.0, 1.0).toDouble();
    Color tone(double saturation, double lightness) => HSLColor.fromAHSL(
      1,
      brand.hue,
      saturation * share,
      lightness,
    ).toColor();
    return StudioStyle(
      name: name,
      mark: mark,
      ground: tone(0.4, 0.27),
      primary: primary,
      text: tone(0.35, 0.94),
      muted: tone(0.2, 0.75),
      bg: tone(0.4, 0.085),
      sun: Color.lerp(sun, tone(0.4, 0.3), 0.3)!,
      radius: radius,
      weight: weight,
      widest: widest,
      night: true,
      surface: tone(0.32, 0.155),
      accent: tone(0.72, 0.74),
      flood: tone(0.6, 0.2),
      onSun: text,
    );
  }

  static final StudioStyle orbit = StudioStyle(
    name: PhoneCopy.brandNames[0],
    mark: GlyphKind.orbit,
    ground: const Color(0xFF9BD0F5),
    primary: const Color(0xFF1B66AD),
    text: const Color(0xFF0B2745),
    muted: const Color(0xFF47617C),
    bg: const Color(0xFFF1F8FE),
    sun: const Color(0xFFFFDC8A),
    radius: 24,
    weight: 740,
    widest: 150,
  );
  static final StudioStyle fern = StudioStyle(
    name: PhoneCopy.brandNames[1],
    mark: GlyphKind.fern,
    ground: const Color(0xFFB3DCAE),
    primary: const Color(0xFF2B7348),
    text: const Color(0xFF12331F),
    muted: const Color(0xFF49654F),
    bg: const Color(0xFFF3FAF1),
    sun: const Color(0xFFFFE59A),
    radius: 18,
    weight: 620,
    widest: 96,
  );
  static final StudioStyle ember = StudioStyle(
    name: PhoneCopy.brandNames[2],
    mark: GlyphKind.ember,
    ground: const Color(0xFFFFC3A3),
    primary: const Color(0xFFAF4524),
    text: const Color(0xFF45190C),
    muted: const Color(0xFF7A5143),
    bg: const Color(0xFFFFF6F1),
    sun: const Color(0xFFFFF0B8),
    radius: 14,
    weight: 860,
    widest: 76,
  );
  static final StudioStyle tide = StudioStyle(
    name: PhoneCopy.brandNames[3],
    mark: GlyphKind.tide,
    ground: const Color(0xFF9ADCD3),
    primary: const Color(0xFF0D6E70),
    text: const Color(0xFF07312F),
    muted: const Color(0xFF406561),
    bg: const Color(0xFFEFFAF8),
    sun: const Color(0xFFFFD2B0),
    radius: 30,
    weight: 680,
    widest: 124,
  );

  /// The four demo brands, in the order of `PhoneCopy.brandNames`.
  static final List<StudioStyle> brands = <StudioStyle>[
    orbit,
    fern,
    ember,
    tide,
  ];

  /// The player: evening red, at home on the red ground of We Preach.
  static const StudioStyle dusk = StudioStyle(
    name: StudioCopy.appName,
    mark: GlyphKind.play,
    ground: Color(0xFFFFBDB4),
    primary: Color(0xFFB4273F),
    text: Color(0xFF3F0F19),
    muted: Color(0xFF7A4B52),
    bg: Color(0xFFFFF5F3),
    sun: Color(0xFFFFE2A6),
    radius: 24,
    weight: 740,
    widest: 150,
  );

  /// [tide] before the move to Flutter: the same app with less colour, so the two halves of the
  /// screen can be told apart.
  static final StudioStyle tideBefore = StudioStyle(
    name: tide.name,
    mark: tide.mark,
    ground: _faded(tide.ground),
    primary: _faded(tide.primary),
    text: _faded(tide.text),
    muted: _faded(tide.muted),
    bg: _faded(tide.bg),
    sun: _faded(tide.sun),
    radius: tide.radius,
    weight: tide.weight,
    widest: tide.widest,
  );

  static Color _faded(Color color) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withSaturation(hsl.saturation * 0.16).toColor();
  }

  static StudioStyle of(BuildContext context) =>
      Theme.of(context).extension<StudioStyle>() ?? orbit;

  /// Text that is read, in the site's text face.
  TextStyle font(
    double size, {
    Color? color,
    double weight = 500,
    double height = 1.25,
  }) {
    return TextStyle(
      fontFamily: kTextFamily,
      fontSize: size,
      height: height,
      color: color ?? text,
      fontVariations: <FontVariation>[FontVariation('wght', weight)],
    );
  }

  // A style is taken or left as a whole. Nothing on the site needs one between two brands.

  @override
  StudioStyle copyWith() => this;

  @override
  StudioStyle lerp(ThemeExtension<StudioStyle>? other, double t) =>
      other is StudioStyle && t >= 0.5 ? other : this;
}

/// Gives everything below it one [style], and a focus ring that can be seen on it.
///
/// The theme of a style is made once and kept. So a scene knows nothing of the page around it, and
/// it is not built again while the block behind the phone blends from one colour to the next.
class StudioLook extends StatelessWidget {
  const StudioLook({required this.style, required this.child, super.key});

  final StudioStyle style;
  final Widget child;

  static final Map<StudioStyle, ThemeData> _themes = <StudioStyle, ThemeData>{};

  @override
  Widget build(BuildContext context) => Theme(
    data: _themes[style] ??= ThemeData(
      extensions: <ThemeExtension<dynamic>>[style, SiteColors.on(style.bg)],
    ),
    child: child,
  );
}

/// Gives the controls below it a focus ring that can be seen on [color], and keeps the brand.
class StudioOn extends StatelessWidget {
  const StudioOn({required this.color, required this.child, super.key});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        extensions: <ThemeExtension<dynamic>>[
          StudioStyle.of(context),
          SiteColors.on(color),
        ],
      ),
      child: child,
    );
  }
}
