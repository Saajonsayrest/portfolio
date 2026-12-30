import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;

import '../../content/profile.dart';
import '../../design/motion.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/glass_drop.dart';
import '../../widgets/stretch_title.dart';
import 'stage_tabs.dart';
import 'stage_tour.dart';
import 'stage_words.dart';

/// The six names in large letters, one under the other. The picked one is larger, and its words are
/// open under it. The others slide up or down to make room.
///
/// The whole list always has the same height. While it changes, the names are only painted at
/// another place and in another size.
class StageList extends StatefulWidget {
  const StageList({
    required this.model,
    required this.width,
    required this.nameSize,
    required this.row,
    required this.wordsHeight,
    super.key,
  });

  final StageModel model;
  final double width;

  /// Font size of the picked name.
  final double nameSize;

  /// Height of a name that is not picked.
  final double row;

  /// See [wordsHeightFor].
  final double wordsHeight;

  /// How large the names are that are not picked.
  static const double rest = 0.74;

  /// Between the picked name and its words, and between the words and the next name.
  static const double _over = 6;
  static const double _under = 14;

  /// The row of the picked name. The others are this same row in a smaller size, and there it still
  /// has to be 48 high for a finger.
  static double _pickedRow(double nameSize) =>
      math.max(48 / rest, nameSize * 1.24);

  static TextStyle _textStyle(BuildContext context) =>
      context.type.lede.copyWith(fontSize: 19, height: 1.42);

  /// The height of the words under the picked name, the same for each service.
  static double wordsHeightFor(BuildContext context, double width) =>
      StageWords.heightFor(
        width,
        style: _textStyle(context),
        small: context.type.small,
        button: context.type.button,
        scaler: MediaQuery.textScalerOf(context),
      );

  /// The height of the whole list, known before it is built.
  static double heightFor({
    required double nameSize,
    required double row,
    required double wordsHeight,
  }) =>
      row * (services.length - 1) +
      _pickedRow(nameSize) +
      _over +
      wordsHeight +
      _under;

  @override
  State<StageList> createState() => _StageListState();
}

