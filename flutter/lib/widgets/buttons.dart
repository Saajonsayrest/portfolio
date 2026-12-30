import 'package:flutter/material.dart';

import '../design/shape.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import 'glass_drop.dart';
import 'pressable.dart';
import 'site_link.dart';

/// The main action: a solid shape with round ends and a soft shadow. It rises a little under the
/// pointer and sinks a little under a press. Its colours come from the ground it stands on.
/// Give it an [href] (a real link) or an [onPressed], never both.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    this.href,
    this.onPressed,
    this.small = false,
    this.expand = false,
    this.semanticLabel,
    this.onFollow,
    this.rises = true,
    super.key,
  });

  final String label;
  final String? href;
  final VoidCallback? onPressed;

  /// False inside a bar, which the button must not grow out of. It still lights up.
  final bool rises;

  /// 44px tall instead of 56px. The hit area is never under 48px.
  final bool small;

  /// Fill the width the parent gives.
  final bool expand;
  final String? semanticLabel;

  /// For an [href]: called each time the link is followed. See `SiteLink.onFollow`.
  final VoidCallback? onFollow;

  /// Under the pointer the button takes a little of the ground behind it, so the change can be seen
  /// on every colour.
  static Color fill(SiteColors c, {bool active = false}) =>
      active ? Color.lerp(c.button, c.bg, 0.16)! : c.button;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Button(
      label: label,
      href: href,
      onPressed: onPressed,
      onFollow: onFollow,
      small: small,
      expand: expand,
      semanticLabel: semanticLabel,
      words: c.onButton,
      rises: rises,
      glass: GlassDrop.bead(c.button),
    );
  }
}

/// The quiet action beside a primary one: the same shape in a soft fill, flat on its ground.
class GhostButton extends StatelessWidget {
  const GhostButton({
    required this.label,
    this.href,
    this.onPressed,
    this.small = false,
    this.expand = false,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final String? href;
  final VoidCallback? onPressed;
  final bool small;
  final bool expand;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Button(
      label: label,
      href: href,
      onPressed: onPressed,
      small: small,
      expand: expand,
      semanticLabel: semanticLabel,
      words: c.text,
      glass: GlassDrop(
        night: c.isDark,
        body: Colors.white.withValues(alpha: c.isDark ? 0.14 : 0.5),
      ),
    );
  }
}

/// The shape both buttons share.
class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.words,
    required this.glass,
    required this.small,
    required this.expand,
    this.href,
    this.onPressed,
    this.onFollow,
    this.semanticLabel,
    this.rises = true,
  });

  final bool rises;

  final String label;
  final Color words;
  final bool small;
  final bool expand;
  final String? href;
  final VoidCallback? onPressed;
  final VoidCallback? onFollow;
  final String? semanticLabel;

  /// Every button is a drop or a bead of glass, black ones as much as white ones.
  final GlassDrop glass;

  @override
  Widget build(BuildContext context) {
    final height = small ? 44.0 : 56.0;
    final enabled = href != null || onPressed != null;

    return ActionSurface(
      href: href,
      onFollow: onFollow,
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      focusRadius: height / 2,
      builder: (context, states) {
        final words = Padding(
          padding: EdgeInsets.symmetric(horizontal: small ? 20 : 28),
          // Centred but shrink-wrapped, so the button is as wide as its label and no wider.
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            // A long label with very large text gets smaller on a small phone. It is never cut.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: context.type.button.copyWith(color: this.words),
              ),
            ),
          ),
        );
        final lit = enabled && (states.active || states.pressed);
        Widget body = SizedBox(
          height: height,
          child: GlassPill(lit: lit, drop: glass, rises: rises, child: words),
        );
        if (expand) {
          body = SizedBox(width: double.infinity, child: body);
        }
        return Opacity(
          opacity: enabled ? 1 : 0.4,
          child: PressMotion(states: states, lift: rises ? 2 : 0, child: body),
        );
      },
    );
  }
}
