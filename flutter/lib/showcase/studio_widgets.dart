import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../design/motion.dart';
import '../design/shape.dart';
import '../design/typography.dart';
import '../widgets/pressable.dart';
import '../widgets/stretch_title.dart';
import 'studio_style.dart';

/// The spring of everything in the demo phone and around it. It is damped so much that nobody sees
/// it swing back.
SpringDescription calmSpring(Duration duration) =>
    SpringDescription.withDurationAndBounce(duration: duration, bounce: 0.05);

/// Moves [controller] to [target] with a spring, from the speed it has right now, so a second tap
/// in the middle of a movement never jumps.
void springTo(
  AnimationController controller,
  double target, {
  Duration duration = const Duration(milliseconds: 400),
}) {
  unawaited(
    controller.animateWith(
      SpringSimulation(
        calmSpring(duration),
        controller.value,
        target,
        controller.velocity,
        tolerance: const Tolerance(distance: 0.001, velocity: 0.01),
        snapToEnd: true,
      ),
    ),
  );
}

/// Follows [value] with a spring. With reduced motion it is simply there.
class Springy extends StatefulWidget {
  const Springy({
    required this.value,
    required this.builder,
    this.duration = const Duration(milliseconds: 400),
    this.child,
    super.key,
  });

  final double value;
  final Duration duration;
  final ValueWidgetBuilder<double> builder;
  final Widget? child;

  @override
  State<Springy> createState() => _SpringyState();
}

class _SpringyState extends State<Springy> with SingleTickerProviderStateMixin {
  late final AnimationController _at = AnimationController.unbounded(
    vsync: this,
    value: widget.value,
  );

  @override
  void didUpdateWidget(Springy oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) {
      return;
    }
    if (Motion.reduced(context)) {
      _at.value = widget.value;
    } else {
      springTo(_at, widget.value, duration: widget.duration);
    }
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _at,
    builder: (context, child) => widget.builder(context, _at.value, child),
    child: widget.child,
  );
}

/// A [Pressable] that sinks under the finger at once and comes back. Every control in the phone
/// is one of these.
class StudioTap extends StatefulWidget {
  const StudioTap({
    required this.builder,
    required this.onPressed,
    this.semanticLabel,
    this.focusRadius = 20,
    this.minSize = const Size(48, 48),
    this.sink = 0.07,
    this.toggled,
    super.key,
  });

  final PressableBuilder builder;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final double focusRadius;
  final Size minSize;

  /// How much smaller it gets while it is held.
  final double sink;
  final bool? toggled;

  @override
  State<StudioTap> createState() => _StudioTapState();
}

class _StudioTapState extends State<StudioTap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scale = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  Offset? _down;

  void _press(PointerDownEvent event) {
    if (widget.onPressed == null || Motion.reduced(context)) {
      return;
    }
    _down = event.position;
    springTo(
      _scale,
      1 - widget.sink,
      duration: const Duration(milliseconds: 160),
    );
  }

  void _release() {
    if (_down == null) {
      return;
    }
    _down = null;
    springTo(_scale, 1);
  }

  void _activate() {
    widget.onPressed!();
    // Enter or Space: there was no finger to press it down.
    if (_down == null &&
        !_scale.isAnimating &&
        mounted &&
        !Motion.reduced(context)) {
      _scale.value = 1 - widget.sink;
      springTo(_scale, 1);
    }
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.semanticLabel;
    final control = Listener(
      onPointerDown: _press,
      onPointerMove: (event) {
        // The finger is scrolling the page, so this is not a press.
        final down = _down;
        if (down != null && (event.position - down).distance > 12) {
          _release();
        }
      },
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: Pressable(
        onPressed: widget.onPressed == null ? null : _activate,
        focusRadius: widget.focusRadius,
        minSize: widget.minSize,
        toggled: widget.toggled,
        builder: (context, states) => ScaleTransition(
          scale: _scale,
          child: ExcludeSemantics(
            excluding: label != null,
            child: widget.builder(context, states),
          ),
        ),
      ),
    );
    // The name goes around the control and not into it, because a Pressable with a label of its own
    // loses its tap for a screen reader.
    return label == null ? control : Semantics(label: label, child: control);
  }
}

