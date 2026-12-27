import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../platform/dom.dart';
import '../../showcase/studio_phone.dart';
import '../../showcase/studio_pieces.dart';
import '../../showcase/studio_remote.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/active_when_visible.dart';
import '../../widgets/pinned_steps.dart';
import '../../widgets/stretch_title.dart';
import 'stage_ground.dart';
import 'stage_lean.dart';
import 'stage_list.dart';
import 'stage_pills.dart';
import 'stage_tabs.dart';
import 'stage_tour.dart';

/// The first screen of the Services page: one large live phone and the six services to pick from.
/// Pick one, and the phone runs it, its pieces come out of the phone, the block takes the colour of
/// the app where he did it (stage_ground.dart), and the words change. The phone never moves and the
/// block never gets taller.
///
/// The block stays on the window while the page scrolls through the services. Until the visitor
/// touches something, it goes to the next one by itself (stage_tour.dart).
class ServicesStage extends StatefulWidget {
  const ServicesStage({this.service, super.key});

  /// The id of the service to begin with, from the address. Null begins with the first.
  final String? service;

  @override
  State<ServicesStage> createState() => _ServicesStageState();
}

class _ServicesStageState extends State<ServicesStage> {
  late final StageModel _model = StageModel(id: widget.service);
  final StudioRemote _remote = StudioRemote();

