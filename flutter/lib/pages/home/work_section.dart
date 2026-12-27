import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/project_colour.dart';
import '../../design/shape.dart';
import '../../design/typography.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/buttons.dart';
import '../../widgets/heading.dart';
import '../../widgets/responsive.dart';
import '../../widgets/reveal.dart';
import '../../widgets/stretch_title.dart';
import 'work_phones.dart';

/// The featured projects, each on a full block of its own colour.
///
/// All blocks have the same height and the same arrangement, and they scroll with the page at the
/// page's own speed. Nothing slides, shrinks or drifts on its own, so the scroll feels the same from
/// the first block to the last (Sajon, 2026-12-26).
class WorkSection extends StatelessWidget {
  const WorkSection({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    return XrayLabel(
      entry: Xray.homeWork,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: layout.sectionPadding / 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SiteContainer(
              child: Reveal(
                child: Heading(
                  level: 2,
                  child: Text(HomeCopy.workTitle, style: context.type.h2),
                ),
              ),
            ),
            SizedBox(height: layout.isCompact ? 24 : 40),
            for (final project in featuredProjects)
              ProjectBlock(project: project),
            SizedBox(height: layout.isCompact ? 20 : 32),
            const SiteContainer(
              child: Align(
                alignment: Alignment.centerLeft,
                child: GhostButton(label: HomeCopy.workAll, href: '/work/'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One project on its own ground: icon, name, one line, a fact, the link, and its phones.
class ProjectBlock extends StatelessWidget {
  const ProjectBlock({required this.project, super.key});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final plan = _Plan.of(context);
    return GroundBlock(
      color: projectGround(project),
      topGap: false,
      child: RepaintBoundary(
        child: plan.beside
            ? _Beside(project: project, plan: plan)
            : _Stacked(project: project, plan: plan),
      ),
    );
  }
}

/// The measures all blocks share: the same height, the same edge for the words, the same size and
/// width for the names, the same place for the phones.
@immutable
class _Plan {
  const _Plan._({
    required this.layout,
    required this.scale,
    required this.width,
    required this.pad,
  });

  factory _Plan.of(BuildContext context) {
    final layout = context.layout;
    return _Plan._(
      layout: layout,
      scale: MediaQuery.textScalerOf(context).scale(16) / 16,
      width: layout.width - blockInset(layout) * 2,
      pad: layout.isShort
          ? 28
          : switch (layout.size) {
              SiteSize.compact => 24,
              SiteSize.medium => 36,
              SiteSize.expanded || SiteSize.large => 56,
            },
    );
  }

  final SiteLayout layout;

  /// The visitor's text size, 1 is normal.
  final double scale;

  /// Width of the coloured block.
  final double width;

  /// The least space between the block's edge and what stands on it.
  final double pad;

  /// True: words and phones stand side by side, in a window that is wider than high. False: words
  /// first, then the phones.
  bool get beside =>
      scale <= 1.3 &&
      layout.width > layout.height &&
      (layout.isWide || (layout.isShort && layout.width >= 540));

  /// Height of a block with the words beside the phones: most of the window, so one project fills
  /// it and the next one already shows.
  double get height => layout.isShort
      ? 372
      : (layout.height * 0.8).clamp(620.0, 780.0).toDouble();

  /// The width words may use, in the middle of the block.
  double get text => math.min(width - pad * 2, SiteLayout.contentMaxWidth);

  /// From the block's edge to the words.
  double get side => (width - text) / 2;

  /// Above the icon.
  double get top =>
      layout.isShort ? 32 : (layout.isWide ? 72 : (layout.isMedium ? 56 : 36));

  /// Under the link, when the words stand beside the phones.
  double get bottom => layout.isShort ? 28 : 56;

  double get icon => layout.isShort ? 48 : (layout.isCompact ? 60 : 72);

  /// Width of the words when they stand beside the phones.
  double get column => text * 0.425;

  /// Between that column and the phones.
  double get gap => text * 0.05;

  /// The font size that makes every name as wide as [room], from the short WiPray in its widest
  /// letters to the long SmartSikshya in narrow ones.
  double nameSize(double room) => scale > 1.3
      // Large text is not stretched. The longest name still has to fit in one line.
      ? math.min(room / 5.7, math.min(room / 4.3, 240) / scale)
      : math.min(room / 5.7, 150);

  TextStyle lineStyle(SiteType type) => layout.isShort ? type.body : type.lede;

  TextStyle factStyle(SiteType type) =>
      layout.isShort ? type.h3.copyWith(fontSize: 18) : type.h3;

  /// The widest a line of the description gets.
  double lineRoom(double room) => math.min(520 * scale, room);
}

/// Words and phones side by side, for a window that is wider than high.
class _Beside extends StatelessWidget {
  const _Beside({required this.project, required this.plan});

  final Project project;
  final _Plan plan;

  @override
  Widget build(BuildContext context) {
    final short = plan.layout.isShort;
    final group = PhoneGroup(
      project,
      room: plan.text - plan.column - plan.gap,
      height: plan.height - plan.top,
      most: 3,
      spread: 1.98,
    );
    return Stack(
      children: <Widget>[
        Positioned(
          right: plan.side,
          bottom: 0,
          child: WorkPhones(project: project, group: group),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(plan.side, plan.top, 0, plan.bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: plan.height - plan.top - plan.bottom,
              maxWidth: plan.column,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _Name(project: project, plan: plan, room: plan.column),
                    SizedBox(height: short ? 10 : 20),
                    _Line(project: project, plan: plan),
                  ],
                ),
                Padding(
                  padding: EdgeInsets.only(top: short ? 10 : 20),
                  child: _FactAndLink(project: project, plan: plan),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Words first, then the phones over nearly the whole width.
///
/// The words of every project get the height of the longest ones, so the blocks stay equally high.
class _Stacked extends StatelessWidget {
  const _Stacked({required this.project, required this.plan});

  final Project project;
  final _Plan plan;

  @override
  Widget build(BuildContext context) {
    final compact = plan.layout.isCompact;
    final type = context.type;
    final scaler = MediaQuery.textScalerOf(context);

    // Two columns under the name once both have room for their words.
    final columns = plan.text / plan.scale >= 520;
    final room = columns ? (plan.text - plan.pad) / 2 : plan.text;
    double highest(String Function(CardCopy) words, TextStyle style) =>
        featuredProjects
            .map(
              (project) => _measure(
                words(HomeCopy.cards[project.slug]!),
                style,
                scaler,
                plan.lineRoom(room),
              ).height,
            )
            .reduce(math.max);

    final line = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: highest((card) => card.line, plan.lineStyle(type)),
      ),
      child: _Line(project: project, plan: plan),
    );
    final rest = _FactAndLink(
      project: project,
      plan: plan,
      factHeight: highest((card) => card.fact, plan.factStyle(type)),
    );

    final phones = plan.width - (compact ? 14 : plan.pad) * 2;
    final group = PhoneGroup(
      project,
      room: phones,
      height: math.min(phones * (compact ? 1.12 : 0.86), 640),
      most: compact ? 2 : 3,
      spread: compact ? 1.5 : 1.8,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(plan.side, plan.top, plan.side, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _Name(project: project, plan: plan, room: plan.text),
              SizedBox(height: compact ? 14 : 24),
              if (columns)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: line),
                    SizedBox(width: plan.pad),
                    Expanded(child: rest),
                  ],
                )
              else ...<Widget>[line, const SizedBox(height: 14), rest],
            ],
          ),
        ),
        SizedBox(height: compact ? 32 : 48),
        Center(
          child: WorkPhones(project: project, group: group),
        ),
      ],
    );
  }
}

/// The icon and the stretched name.
class _Name extends StatelessWidget {
  const _Name({required this.project, required this.plan, required this.room});

  final Project project;
  final _Plan plan;
  final double room;

  @override
  Widget build(BuildContext context) {
    final icon = project.icon;
    final size = plan.nameSize(room);
    Widget name = StretchTitle(
      lines: <String>[HomeCopy.cards[project.slug]!.name],
      size: size,
      level: 2,
    );
    if (plan.scale <= 1.3) {
      // A short name grows a little to fill its line. The box stays the same for every project.
      name = SizedBox(
        height: size * plan.scale,
        child: OverflowBox(
          alignment: Alignment.bottomLeft,
          maxHeight: double.infinity,
          child: name,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          AppIcon(icon, size: plan.icon, ground: projectGround(project)),
          SizedBox(height: plan.layout.isShort ? 14 : 24),
        ],
        name,
      ],
    );
  }
}

/// What the project is, in one sentence. Its lines are about equally long, so no word is left
/// alone on the last one.
class _Line extends StatelessWidget {
  const _Line({required this.project, required this.plan});

  final Project project;
  final _Plan plan;

  @override
  Widget build(BuildContext context) {
    final style = plan.lineStyle(context.type);
    final words = HomeCopy.cards[project.slug]!.line;
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, box) => Align(
        alignment: Alignment.topLeft,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: _evenWidth(
              words,
              style,
              scaler,
              plan.lineRoom(box.maxWidth),
            ),
          ),
          child: Text(words, style: style),
        ),
      ),
    );
  }

  /// The narrowest width that needs no more lines than [room] does.
  static double _evenWidth(
    String words,
    TextStyle style,
    TextScaler scaler,
    double room,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: words, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    );
    int lines(double width) {
      painter.layout(maxWidth: width);
      return painter.computeLineMetrics().length;
    }

    final least = lines(room);
    var low = room / 2;
    var high = room;
    if (least > 1) {
      while (high - low > 2) {
        final middle = (low + high) / 2;
        if (lines(middle) > least) {
          low = middle;
        } else {
          high = middle;
        }
      }
    }
    painter.dispose();
    return high.ceilToDouble();
  }
}

/// Installs, brands or status, and the way to the case study.
class _FactAndLink extends StatelessWidget {
  const _FactAndLink({
    required this.project,
    required this.plan,
    this.factHeight = 0,
  });

  final Project project;
  final _Plan plan;

  /// The height the longest fact of all projects needs.
  final double factHeight;

  @override
  Widget build(BuildContext context) {
    final card = HomeCopy.cards[project.slug]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: factHeight),
          child: Text(card.fact, style: plan.factStyle(context.type)),
        ),
        SizedBox(height: plan.layout.isShort ? 12 : 20),
        GhostButton(
          label: HomeCopy.chapterLink,
          href: project.path,
          semanticLabel: '${HomeCopy.chapterLink}, ${card.name}',
        ),
      ],
    );
  }
}

Size _measure(String words, TextStyle style, TextScaler scaler, double room) {
  final painter = TextPainter(
    text: TextSpan(text: words, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout(maxWidth: room);
  final size = painter.size;
  painter.dispose();
  return size;
}
