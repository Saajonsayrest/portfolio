import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/profile.dart';
import '../../design/motion.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/studio_widgets.dart';
import '../../widgets/glass_drop.dart';
import '../../widgets/pressable.dart';
import 'stage_tabs.dart';
import 'stage_tour.dart';
import 'stage_words.dart';

/// The six names in a row that a finger pushes sideways. The picked one always comes into the
/// middle.
class StagePills extends StatefulWidget {
  const StagePills({required this.model, required this.side, super.key});

  final StageModel model;

  /// Space before the first and after the last one.
  final double side;

  @override
  State<StagePills> createState() => _StagePillsState();
}

class _StagePillsState extends State<StagePills> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_centre);
    if (widget.model.value > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _centre());
    }
  }

  void _centre() {
    final model = widget.model;
    final pill = model.rows[model.value].currentContext?.findRenderObject();
    if (pill == null || !_scroll.hasClients) {
      return;
    }
    // Only this row moves. `Scrollable.ensureVisible` would move the page, too.
    unawaited(
      _scroll.position.ensureVisible(
        pill,
        alignment: 0.5,
        duration: Motion.reduced(context) ? Duration.zero : Motion.slow,
        curve: Motion.standard,
      ),
    );
  }

  @override
  void dispose() {
    widget.model.removeListener(_centre);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: widget.side),
      // The ring around a focused pill is drawn outside of it.
      clipBehavior: Clip.none,
      child: StageTabs(
        model: widget.model,
        focusRadius: 22,
        alignment: Alignment.center,
        tab: (context, service, picked, states) => _Pill(
          stageName(service),
          model: widget.model,
          picked: picked,
          active: states.active,
        ),
        layout: (tabs) => Row(spacing: 8, children: tabs),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(
    this.text, {
    required this.model,
    required this.picked,
    required this.active,
  });

  final String text;
  final StageModel model;
  final bool picked;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pill = AnimatedContainer(
      duration: Motion.reduced(context) ? Duration.zero : Motion.base,
      curve: Motion.standard,
      decoration: BoxDecoration(
        color: picked ? c.button : quietFill(c, active: active),
        borderRadius: BorderRadius.circular(Corners.full),
      ),
      child: GlassHover.lit(
        on: active,
        fill: picked ? c.button : quietFill(c),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: Text(
            text,
            style: context.type.button.copyWith(
              color: picked ? c.onButton : c.text,
            ),
          ),
        ),
      ),
    );
    if (!picked) {
      return pill;
    }
    return Stack(
      children: <Widget>[
        pill,
        Positioned(
          left: 18,
          right: 18,
          bottom: 6,
          height: 2,
          child: TourLine(model: model, color: c.onButton),
        ),
      ],
    );
  }
}

/// The words of the picked service. They follow a finger that pushes them sideways, and past a
/// point the next service comes in from that side.
class StageSwipe extends StatefulWidget {
  const StageSwipe({
    required this.model,
    required this.width,
    required this.height,
    super.key,
  });

  final StageModel model;
  final double width;

  /// See [heightFor]. The same for each service.
  final double height;

  static TextStyle _textStyle(BuildContext context) =>
      context.type.lede.copyWith(fontSize: 17, height: 1.42);

  static double heightFor(BuildContext context, double width) =>
      StageWords.heightFor(
        width,
        style: _textStyle(context),
        small: context.type.small,
        button: context.type.button,
        scaler: MediaQuery.textScalerOf(context),
      );

  @override
  State<StageSwipe> createState() => _StageSwipeState();
}

class _StageSwipeState extends State<StageSwipe>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drag = AnimationController.unbounded(
    vsync: this,
  );
  late int _shown = widget.model.value;

  /// 1 when the new words come from the right.
  int _way = 1;

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_onPick);
  }

  void _onPick() {
    final next = widget.model.value;
    final last = services.length - 1;
    setState(() {
      // From the last to the first is a step to the right, and the other way round.
      _way = switch ((_shown, next)) {
        (final a, 0) when a == last => 1,
        (0, final b) when b == last => -1,
        _ => next > _shown ? 1 : -1,
      };
      _shown = next;
    });
  }

  void _onEnd(double speed) {
    final far = _drag.value.abs() > widget.width * 0.22;
    final flicked = speed.abs() > 320 && speed.sign == _drag.value.sign;
    if (far || flicked) {
      final by = _drag.value < 0 ? 1 : -1;
      _drag.value = 0;
      widget.model.step(by);
    } else if (Motion.reduced(context)) {
      _drag.value = 0;
    } else {
      springTo(_drag, 0);
    }
  }

  @override
  void dispose() {
    widget.model.removeListener(_onPick);
    _drag.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    final width = widget.width;
    final key = ValueKey<int>(_shown);
    return SizedBox(
      width: width,
      height: widget.height,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onHorizontalDragStart: (_) => _drag.stop(),
        onHorizontalDragUpdate: (drag) => _drag.value += drag.delta.dx,
        onHorizontalDragEnd: (drag) => _onEnd(drag.velocity.pixelsPerSecond.dx),
        onHorizontalDragCancel: () => _onEnd(0),
        child: AnimatedBuilder(
          animation: _drag,
          builder: (context, child) => Transform.translate(
            offset: Offset(_drag.value * 0.6, 0),
            child: Opacity(
              opacity: (1 - _drag.value.abs() / width).clamp(0.3, 1.0),
              child: child,
            ),
          ),
          child: AnimatedSwitcher(
            duration: reduced ? Motion.fast : Motion.base,
            reverseDuration: Motion.fast,
            switchInCurve: Motion.standard,
            layoutBuilder: (current, previous) => Stack(
              fit: StackFit.expand,
              children: <Widget>[...previous, ?current],
            ),
            transitionBuilder: (child, animation) {
              final comes = child.key == key;
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(
                      reduced ? 0 : 0.18 * (comes ? _way : -_way),
                      0,
                    ),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: StageWords(
              key: key,
              service: services[_shown],
              style: StageSwipe._textStyle(context),
            ),
          ),
        ),
      ),
    );
  }
}

/// The sheet under the phone on a small screen: the names, and the words of the picked one. It lies
/// over the feet of the phone.
class StageSheet extends StatelessWidget {
  const StageSheet({
    required this.model,
    required this.side,
    required this.width,
    required this.wordsHeight,
    required this.foot,
    super.key,
  });

  final StageModel model;

  /// From the edge of the sheet to the words.
  final double side;

  /// Width and height of the words.
  final double width;
  final double wordsHeight;

  /// The last line of the sheet, which ends with the block.
  final Widget foot;

  static const double _top = 12;
  static const double _between = 12;

  /// How much of the sheet has to be on the first screen: the names and all the words. The link at
  /// the end of them has some empty space under it that may stay out.
  static double firstPart(double wordsHeight) =>
      _top + 48 + _between + wordsHeight - 12;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const corner = Radius.circular(30);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: const BorderRadius.vertical(top: corner),
        boxShadow: <BoxShadow>[
          for (final layer in Shadows.soft(c.bg))
            BoxShadow(
              color: layer.color,
              blurRadius: layer.blurRadius,
              // Up, over the phone.
              offset: Offset(0, -layer.offset.dy * 0.6),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: corner),
        child: StageHands(
          model: model,
          child: Padding(
            padding: const EdgeInsets.only(top: _top),
            child: Column(
              children: <Widget>[
                StagePills(model: model, side: math.max(12, side - 6)),
                const SizedBox(height: _between),
                StageSwipe(model: model, width: width, height: wordsHeight),
                Padding(
                  padding: EdgeInsets.fromLTRB(side, 8, side, 28),
                  child: foot,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