  /// Keeps the phone and what was done in it when the window changes its layout.
  final GlobalKey _phoneKey = GlobalKey(debugLabel: 'Demo phone');
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) {
      return;
    }
    _asked = true;
    // Who comes for one service stays on it.
    if (canTour(context) && StageModel.indexOf(widget.service) == null) {
      onceAppShown(() {
        if (mounted) {
          _model.startTour();
        }
      });
    }
  }

  @override
  void didUpdateWidget(ServicesStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = StageModel.indexOf(widget.service);
    if (index != null && oldWidget.service != widget.service) {
      _model
        ..touch()
        ..value = index;
    }
  }

  @override
  void dispose() {
    _model.dispose();
    _remote.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Measured here and not inside the block: there, every step of a colour that blends in would
    // measure all of it again.
    final plan = _Plan.of(context);
    return PinnedSteps(
      // A phone on its side does not show the names, the words and the demo at once, so there the
      // page just scrolls.
      steps: context.layout.isShort ? 0 : services.length - 1,
      holdAt: plan.holdAt,
      onStart: (step) {
        if (StageModel.indexOf(widget.service) == null) {
          _model.value = step;
        }
      },
      onStep: (by) => _model
        ..touch()
        ..step(by),
      child: XrayLabel(
        entry: Xray.servicesList,
        child: StageGround(
          model: _model,
          // Built once. Each part of it listens to the model by itself.
          child: _Content(
            plan: plan,
            model: _model,
            set: _Set(
              plan: plan,
              model: _model,
              remote: _remote,
              phoneKey: _phoneKey,
              night: Ground.isNight(context),
              grounds: <Color>[
                for (var i = 0; i < services.length; i++)
                  Ground.shownOf(context, stageGroundOf(context, i)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// How the parts stand.
enum _Order {
  /// The names in a column at the left, the phone at the right.
  beside,

  /// The title over both columns, for a window that is taller than it is wide.
  across,

  /// One column, and the words on a sheet over the feet of the phone.
  stacked,

  /// The phone on its side, with the title beside it.
  lying,

  /// The phone on its side, with the title over it.
  lyingStacked,
}

/// Every size on the stage. It depends only on the window and the text size, never on the service
/// that is picked, so nothing jumps when another one is picked.
class _Plan {
  const _Plan({
    required this.order,
    required this.tour,
    required this.block,
    required this.margin,
    required this.top,
    required this.bottom,
    required this.lines,
    required this.titleSize,
    required this.area,
    required this.phone,
    required this.words,
    required this.wordsHeight,
    this.height = 0,
    this.holdAt = double.infinity,
    this.nameSize = 0,
    this.row = 0,
  });

  final _Order order;

  /// Whether the button of the tour needs a place.
  final bool tour;

  /// The block: its width, and the least height it has.
  final double block;
  final double height;

  /// See [PinnedSteps.holdAt].
  final double holdAt;

  /// From the edge of the block to its content.
  final double margin;
  final double top;
  final double bottom;

  final List<String> lines;
  final double titleSize;

  /// The space the phone has with its pieces, and where the phone stands in it. With a sheet the
  /// phone reaches [under] further down than what can be seen of it.
  final Size area;
  final Rect phone;

  /// Width and height of the words of one service.
  final double words;
  final double wordsHeight;

  /// Font size of the picked name in the list, and the height of a name that is not picked.
  final double nameSize;
  final double row;

  bool get lies => order == _Order.lying || order == _Order.lyingStacked;

  /// The part of the phone under the sheet.
  double get covered => order == _Order.stacked ? under : 0;

  static const double lineHeight = 1.02;

  /// Between the title and its line, and between that line and the list. The button of the tour is
  /// higher than the line, so it takes some of both.
  double get afterTitle => tour ? 4 : 14;
  double get overList => tour ? 8 : 18;

  /// How far the sheet lies over the phone.
  static const double under = 48;

  static const List<String> _one = <String>[ServicesCopy.demoTitle];

  static _Plan of(BuildContext context) {
    final layout = context.layout;
    final inset = blockInset(layout);
    final margin = (layout.width - layout.contentWidth) / 2 - inset;
    final large = MediaQuery.textScalerOf(context).scale(16) / 16 > 1.3;
    if (layout.isShort && !large) {
      return _lying(context, layout, margin, inset);
    }
    if (layout.contentWidth >= 640 && !large) {
      return _beside(context, layout, margin, inset);
    }
    return _stacked(context, layout, margin, inset);
  }

  static double _titleHeight(List<String> lines, double size, double room) {
    var height = 0.0;
    for (final line in lines) {
      final fit = fitLine(line, room: room, size: size);
      height += math.max(size, fit.size) * lineHeight;
    }
    return height;
  }

  static _Plan _beside(
    BuildContext context,
    SiteLayout layout,
    double margin,
    double inset,
  ) {
    final tour = canTour(context);
    final block = layout.width - inset * 2;
    final content = layout.contentWidth;
    final height = layout.height - inset * 2;
    final top = layout.topBarClearance - inset + (layout.isWide ? 8 : 12);
    final bottom = 32 + layout.bottomBarHeight;
    final room = height - top - bottom;
    final across = layout.height > layout.width * 0.95;

    // The phone is as tall as the block allows, and never wider than half of it.
    final titleAcross = math.min(content * 0.13, 132.0);
    final over = across ? titleAcross * lineHeight + 14 + 34 + 36 : 0.0;
    final phoneWidth = math.min(
      (room - over).clamp(520, 1040) / 2.08,
      content * (across ? 0.42 : 0.44),
    );
    final phoneHeight = phoneWidth * 2.08;

    // The block fills the window, with calm air around what stands in it. On a very tall window it
    // ends before that air gets empty, and then the page does not hold it.
    final filled = math.min(height, (top + over + phoneHeight + bottom) * 1.3);

    // Room for the pieces on both sides of the phone.
    final gap = across ? 56.0 : (content * 0.13).clamp(96, 170).toDouble();
    final outside = across ? 34.0 : 0.0;
    final free = content - phoneWidth - gap - outside;
    final nameSize = across
        ? (free * 0.105).clamp(32, 56).toDouble()
        // The longest name needs about 13 times its size. In a narrow column its letters get
        // narrower.
        : math.min(free * 0.086, phoneHeight * 0.074).clamp(32, 62).toDouble();
    final column = math.min(free, math.max(nameSize * 13, 630.0));
    final area = Size(block - margin - column, phoneHeight);
    final spare = area.width - margin - phoneWidth;
    final phone = Rect.fromLTWH(
      across ? spare - outside : spare * 0.72,
      0,
      phoneWidth,
      phoneHeight,
    );

    final least = math.max(48.0, nameSize * StageList.rest * 1.12);
    final wordsHeight = StageList.wordsHeightFor(context, column);
    double listHeight(double row) => StageList.heightFor(
      nameSize: nameSize,
      row: row,
      wordsHeight: wordsHeight,
    );
    _Plan plan(List<String> lines, double titleSize, double row) => _Plan(
      order: across ? _Order.across : _Order.beside,
      tour: tour,
      block: block,
      height: filled,
      margin: margin,
      top: top,
      bottom: bottom,
      lines: lines,
      titleSize: titleSize,
      area: area,
      phone: phone,
      words: column,
      wordsHeight: wordsHeight,
      nameSize: nameSize,
      row: row,
    );
    if (across) {
      // The rows spread until the list is as tall as the phone.
      final row = (phoneHeight - listHeight(least)) / 5 + least;
      return plan(_one, titleAcross, row.clamp(least, 66).toDouble());
    }

    // The title gets the height that the list leaves: two lines, or one in a low window.
    final left =
        phoneHeight -
        listHeight(least) -
        _ledeHeight(context, column - (tour ? _Lede.button : 0)) -
        32;
    final two = left >= 124;
    final lines = two ? ServicesCopy.demoLines : _one;
    var size = column * (two ? 0.21 : 0.13);
    // A smaller size lets the short line grow, so it takes a few steps to find the one that fits.
    for (var i = 0; i < 6; i++) {
      final wanted = _titleHeight(lines, size, column);
      if (wanted <= left || size <= 40) {
        break;
      }
      size = math.max(40, (size * left / wanted).floorToDouble());
    }
    return plan(lines, size, least);
  }

  static double _ledeHeight(BuildContext context, double width) {
    final painter = TextPainter(
      text: TextSpan(text: ServicesCopy.demoLede, style: _ledeStyle(context)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  static _Plan _stacked(
    BuildContext context,
    SiteLayout layout,
    double margin,
    double inset,
  ) {
    final block = layout.width - inset * 2;
    final content = layout.contentWidth;
    final top = layout.topBarClearance - inset;
    final words = math.min(content, 560.0);
    final wordsHeight = StageSwipe.heightFor(context, words);
    final titleSize = math.min(content * 0.125, 72.0);

    // The first screen ends over the bar with the pages.
    final low = layout.height - inset - layout.bottomBarHeight - 8;
    final free =
        low -
        (top + titleSize * lineHeight + 14) -
        StageSheet.firstPart(wordsHeight);
    final shown = free.clamp(404, 600).toDouble();
    // A little room on both sides, where the pieces stand.
    final phoneWidth = (content * 0.82).clamp(236, 312).toDouble();
    return _Plan(
      order: _Order.stacked,
      tour: canTour(context),
      block: block,
      margin: margin,
      top: top,
      // The sheet goes on behind the bar with the pages while the block is held.
      bottom: layout.bottomBarHeight,
      // The title has gone and the whole phone is seen, with the names and the first words under it.
      // In a very low window the head of the phone goes behind the top bar for them, and the end of
      // the sheet waits for the last step.
      holdAt: math.max(
        titleSize * lineHeight + 14 + 10,
        top + titleSize * lineHeight + 14 + shown + 122 - low,
      ),
      lines: _one,
      titleSize: titleSize,
      area: Size(block, shown + under),
      phone: Rect.fromLTWH(
        (block - phoneWidth) / 2,
        0,
        phoneWidth,
        shown + under,
      ),
      words: words,
      wordsHeight: wordsHeight,
    );
  }

  static _Plan _lying(
    BuildContext context,
    SiteLayout layout,
    double margin,
    double inset,
  ) {
    final content = layout.contentWidth;
    final beside = content >= 700;
    final column = beside ? math.min(content * 0.36, 320.0) : content;
    final top = layout.topBarClearance - inset + 6;
    // As low as the scenes allow, so the row with the names begins on the first screen.
    final height = (layout.height - inset - top - 74)
        .clamp(262, 372)
        .toDouble();
    final width = math.min(
      beside ? content - column - 28 : content,
      height * 2.06,
    );
    final words = math.min(content, 560.0);
    return _Plan(
      order: beside ? _Order.lying : _Order.lyingStacked,
      tour: canTour(context),
      block: layout.width - inset * 2,
      margin: margin,
      top: top,
      bottom: 20,
      lines: beside ? ServicesCopy.demoLines : _one,
      titleSize: beside ? column * 0.2 : content * 0.12,
      area: Size(width, height),
      phone: Rect.fromLTWH(0, 0, width, height),
      words: words,
      wordsHeight: StageSwipe.heightFor(context, words),
    );
  }
}

TextStyle _ledeStyle(BuildContext context) {
  final lede = context.type.lede;
  return lede.copyWith(fontSize: math.min(lede.fontSize!, 20));
}

/// The phone with a disc of light behind it and its pieces around it.
class _Set extends StatelessWidget {
  const _Set({
    required this.plan,
    required this.model,
    required this.remote,
    required this.phoneKey,
    required this.night,
    required this.grounds,
  });

  final _Plan plan;
  final StageModel model;
  final StudioRemote remote;
  final GlobalKey phoneKey;
  final bool night;

  /// What the phone stands on for each service.
  final List<Color> grounds;

  @override
  Widget build(BuildContext context) {
    final phone = plan.phone;
    final seen = Rect.fromLTRB(
      phone.left,
      phone.top,
      phone.right,
      phone.bottom - plan.covered,
    );
    // Never so wide that it lies under the words.
    final light = math.min(
      phone.width * 1.72,
      phone.width + 2 * math.max(0, phone.left - 8),
    );
    final screen = StageHands(
      model: model,
      child: XrayLabel(
        entry: Xray.servicesDemo,
        // One group, so Tab goes through the whole phone in one run.
        child: FocusTraversalGroup(
          child: Builder(
            // The phone is a picture of an app with a fixed screen size, so its text keeps its
            // size when the visitor makes the page text larger. It would overflow its own screen.
            builder: (context) => MediaQuery.withNoTextScaling(
              child: ValueListenableBuilder<int>(
                valueListenable: model,
                builder: (context, index, _) => StageLean(
                  child: StudioPhone(
                    scene: model.scene,
                    size: phone.size,
                    ground: grounds[index],
                    covered: plan.covered,
                    night: night,
                    remote: remote,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return ActiveWhenVisible(
      key: phoneKey,
      child: SizedBox.fromSize(
        size: plan.area,
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            if (!plan.lies)
              Positioned.fromRect(
                rect: Rect.fromCircle(center: seen.center, radius: light / 2),
                child: _Light(night: night),
              ),
            // With a key, so a phone that is turned on its side keeps what was done on it.
            Positioned.fromRect(
              key: const ValueKey<String>('phone'),
              rect: phone,
              child: screen,
            ),
            if (!plan.lies)
              Positioned.fill(
                bottom: plan.covered,
                child: StageHands(
                  model: model,
                  child: MediaQuery.withNoTextScaling(
                    child: ValueListenableBuilder<int>(
                      valueListenable: model,
                      builder: (context, index, _) => StudioPieces(
                        scene: model.scene,
                        remote: remote,
                        phone: seen,
                        size: Size(plan.area.width, seen.height),
                        small: plan.order != _Order.beside,
                        night: night,
                      ),
                    ),
                  ),
                ),
              ),
            if (plan.tour && plan.order == _Order.stacked)
              Positioned(
                right: 0,
                top: seen.bottom - TourButton.size - 6,
                child: TourButton(model: model),
              ),
          ],
        ),
      ),
    );
  }
}

/// A large round light on the ground behind the phone.
class _Light extends StatelessWidget {
  const _Light({required this.night});

  final bool night;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xFFFFFFFF).withValues(
        // At night the ground has a light of its own.
        alpha: night ? 0.04 : (context.colors.isDark ? 0.08 : 0.26),
      ),
    ),
  );
}

class _Content extends StatelessWidget {
  const _Content({required this.plan, required this.model, required this.set});

  final _Plan plan;
  final StageModel model;
  final Widget set;

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
    policy: OrderedTraversalPolicy(),
    child: switch (plan.order) {
      _Order.beside || _Order.across => _beside(),
      _Order.stacked => _stacked(),
      _Order.lying || _Order.lyingStacked => _lying(),
    },
  );

  Widget _title() => _Turn(
    0,
    child: StretchTitle(
      lines: plan.lines,
      size: plan.titleSize,
      lineHeight: _Plan.lineHeight,
    ),
  );

  Widget _beside() {
    final across = plan.order == _Order.across;
    final side = EdgeInsets.only(right: across ? plan.margin : 0);
    final head = <Widget>[
      Padding(padding: side, child: _title()),
      SizedBox(height: plan.afterTitle),
      Padding(
        padding: side,
        child: _Turn(1, child: _Lede(model: plan.tour ? model : null)),
      ),
    ];
    final list = _Turn(
      2,
      child: ActiveWhenVisible(
        child: StageHands(
          model: model,
          child: StageList(
            model: model,
            width: plan.words,
            nameSize: plan.nameSize,
            row: plan.row,
            wordsHeight: plan.wordsHeight,
          ),
        ),
      ),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: plan.height),
      child: Padding(
        // The space of the pieces goes to the edge of the block.
        padding: EdgeInsets.only(
          left: plan.margin,
          top: plan.top,
          bottom: plan.bottom,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          heightFactor: 1,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (across) ...<Widget>[
                ...head,
                SizedBox(height: plan.overList + 18),
              ],
              Row(
                crossAxisAlignment: across
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: <Widget>[
                  if (across)
                    list
                  else
                    SizedBox(
                      width: plan.words,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: plan.phone.height,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: head,
                            ),
                            Padding(
                              padding: EdgeInsets.only(top: plan.overList),
                              child: list,
                            ),
                          ],
                        ),
                      ),
                    ),
                  _Turn(3, child: set),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stacked() => Padding(
    padding: EdgeInsets.only(top: plan.top),
    child: Column(
      children: <Widget>[
        Padding(
          padding: EdgeInsets.symmetric(horizontal: plan.margin),
          child: _title(),
        ),
        const SizedBox(height: 14),
        Stack(
          alignment: Alignment.topCenter,
          children: <Widget>[
            _Turn(1, child: set),
            Padding(
              padding: EdgeInsets.only(top: plan.phone.height - plan.covered),
              child: _Turn(
                2,
                child: ActiveWhenVisible(
                  child: StageSheet(
                    model: model,
                    side: plan.margin,
                    width: plan.words,
                    wordsHeight: plan.wordsHeight,
                    foot: Padding(
                      padding: EdgeInsets.only(bottom: plan.bottom),
                      child: const _Note(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _lying() {
    final beside = plan.order == _Order.lying;
    final button = plan.tour
        ? _Turn(1, child: TourButton(model: model))
        : const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        plan.margin,
        plan.top,
        plan.margin,
        plan.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (beside)
            Row(
              children: <Widget>[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _title(),
                        SizedBox(height: plan.afterTitle),
                        Row(
                          children: <Widget>[
                            const Flexible(child: _Turn(1, child: _Note())),
                            const SizedBox(width: 6),
                            button,
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                _Turn(2, child: set),
              ],
            )
          else ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(child: _title()),
                button,
              ],
            ),
            const SizedBox(height: 12),
            Center(child: _Turn(2, child: set)),
          ],
          const SizedBox(height: 14),
          _Turn(
            3,
            child: ActiveWhenVisible(
              child: StageHands(
                model: model,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // From edge to edge of the block, so the row can be seen to go on.
                    Transform.translate(
                      offset: Offset(-plan.margin, 0),
                      child: SizedBox(
                        height: 48,
                        child: OverflowBox(
                          alignment: Alignment.centerLeft,
                          minWidth: plan.block,
                          maxWidth: plan.block,
                          child: StagePills(model: model, side: plan.margin),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    StageSwipe(
                      model: model,
                      width: plan.words,
                      height: plan.wordsHeight,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!beside) ...<Widget>[
            const SizedBox(height: 6),
            const _Turn(4, child: _Note()),
          ],
        ],
      ),
    );
  }
}

/// The turn of a part, for the Tab key and for a screen reader. By their places alone they would mix
/// the phone and the names, because the two overlap or stand side by side.
class _Turn extends StatelessWidget {
  const _Turn(this.place, {required this.child});

  final double place;
  final Widget child;

  @override
  Widget build(BuildContext context) => FocusTraversalOrder(
    order: NumericFocusOrder(place),
    child: Semantics(
      container: true,
      sortKey: OrdinalSortKey(place),
      child: child,
    ),
  );
}

/// Says what the phone is, with the button of the tour behind it.
class _Lede extends StatelessWidget {
  const _Lede({required this.model});

  /// Null without a tour.
  final StageModel? model;

  /// What the button takes from the line.
  static const double button = TourButton.size + 6;

  @override
  Widget build(BuildContext context) {
    final words = Text(ServicesCopy.demoLede, style: _ledeStyle(context));
    final model = this.model;
    return model == null
        ? words
        : Row(
            children: <Widget>[
              Flexible(child: words),
              const SizedBox(width: 6),
              TourButton(model: model),
            ],
          );
  }
}

/// Says that the demos are made for this site, where there is no room for the longer line.
class _Note extends StatelessWidget {
  const _Note();

  @override
  Widget build(BuildContext context) =>
      Text(ServicesCopy.demoNote, style: context.type.small);
}