/// A filled button inside the phone.
class PhoneButton extends StatelessWidget {
  const PhoneButton({
    required this.label,
    required this.onPressed,
    this.light = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  /// White with brand words, for a screen that is filled with the brand colour. At night it is the
  /// light brand colour with dark words.
  final bool light;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    final enabled = onPressed != null;
    final fill = !light
        ? style.primary
        : (style.night ? style.accent : style.surface);
    return StudioTap(
      onPressed: onPressed,
      focusRadius: 26,
      sink: 0.04,
      builder: (context, states) => AnimatedContainer(
        duration: Motion.fast,
        height: 52,
        width: double.infinity,
        decoration: BoxDecoration(
          color: enabled
              ? (states.active ? Color.lerp(fill, style.ground, 0.22) : fill)
              : style.quiet,
          borderRadius: BorderRadius.circular(Corners.full),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: style.font(
            16,
            weight: 700,
            color: !enabled
                ? style.muted
                : !light
                ? StudioStyle.onPrimary
                : (style.night ? style.bg : style.primary),
          ),
        ),
      ),
    );
  }
}

/// A row of choices with one white marker that slides to the picked one.
class PhoneSegments extends StatelessWidget {
  const PhoneSegments({
    required this.labels,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  static const double _pad = 4;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.quiet,
        borderRadius: BorderRadius.circular(Corners.full),
      ),
      child: SizedBox(
        height: 48,
        child: LayoutBuilder(
          builder: (context, box) {
            final each = (box.maxWidth - _pad * 2) / labels.length;
            return Stack(
              children: <Widget>[
                Springy(
                  value: selected.toDouble(),
                  builder: (context, at, marker) => Positioned(
                    left: _pad + each * at,
                    top: _pad,
                    bottom: _pad,
                    width: each,
                    child: marker!,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: style.surface,
                      borderRadius: BorderRadius.circular(Corners.full),
                      border: style.edge,
                      boxShadow: Shadows.soft(style.ground),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _pad),
                    child: Row(
                      children: <Widget>[
                        for (final (i, label) in labels.indexed)
                          Expanded(
                            child: PhoneSegment(
                              label: label,
                              selected: i == selected,
                              onPressed: () => onSelect(i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One choice in [PhoneSegments].
class PhoneSegment extends StatelessWidget {
  const PhoneSegment({
    required this.label,
    required this.selected,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return Semantics(
      selected: selected,
      child: StudioTap(
        onPressed: onPressed,
        builder: (context, states) => SizedBox(
          height: 48,
          child: Center(
            child: Text(
              label,
              style: style.font(
                14,
                weight: 650,
                color: selected || states.active ? style.text : style.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A tile with a soft shadow, for the rows and cards of an app.
class PhoneTile extends StatelessWidget {
  const PhoneTile({
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.radius,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.surface,
        borderRadius: BorderRadius.circular(radius ?? style.radius),
        border: style.edge,
        boxShadow: Shadows.soft(style.ground),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// One line in the display face that fills its width: few letters are wide, many are narrow. The
/// same idea as the titles of this site, with the weight of the brand.
class PhoneTitle extends StatelessWidget {
  const PhoneTitle(this.text, {required this.size, this.color, super.key});

  final String text;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final fit = fitLine(
          text,
          room: box.maxWidth,
          size: size,
          weight: style.weight,
          widest: style.widest,
        );
        return SizedBox(
          height: size * 1.12,
          child: Align(
            alignment: Alignment.centerLeft,
            // The letters get wider or narrower with a spring while an amount is typed.
            child: Springy(
              value: fit.stretch,
              builder: (context, stretch, _) => Text(
                text,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: displayStyle(
                  size: fit.size,
                  stretch: stretch,
                  weight: style.weight,
                  color: color ?? style.text,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