class _StageListState extends State<StageList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
    value: 1,
  );

  /// How open each service was when the last change began, 0 to 1. Together they are always 1.
  late List<double> _from = _opened(widget.model.value);
  late List<double> _to = _from;

  static List<double> _opened(int picked) => <double>[
    for (var i = 0; i < services.length; i++) i == picked ? 1 : 0,
  ];

  double _openOf(int i) =>
      _from[i] + (_to[i] - _from[i]) * Motion.standard.transform(_move.value);

  /// The name the mouse is on.
  int? _over;

  void _enter(int i) => setState(() => _over = i);

  void _leave(int i) {
    if (_over == i) {
      setState(() => _over = null);
    }
  }

  /// The box of the drop of glass under name [i], when the picked one is open.
  Rect _dropFor(int i, double pickedRow, double open) {
    final picked = widget.model.value;
    final own = i == picked;
    final height = own ? pickedRow : widget.row;
    final top =
        widget.row * i + (i > picked ? pickedRow - widget.row + open : 0);
    final words =
        _Name.widthOf(
          stageName(services[i]),
          size: widget.nameSize,
          room: widget.width,
        ) *
        (own ? 1 : StageList.rest);
    const side = 20.0;
    // Between two names there stays a little air.
    return Rect.fromLTRB(-side, top + 2, words + side, top + height - 2);
  }

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_onPick);
  }

  void _onPick() {
    final now = <double>[for (var i = 0; i < services.length; i++) _openOf(i)];
    setState(() {
      _from = now;
      _to = _opened(widget.model.value);
    });
    if (Motion.reduced(context)) {
      _move.value = 1;
    } else {
      unawaited(_move.forward(from: 0));
    }
  }

  @override
  void dispose() {
    widget.model.removeListener(_onPick);
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width;
    final row = widget.row;
    final pickedRow = StageList._pickedRow(widget.nameSize);
    final wordsHeight = widget.wordsHeight;
    final open = StageList._over + wordsHeight + StageList._under;
    final picked = widget.model.value;
    final reduced = Motion.reduced(context);

    // The list of tabs begins with the first name and ends with the last one, without the empty part
    // of a row and without the words. A list that shows only empty space at the edge of the window
    // has no tab for a screen reader.
    final air = math.max(0.0, (row - pickedRow * StageList.rest) / 2);
    final above = picked == 0 ? 0.0 : air;
    final below = picked == services.length - 1 ? open : air;

    return SizedBox(
      width: width,
      height: row * (services.length - 1) + pickedRow + open,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          // The same drop as in the bars. It goes from name to name with the mouse.
          Positioned.fill(
            child: SlidingDrop(
              to: switch (_over) {
                final over? => _dropFor(over, pickedRow, open),
                null => null,
              },
              drop: GlassDrop.on(context.colors, radius: 28),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: above,
            bottom: below,
            // A screen reader gets all the names first, and then the words that stand between them.
            child: Semantics(
              container: true,
              sortKey: const OrdinalSortKey(0),
              child: StageTabs(
                model: widget.model,
                tab: (context, service, picked, states) => MouseRegion(
                  opaque: false,
                  onEnter: (_) => _enter(services.indexOf(service)),
                  onExit: (_) => _leave(services.indexOf(service)),
                  child: SizedBox(
                    height: pickedRow,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _Name(
                        stageName(service),
                        size: widget.nameSize,
                        width: width,
                        picked: picked,
                        active: states.active,
                        model: widget.model,
                      ),
                    ),
                  ),
                ),
                layout: (tabs) => Flow(
                  clipBehavior: Clip.none,
                  delegate: _NamesFlow(
                    move: _move,
                    openOf: _openOf,
                    from: _from,
                    to: _to,
                    above: above,
                    row: row,
                    pickedRow: pickedRow,
                    open: open,
                  ),
                  children: tabs,
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: row * picked + pickedRow + StageList._over,
            width: width,
            height: wordsHeight,
            // The new words wait until the names have made room for them.
            child: Semantics(
              container: true,
              sortKey: const OrdinalSortKey(1),
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: reduced ? 160 : 540),
                reverseDuration: const Duration(milliseconds: 90),
                switchInCurve: reduced
                    ? Curves.linear
                    : const Interval(0.54, 1, curve: Curves.easeOut),
                layoutBuilder: (current, previous) =>
                    current ?? const SizedBox.shrink(),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: Offset(0, reduced ? 0 : -0.06),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: StageWords(
                  key: ValueKey<int>(picked),
                  service: services[picked],
                  style: StageList._textStyle(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One name in the display face, on one line. A long one gets narrower letters.
class _Name extends StatelessWidget {
  const _Name(
    this.text, {
    required this.size,
    required this.width,
    required this.picked,
    required this.active,
    required this.model,
  });

  final String text;
  final double size;
  final double width;
  final bool picked;
  final bool active;
  final StageModel model;

  static const double _widest = 88;

  /// How wide [text] is drawn when it is the picked one.
  static double widthOf(
    String text, {
    required double size,
    required double room,
  }) {
    final fit = fitLine(text, room: room, size: size, widest: _widest);
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: displayStyle(
          size: math.min(size, fit.size),
          stretch: fit.stretch,
          weight: 720,
          // Only measured, never drawn.
          color: SiteColors.ink,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fit = fitLine(text, room: width, size: size, widest: _widest);
    final name = Text(
      text,
      maxLines: 1,
      softWrap: false,
      textScaler: TextScaler.noScaling,
      style: displayStyle(
        size: math.min(size, fit.size),
        stretch: fit.stretch,
        weight: 720,
        color: picked || active ? c.text : quietOn(c),
      ),
    );
    if (!picked) {
      return name;
    }
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        name,
        Positioned(
          left: 0,
          right: 0,
          bottom: -5,
          height: 3,
          child: TourLine(model: model, color: c.text),
        ),
      ],
    );
  }
}

class _NamesFlow extends FlowDelegate {
  _NamesFlow({
    required this.move,
    required this.openOf,
    required this.from,
    required this.to,
    required this.above,
    required this.row,
    required this.pickedRow,
    required this.open,
  }) : super(repaint: move);

  final Animation<double> move;
  final double Function(int) openOf;
  final List<double> from;
  final List<double> to;

  /// How far under the top of the first row this list begins.
  final double above;
  final double row;
  final double pickedRow;
  final double open;

  @override
  Size getSize(BoxConstraints constraints) => constraints.biggest;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints(maxWidth: constraints.maxWidth);

  @override
  void paintChildren(FlowPaintingContext context) {
    var top = -above;
    for (var i = 0; i < context.childCount; i++) {
      final opened = openOf(i);
      final height = row + (pickedRow - row) * opened;
      final scale = StageList.rest + (1 - StageList.rest) * opened;
      context.paintChild(
        i,
        transform: Matrix4.translationValues(
          0,
          top + (height - pickedRow * scale) / 2,
          0,
        )..scaleByDouble(scale, scale, 1, 1),
      );
      top += height + open * opened;
    }
  }

  @override
  bool shouldRelayout(_NamesFlow old) =>
      old.row != row || old.pickedRow != pickedRow || old.open != open;

  @override
  bool shouldRepaint(_NamesFlow old) =>
      old.from != from ||
      old.to != to ||
      old.above != above ||
      old.row != row ||
      old.pickedRow != pickedRow ||
      old.open != open;
}
