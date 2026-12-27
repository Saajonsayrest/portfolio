import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../design/motion.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import '../platform/dom.dart';
import 'heading.dart';
import 'reveal.dart';

/// A title whose every line is as wide as the room it gets.
///
/// The lines share one font size. A short line is drawn with wide letters and a long one with
/// narrow letters, until both end at the same edge. Resize the window and the letters follow,
/// which is what the apps on this site do with their own screens.
///
/// A line that is still too long at its narrowest gets a smaller size. A line that is still too
/// short at its widest gets up to 22 per cent larger, and after that it is left shorter. With a
/// large text setting (over 130 per cent) the title becomes ordinary text that wraps, so it can
/// really grow.
class StretchTitle extends StatefulWidget {
  const StretchTitle({
    required this.lines,
    required this.size,
    this.level = 1,
    this.color,
    this.weight = 740,
    this.lineHeight = 0.96,
    this.widest = kWidest,
    this.opens = false,
    super.key,
  });

  /// The title, already split for this window. A screen reader reads it as one sentence.
  final List<String> lines;

  /// Font size of every line.
  final double size;

  /// Heading level, 1 to 6.
  final int level;

  /// The text colour of the ground it stands on when null.
  final Color? color;
  final double weight;
  final double lineHeight;

  /// The widest a letter may get, 150 at most.
  final double widest;

  /// The title opens from narrow to full width when the site starts, once in a visit. For the hero
  /// only: every step needs new letters, which is too much work while a page slides in.
  final bool opens;

  @override
  State<StretchTitle> createState() => _StretchTitleState();
}

/// Whether the title of the hero has opened in this visit.
bool _hasOpened = false;

class _StretchTitleState extends State<StretchTitle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: 1,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    if (!widget.opens ||
        _hasOpened ||
        Motion.reduced(context) ||
        RevealScope.showAllOf(context)) {
      return;
    }
    _hasOpened = true;
    _open.value = 0;
    // The static page may still cover the app. The title waits, so the visitor sees it open.
    onceAppShown(() {
      if (mounted) {
        _open.forward();
      }
    });
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.colors.text;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final sentence = widget.lines.join(' ');

    if (scale > 1.3) {
      return Heading(
        level: widget.level,
        child: Text(
          sentence,
          style: displayStyle(
            // Already large, so it grows more slowly than body text and stays on the screen.
            size: widget.size * 0.62,
            stretch: 88,
            weight: widget.weight,
            height: 1.04,
            color: color,
          ),
        ),
      );
    }

    return Heading(
      level: widget.level,
      label: sentence,
      child: LayoutBuilder(
        builder: (context, box) {
          final fits = <LineFit>[
            for (final line in widget.lines)
              fitLine(
                line,
                room: box.maxWidth,
                size: widget.size,
                weight: widget.weight,
                widest: widget.widest,
              ),
          ];
          return AnimatedBuilder(
            animation: _open,
            builder: (context, _) {
              final t = Curves.easeOutExpo.transform(_open.value);
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (final (i, line) in widget.lines.indexed)
                    Text(
                      line,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      textScaler: TextScaler.noScaling,
                      style: displayStyle(
                        size: fits[i].size,
                        stretch:
                            kNarrowest + (fits[i].stretch - kNarrowest) * t,
                        weight: widget.weight,
                        // A smaller line keeps the rhythm of the others, a larger one needs its
                        // own height or it would touch the line above.
                        height:
                            widget.lineHeight *
                            math.max(1, widget.size / fits[i].size),
                        color: color,
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// The size and the width axis that make one line fit.
@immutable
class LineFit {
  const LineFit(this.size, this.stretch);

  final double size;
  final double stretch;
}

/// How much larger than the other lines a short line may get to reach the edge.
const double kMostGrowth = 1.22;

final Map<(String, double, double, double, double), LineFit> _fits =
    <(String, double, double, double, double), LineFit>{};

/// Finds how wide the letters of [line] must be to fill [room] at [size].
LineFit fitLine(
  String line, {
  required double room,
  required double size,
  double weight = 740,
  double widest = kWidest,
}) {
  final key = (line, room.roundToDouble(), size, weight, widest);
  final known = _fits[key];
  if (known != null) {
    return known;
  }
  double measure(double size, double stretch) {
    final painter = TextPainter(
      text: TextSpan(
        text: line,
        style: displayStyle(
          size: size,
          stretch: stretch,
          weight: weight,
          color: SiteColors.ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  // A pixel of air, so a rounding error never pushes the last letter over the edge.
  final target = math.max(1.0, room - 1);
  LineFit fit;
  final narrow = measure(size, kNarrowest);
  if (narrow >= target) {
    fit = LineFit(size * target / narrow, kNarrowest);
  } else if (measure(size, widest) case final wide when wide <= target) {
    // Wide letters alone do not reach the edge, so the line grows as well, up to a point.
    fit = LineFit(size * math.min(target / wide, kMostGrowth), widest);
  } else {
    var low = kNarrowest;
    var high = widest;
    for (var i = 0; i < 9; i++) {
      final middle = (low + high) / 2;
      if (measure(size, middle) > target) {
        high = middle;
      } else {
        low = middle;
      }
    }
    fit = LineFit(size, low);
  }
  // A window being resized asks for a new width every frame. The old ones are not needed again.
  if (_fits.length > 400) {
    _fits.clear();
  }
  return _fits[key] = fit;
}
