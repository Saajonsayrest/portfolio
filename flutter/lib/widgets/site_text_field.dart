import 'dart:ui' show SemanticsValidationResult;

import 'package:flutter/material.dart';

import '../design/motion.dart';
import '../design/shape.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import 'smooth_size.dart';

/// A text input in the site's look: the label above, a round white field, help under it, and an
/// error in `danger` that takes the place of the help.
///
/// The label is always in sight and is the field's accessible name. A tap on it puts the cursor in
/// the field, the same as a `<label>` in a browser.
class SiteTextField extends StatelessWidget {
  const SiteTextField({
    required this.label,
    required this.controller,
    required this.focusNode,
    this.help,
    this.error,
    this.counter,
    this.minLines = 1,
    this.maxLines = 1,
    this.required = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.autofillHints,
    this.scrollPadding = const EdgeInsets.all(20),
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;

  /// Quiet help under the box, until there is an error.
  final String? help;

  /// The words of the error, or null when the answer is fine.
  final String? error;

  /// A short count such as `34 of 600`.
  final String? counter;
  final int minLines;
  final int maxLines;

  /// Tells a screen reader that the field may not stay empty.
  final bool required;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final bool autocorrect;
  final Iterable<String>? autofillHints;

  /// Room kept free around the cursor when the page scrolls to it. Give it the height of anything
  /// that floats over the page.
  final EdgeInsets scrollPadding;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  static OutlineInputBorder _border(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corners.small),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final hasError = error != null;
    final below = error ?? help;
    final reduced = Motion.reduced(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // The field itself carries the label for a screen reader.
        ExcludeSemantics(
          child: GestureDetector(
            onTap: focusNode.requestFocus,
            child: Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(label, style: type.button),
            ),
          ),
        ),
        ListenableBuilder(
          listenable: focusNode,
          builder: (context, child) => AnimatedContainer(
            duration: reduced ? Duration.zero : Motion.fast,
            curve: Motion.standard,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Corners.small),
              // Not over the words of an error, which stand right under the field.
              boxShadow: focusNode.hasFocus && !hasError
                  ? Shadows.soft()
                  : null,
            ),
            child: child,
          ),
          child: Semantics(
            label: label,
            isRequired: required ? true : null,
            validationResult: hasError
                ? SemanticsValidationResult.invalid
                : SemanticsValidationResult.none,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              minLines: minLines,
              maxLines: maxLines,
              keyboardType: keyboardType,
              textInputAction: textInputAction,
              textCapitalization: textCapitalization,
              autocorrect: autocorrect,
              enableSuggestions: autocorrect,
              autofillHints: autofillHints,
              scrollPadding: scrollPadding,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              cursorColor: c.accent,
              cursorWidth: 2.5,
              cursorRadius: const Radius.circular(2),
              style: type.body.copyWith(fontSize: 17, height: 1.5),
              decoration: InputDecoration(
                filled: true,
                fillColor: c.isDark ? c.surface : const Color(0xFFFFFFFF),
                contentPadding: const EdgeInsets.fromLTRB(18, 17, 18, 17),
                enabledBorder: hasError
                    ? _border(c.danger, 2)
                    : _border(c.textFaint.withValues(alpha: 0.7), 1.5),
                focusedBorder: _border(hasError ? c.danger : c.accent, 3),
              ),
            ),
          ),
        ),
        // The page under the field moves down gently when an error comes.
        SmoothSize(
          child: below == null && counter == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: hasError
                            ? ErrorWords(error!)
                            : Text(below ?? '', style: type.small),
                      ),
                      if (counter != null) ...<Widget>[
                        const SizedBox(width: 16),
                        Text(
                          counter!,
                          style: type.small.copyWith(
                            color: hasError ? c.danger : c.textFaint,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

/// What is wrong, in `danger` with a mark in front, so it is not told by colour alone. A screen
/// reader says it when it appears.
class ErrorWords extends StatelessWidget {
  const ErrorWords(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = context.type.small.copyWith(
      color: c.danger,
      fontVariations: const <FontVariation>[FontVariation('wght', 600)],
    );
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            // In the middle of the first line, whatever the text size.
            padding: EdgeInsets.only(
              top: (MediaQuery.textScalerOf(context).scale(22.5) - 18) / 2,
            ),
            child: CustomPaint(
              size: const Size.square(18),
              painter: _AlertPainter(c.danger, c.bg),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(words, style: style)),
        ],
      ),
    );
  }
}

/// A filled circle with a line and a dot.
class _AlertPainter extends CustomPainter {
  const _AlertPainter(this.color, this.on);

  final Color color;
  final Color on;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final u = size.width / 18;
    final line = Paint()
      ..color = on
      ..strokeWidth = 2 * u
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawCircle(middle, 9 * u, Paint()..color = color)
      ..drawLine(
        middle.translate(0, -4.2 * u),
        middle.translate(0, 0.8 * u),
        line,
      )
      ..drawCircle(middle.translate(0, 4.2 * u), 1.2 * u, Paint()..color = on);
  }

  @override
  bool shouldRepaint(_AlertPainter old) => old.color != color || old.on != on;
}
