import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../design/motion.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/glass.dart';
import '../../widgets/glass_drop.dart';
import '../../widgets/pressable.dart';

/// One round track with a button for each choice. The chosen one stands on a pill, and the pill
/// slides to the next choice with a spring.
///
/// All the choices are always in sight: in one row where they fit, or else in even columns, so
/// a phone gets three beside each other and nothing has to be scrolled.
class FilterTrack extends StatefulWidget {
  const FilterTrack({
    required this.labels,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final List<String> labels;

  /// Index of the chosen one.
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  State<FilterTrack> createState() => _FilterTrackState();
}

class _FilterTrackState extends State<FilterTrack>
    with SingleTickerProviderStateMixin {
  static const double _edge = 5;
  static const double _height = 48;

  /// Room at both sides of a label: what it gets in one row, and the least it may have.
  static const double _pad = 20;
  static const double _leastPad = 10;

  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 260,
    ratio: 0.95,
  );

  /// 0 where the pill started, 1 at the chosen button. A spring runs a little past 1.
  late final AnimationController _slide = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );

  /// The choice the mouse is on.
  int? _over;

  void _enter(int i) => setState(() => _over = i);

  void _leave(int i) {
    if (_over == i) {
      setState(() => _over = null);
    }
  }

  /// Where the pill was when the choice changed.
  Rect? _from;
  List<Rect> _cells = const <Rect>[];

  @override
  void didUpdateWidget(FilterTrack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected == widget.selected ||
        oldWidget.selected >= _cells.length) {
      return;
    }
    _from = _pillAt(_cells[oldWidget.selected]);
    if (Motion.reduced(context)) {
      _slide.value = 1;
      return;
    }
    _slide
      ..value = 0
      ..animateWith(SpringSimulation(_spring, 0, 1, 0));
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  Rect _pillAt(Rect goal) => Rect.lerp(_from ?? goal, goal, _slide.value)!;

  /// The box of every button, for a track with [room] to use.
  List<Rect> _measure(double room, TextStyle style, TextScaler scaler) {
    final widths = <double>[
      for (final label in widget.labels) _widthOf(label, style, scaler),
    ];
    final count = widths.length;
    for (var columns = count; columns >= 1; columns--) {
      if (count % columns != 0) {
        continue;
      }
      final wide = List<double>.filled(columns, 0);
      for (var i = 0; i < count; i++) {
        wide[i % columns] = math.max(wide[i % columns], widths[i]);
      }
      final words = wide.fold(0.0, (sum, w) => sum + w);
      final most = (room - words) / (columns * 2);
      if (most < _leastPad && columns > 1) {
        continue;
      }
      // One row is as wide as its words. Columns use the whole line.
      final pad = columns == count ? math.min(_pad, most) : math.max(0.0, most);
      final cells = <Rect>[];
      for (var i = 0; i < count; i++) {
        final column = i % columns;
        final left = wide.take(column).fold(0.0, (sum, w) => sum + w + pad * 2);
        cells.add(
          Rect.fromLTWH(
            left,
            (i ~/ columns) * _height,
            wide[column] + pad * 2,
            _height,
          ),
        );
      }
      return cells;
    }
    return const <Rect>[];
  }

  static double _widthOf(String text, TextStyle style, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width.ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = context.type.button.copyWith(fontSize: 15);
    final scaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, box) {
        final cells = _measure(box.maxWidth - _edge * 2, style, scaler);
        _cells = cells;
        final width = cells.map((r) => r.right).reduce(math.max);
        final height = cells.last.bottom;
        return Glass.still(
          // The same round end on one row and on two.
          radius: _height / 2 + _edge,
          child: Container(
            width: width + _edge * 2,
            height: height + _edge * 2,
            padding: const EdgeInsets.all(_edge),
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                AnimatedBuilder(
                  animation: _slide,
                  builder: (context, pill) => Positioned.fromRect(
                    rect: _pillAt(cells[widget.selected]),
                    child: pill!,
                  ),
                  child: GlassPill(
                    lit: _over == widget.selected,
                    drop: GlassDrop.bead(c.button),
                    rises: false,
                    child: const SizedBox.expand(),
                  ),
                ),
                // The same drop as in the top bar. It goes from choice to choice with the mouse.
                Positioned.fill(
                  child: SlidingDrop(
                    to: switch (_over) {
                      final over?
                          when over != widget.selected && over < cells.length =>
                        cells[over],
                      _ => null,
                    },
                    drop: GlassDrop.on(Glass.onPage(c)),
                  ),
                ),
                for (final (i, label) in widget.labels.indexed)
                  Positioned.fromRect(
                    rect: cells[i],
                    child: MouseRegion(
                      opaque: false,
                      onEnter: (_) => _enter(i),
                      onExit: (_) => _leave(i),
                      child: _Choice(
                        label: label,
                        selected: i == widget.selected,
                        style: style,
                        onPressed: () => widget.onSelect(i),
                      ),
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

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.style,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final TextStyle style;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onPressed: onPressed,
      focusRadius: 24,
      builder: (context, states) => Semantics(
        selected: selected,
        child: SizedBox.expand(
          child: Center(
            child: PressMotion(
              states: states,
              lift: 0,
              sink: 0.94,
              swell: 1.1,
              child: AnimatedDefaultTextStyle(
                duration: Motion.fast,
                style: style.copyWith(
                  color: selected
                      ? c.onButton
                      : (states.active ? c.text : c.textMuted),
                ),
                child: Text(label, maxLines: 1, softWrap: false),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
