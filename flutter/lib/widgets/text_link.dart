import 'package:flutter/material.dart';

import '../design/motion.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import 'icons.dart';
import 'site_link.dart';

/// A text link. A line draws in under it from the left on hover or keyboard focus.
/// Inside a paragraph ([inline]) a quiet underline also stays under it all the time, so a link
/// there is not marked by colour alone. Standalone links (menus, footer lists) sit in a place
/// that already says "link", so they stay clean until hovered. With an [arrow] the words are
/// heavier and the arrow moves on.
class TextLink extends StatelessWidget {
  const TextLink({
    required this.label,
    required this.href,
    this.style,
    this.inline = false,
    this.arrow = false,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final String href;

  /// Defaults to the body style, or to the style of a button's label with an [arrow].
  final TextStyle? style;

  /// Inside a paragraph. Drops the 48px hit area so the line height stays normal.
  final bool inline;

  /// Adds a small arrow after the label.
  final bool arrow;
  final String? semanticLabel;

  static const double _line = 2;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final base = style ?? (arrow ? type.button : type.body);
    final reduced = Motion.reduced(context);

    return SiteLink(
      href: href,
      semanticLabel: semanticLabel,
      minSize: inline ? Size.zero : const Size(48, 48),
      alignment: Alignment.centerLeft,
      focusRadius: 8,
      builder: (context, states) {
        final color = states.active ? c.accent : (base.color ?? c.text);
        return AnimatedOpacity(
          // A press answers at once, on a touch screen too, where nothing hovers.
          opacity: states.pressed ? 0.6 : 1,
          duration: Motion.fast,
          child: Padding(
            // As much above the words as the line takes under them, so a link stands level with
            // the plain text beside it.
            padding: EdgeInsets.only(top: inline ? 0 : 6, bottom: 2),
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Flexible(
                        child: Text(label, style: base.copyWith(color: color)),
                      ),
                      if (arrow) ...<Widget>[
                        const SizedBox(width: 7),
                        AnimatedSlide(
                          duration: Motion.base,
                          curve: Curves.easeOutBack,
                          offset: states.active && !reduced
                              ? const Offset(0.22, 0)
                              : Offset.zero,
                          child: SiteIcon(
                            SiteIconKind.arrowRight,
                            // As large as the words beside it, whatever text size is set.
                            size: MediaQuery.textScalerOf(context).scale(18),
                            strokeWidth: 2.25,
                            color: color,
                          ),
                        ),
                        // Room for the arrow to move into, so the line ends under its tip.
                        const SizedBox(width: 4),
                      ],
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: _line,
                  child: Stack(
                    children: <Widget>[
                      if (inline)
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: (base.color ?? c.text).withValues(
                                alpha: 0.35,
                              ),
                              borderRadius: BorderRadius.circular(_line / 2),
                            ),
                          ),
                        ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AnimatedFractionallySizedBox(
                          duration: reduced ? Duration.zero : Motion.base,
                          curve: Motion.standard,
                          widthFactor: states.active ? 1 : 0,
                          heightFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: c.accent,
                              borderRadius: BorderRadius.circular(_line / 2),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
