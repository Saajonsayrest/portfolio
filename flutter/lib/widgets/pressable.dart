import 'package:flutter/material.dart';

import '../design/motion.dart';
import '../design/tokens.dart';
import 'pop_from.dart';

/// How well two solid colours can be told apart, from 1 to 21 (WCAG). Text needs 4.5.
double contrastOf(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return la > lb ? (la + 0.05) / (lb + 0.05) : (lb + 0.05) / (la + 0.05);
}

/// The soft, flat fill of everything that can be pressed but is not the main action: a second
/// button, a chip, the round buttons of the top bar, the marker behind the open page.
///
/// It is a little lighter than its ground. On a middle tone, such as the teal of WiPray, white
/// words would get hard to read on that, so there it is a little deeper instead. [active] is the
/// same fill under the pointer or the keyboard focus.
Color quietFill(SiteColors c, {bool active = false}) {
  final light = c.surfaceHigh;
  final fill = contrastOf(c.text, light) >= 5.4
      ? light
      : Color.lerp(c.bg, SiteColors.ink, 0.28)!;
  if (!active) {
    return fill;
  }
  // Brighter on a block of colour, and a little more of the site's blue on the plain page. Mixing in
  // the ink of the words would turn it grey.
  final onColour = c.accent == c.text;
  return onColour
      ? Color.lerp(fill, const Color(0xFFFFFFFF), c.isDark ? 0.07 : 0.4)!
      : Color.lerp(fill, c.accent, 0.1)!;
}

/// What a pressable thing looks like right now.
@immutable
class PressStates {
  const PressStates({
    this.hovered = false,
    this.focused = false,
    this.pressed = false,
  });

  final bool hovered;

  /// Keyboard focus only. A mouse click never shows the focus ring, the same as `:focus-visible`.
  final bool focused;
  final bool pressed;

  /// Hovered or keyboard focused: both get the same highlight, so nothing is hover only.
  bool get active => hovered || focused;
}

/// How a button moves: it lifts a little under the pointer, sinks a little under a press, and
/// springs back when it is let go. Only its picture moves, never the area that can be pressed.
/// With reduced motion it stands still.
class PressMotion extends StatelessWidget {
  const PressMotion({
    required this.states,
    required this.child,
    this.lift = 2,
    this.sink = 0.96,
    this.swell = 1,
    this.turn = 0,
    super.key,
  });

  final PressStates states;
  final Widget child;

  /// Its size under the pointer, 1 is unchanged, and how far it turns there, in radians.
  final double swell;
  final double turn;

  /// How far it rises on hover, in pixels.
  final double lift;

  /// Its size while it is pressed, 1 is unchanged.
  final double sink;

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) {
      return child;
    }
    final pressed = states.pressed;
    final over = states.hovered && !pressed;
    final scale = pressed ? sink : (over ? swell : 1.0);
    final rise = over ? -lift : 0.0;
    return AnimatedContainer(
      duration: pressed ? const Duration(milliseconds: 90) : Motion.base,
      curve: pressed ? Motion.standard : Curves.easeOutBack,
      transformAlignment: Alignment.center,
      transform: Matrix4.translationValues(0, rise, 0)
        ..multiply(Matrix4.diagonal3Values(scale, scale, 1))
        ..rotateZ(over ? turn : 0),
      child: child,
    );
  }
}

typedef PressableBuilder = Widget Function(
  BuildContext context,
  PressStates states,
);

/// The base of every clickable thing on the site: buttons, chips, links, accordion rows.
///
/// It gives each one the same rules from plan/02-design.md, Interaction rules:
/// pointer cursor, hover, a 2px accent focus ring for the keyboard, Enter and Space to activate,
/// a hit area of at least [minSize], and a semantics node. Its content is never selectable.
class Pressable extends StatefulWidget {
  const Pressable({
    required this.builder,
    required this.onPressed,
    this.semanticLabel,
    this.isLink = false,
    this.minSize = const Size(48, 48),
    this.focusRadius = 12,
    this.alignment = Alignment.center,
    this.excludeSemantics = false,
    this.toggled,
    super.key,
  });

  final PressableBuilder builder;

  /// Null means disabled.
  final VoidCallback? onPressed;

  /// Overrides the text a screen reader reads. Leave null to read the content.
  final String? semanticLabel;
  final bool isLink;

  /// The hit area. The visible content is centred inside it and may be smaller.
  final Size minSize;

  /// Corner radius of the visible content, so the focus ring follows its shape.
  final double focusRadius;

  /// Where the visible content sits inside the hit area. Text links use `centerLeft`, so a short
  /// label lines up with its neighbours instead of floating in the middle of a 48px box.
  final Alignment alignment;
  final bool excludeSemantics;

  /// For a switch: whether it is on right now. Null for anything that is not a switch.
  final bool? toggled;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hovered = false;
  bool _focusVisible = false;
  bool _pressed = false;

  /// With a click, a tap, a key or a screen reader. What the button opens grows out of it.
  void _press() {
    LastPressed.note(context, widget.focusRadius);
    widget.onPressed!();
  }

  void _set(void Function() change) {
    if (mounted) {
      setState(change);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final states = PressStates(
      hovered: enabled && _hovered,
      focused: enabled && _focusVisible,
      pressed: enabled && _pressed,
    );

    Widget visual = SelectionContainer.disabled(
      child: widget.builder(context, states),
    );
    if (states.focused) {
      final ring = context.colors.accent;
      visual = Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          visual,
          Positioned(
            left: -4,
            top: -4,
            right: -4,
            bottom: -4,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: ring, width: 2),
                  borderRadius: BorderRadius.circular(widget.focusRadius + 4),
                ),
              ),
            ),
          ),
        ],
      );
    }

    final press = enabled ? _press : null;
    final hitArea = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: press,
      onTapDown: (_) => _set(() => _pressed = true),
      onTapUp: (_) => _set(() => _pressed = false),
      onTapCancel: () => _set(() => _pressed = false),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: widget.minSize.width,
          minHeight: widget.minSize.height,
        ),
        child: Align(
          alignment: widget.alignment,
          widthFactor: 1,
          heightFactor: 1,
          child: visual,
        ),
      ),
    );

    final ownWords = widget.excludeSemantics || widget.semanticLabel != null;
    return Semantics(
      button: !widget.isLink,
      link: widget.isLink,
      enabled: enabled,
      toggled: widget.toggled,
      label: widget.semanticLabel,
      excludeSemantics: ownWords,
      // What is hidden from a screen reader takes its tap with it, so the tap is given here.
      onTap: ownWords ? press : null,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowHoverHighlight: (value) => _set(() => _hovered = value),
        onShowFocusHighlight: (value) => _set(() => _focusVisible = value),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              press?.call();
              return null;
            },
          ),
        },
        child: hitArea,
      ),
    );
  }
}
