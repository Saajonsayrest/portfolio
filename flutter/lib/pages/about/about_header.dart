import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/routes.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../shell/bars.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/buttons.dart';
import '../../widgets/stretch_title.dart';
import 'depth.dart';
import 'phone_fan.dart';

/// The top of About: his name in huge letters, one sentence with two buttons, and under them his
/// own phone with the real apps he built beside it, all of them whole.
class AboutHeader extends StatelessWidget {
  const AboutHeader({super.key});

  static final List<String> _name = AboutCopy.title.split(' ');

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final large = scale > 1.3;
    final flat = layout.isShort;
    final inset = blockInset(layout);
    // The name on two lines, one word on each.
    final narrow = large || layout.width < 600;
    final margin = ((layout.width - layout.contentWidth) / 2 - inset).clamp(
      layout.isCompact ? 12.0 : 24.0,
      96.0,
    );
    final block = layout.width - inset * 2;
    final width = block - margin * 2;
    final full = layout.height - inset * 2;
    final top =
        BarPlaces.of(context).topEdge -
        inset +
        (flat ? 10 : (layout.isCompact ? 14 : 26));
    final size = large
        ? math.min(130.0, width / (4.6 * 0.62 * scale))
        : narrow
        ? width / 4.3
        : math.min(width / 5.2, flat ? 96.0 : math.max(110.0, full * 0.25));
    final inRow = !large && width >= 760;
    final above = size * 0.12 + (layout.isCompact ? 8 : 12);
    return XrayLabel(
      entry: Xray.aboutHeader,
      child: GroundBlock(
        color: context.colors.heroGround,
        child: DepthScene(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(margin, top, margin, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    StretchTitle(
                      lines: narrow ? _name : <String>[_name.join(' ')],
                      size: size,
                      // The dark blue of the Flutter logo by day, white at night.
                      color: Ground.isNight(context)
                          ? context.colors.text
                          : SiteColors.popInk,
                    ),
                    SizedBox(height: above),
                    _Say(inRow: inRow),
                  ],
                ),
              ),
              SizedBox(height: layout.isCompact ? 32 : 48),
              PhoneFan(
                width: block,
                margin: layout.isCompact ? 10 : margin,
                // On a flat window a phone is never higher than the window.
                most: math.min(300, layout.height * 0.4),
              ),
              SizedBox(height: fluid(layout.width, 36, 72)),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------

/// The sentence and the two buttons.
class _Say extends StatelessWidget {
  const _Say({this.inRow = false});

  /// The buttons stand at the end of the line of the sentence.
  final bool inRow;

  static double _between(SiteLayout layout) =>
      layout.isShort ? 14 : (layout.isCompact ? 16 : 26);

  /// The smallest phones. Here the two buttons only fit beside each other when they are small.
  static bool _isTiny(BuildContext context) =>
      _buttonsWidth(context, small: false) > context.layout.contentWidth;

  static TextStyle _style(BuildContext context) {
    final layout = context.layout;
    final size = _isTiny(context)
        ? 17.5
        : layout.isShort
        ? 18.0
        : fluid(layout.width, 20, 28);
    return context.type.lede.copyWith(
      color: context.colors.text,
      fontSize: size,
      height: 1.3,
      fontVariations: const <FontVariation>[FontVariation('wght', 560)],
    );
  }

  /// The two buttons beside each other.
  static double _buttonsWidth(BuildContext context, {required bool small}) {
    var width = small ? 8.0 : 12.0;
    for (final label in <String>[AboutCopy.cta, AboutCopy.cv]) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: context.type.button),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: TextDirection.ltr,
      )..layout();
      width += painter.width + (small ? 40 : 56);
      painter.dispose();
    }
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final tiny = _isTiny(context);
    if (inRow) {
      return Row(
        children: <Widget>[
          Expanded(child: Text(AboutCopy.cover, style: _style(context))),
          const SizedBox(width: 24),
          const PrimaryButton(label: AboutCopy.cta, href: contactPath),
          const SizedBox(width: 12),
          const GhostButton(label: AboutCopy.cv, href: '/cv/'),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        BalancedText(AboutCopy.cover, style: _style(context)),
        SizedBox(height: _between(context.layout)),
        Wrap(
          spacing: tiny ? 8 : 12,
          runSpacing: 12,
          children: <Widget>[
            PrimaryButton(label: AboutCopy.cta, href: contactPath, small: tiny),
            GhostButton(label: AboutCopy.cv, href: '/cv/', small: tiny),
          ],
        ),
      ],
    );
  }
}
