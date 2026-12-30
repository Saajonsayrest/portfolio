import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/project_colour.dart';
import '../../design/project_name.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/heading.dart';
import 'rolling_number.dart';
import 'store_icons.dart';
import 'work_phones.dart';

/// The projects of the Work page, each on a full block of its own colour.
///
/// All blocks have the same height and the same arrangement, and they scroll with the page at the
/// page's own speed, so the scroll feels the same from the first block to the last (Sajon,
/// 2026-12-26). What comes alive on them is tied to the scroll: the icons get installed, the name
/// opens and the phones come in. When the page stands still, so do they. Only the number counts to its
/// end by itself, so it is never read half way.
///
/// They stood on Home until 2026-12-30. There the phone of the first screen shows the same apps.
class ProjectBlocks extends StatelessWidget {
  const ProjectBlocks({required this.projects, super.key});

  final List<Project> projects;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      for (final project in projects)
        ProjectBlock(key: ValueKey<String>(project.slug), project: project),
    ],
  );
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
      // All of the block opens the project. The button in it says so to the keyboard and a screen
      // reader, so they do not meet the link twice.
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: () => GoRouter.of(context).go(blockHref(project)),
          child: RepaintBoundary(
            child: plan.beside
                ? _Beside(project: project, plan: plan)
                : _Stacked(project: project, plan: plan),
          ),
        ),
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

  /// The tallest a phone beside the words may be, so a block fits in the window.
  double get tallest => (layout.height * 0.7).clamp(300.0, 560.0).toDouble();

  /// The width words may use, in the middle of the block.
  double get text => math.min(width - pad * 2, SiteLayout.contentMaxWidth);

  /// From the block's edge to the words.
  double get side => (width - text) / 2;

  /// Above the icon, and under the pictures.
  double get top =>
      layout.isShort ? 24 : (layout.isWide ? 56 : (layout.isMedium ? 48 : 32));

  double get icon => layout.isShort ? 48 : (layout.isCompact ? 60 : 72);

  /// Width of the words when they stand beside the phones.
  double get column => text * 0.36;

  /// Between that column and the phones.
  double get gap => text * 0.05;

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
    final room = plan.text - plan.column - plan.gap;
    PhoneGroup groupOf(Project project) =>
        PhoneGroup(project, room: room, height: plan.tallest, most: 3);
    final group = groupOf(project);
    final heights = _wordHeights(
      context,
      plan,
      nameRoom: plan.column,
      room: plan.column,
    );
    final own = heights(project);
    final spare =
        _highestOfAll((p) => heights(p).name) -
        own.name +
        _highestOfAll((p) => heights(p).line) -
        own.line +
        _highestOfAll((p) => heights(p).fact) -
        own.fact;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: plan.side, vertical: plan.top),
      child: Row(
        children: <Widget>[
          Padding(
            padding: EdgeInsets.symmetric(vertical: spare / 2),
            child: SizedBox(
              width: plan.column,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _Name(project: project, plan: plan, room: plan.column),
                  SizedBox(height: short ? 10 : 18),
                  _Line(project: project, plan: plan),
                  SizedBox(height: short ? 14 : 24),
                  _FactAndLink(project: project, plan: plan),
                ],
              ),
            ),
          ),
          SizedBox(width: plan.gap),
          Expanded(
            child: SizedBox(
              height: _highestOfAll((p) => groupOf(p).height),
              child: Center(
                child: WorkPhones(project: project, group: group),
              ),
            ),
          ),
        ],
      ),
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

    // Two columns under the name once both have room for their words.
    final columns = plan.text / plan.scale >= 520;
    final room = columns ? (plan.text - plan.pad) / 2 : plan.text;
    final heights = _wordHeights(
      context,
      plan,
      nameRoom: plan.text,
      room: room,
    );
    final own = heights(project);
    final highestLine = _highestOfAll((p) => heights(p).line);
    final highestFact = _highestOfAll((p) => heights(p).fact);
    // Side by side, the line and the fact hold each other's room. One above the other they do not,
    // and what a short text leaves over goes under the phones, never between two lines.
    final spare =
        _highestOfAll((p) => heights(p).name) -
        own.name +
        (columns ? 0 : highestLine - own.line + highestFact - own.fact);
    final line = ConstrainedBox(
      constraints: BoxConstraints(minHeight: columns ? highestLine : 0),
      child: _Line(project: project, plan: plan),
    );
    final rest = _FactAndLink(
      project: project,
      plan: plan,
      factHeight: columns ? highestFact : 0,
    );

    final phones = plan.width - (compact ? 14 : plan.pad) * 2;
    PhoneGroup groupOf(Project project) => PhoneGroup(
      project,
      room: phones,
      height: 560,
      most: compact ? 2 : 3,
      gap: compact ? 10 : 16,
    );
    final group = groupOf(project);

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
        SizedBox(height: compact ? 28 : 40),
        SizedBox(
          height: _highestOfAll((p) => groupOf(p).height),
          child: Center(
            child: WorkPhones(project: project, group: group),
          ),
        ),
        SizedBox(height: (compact ? 20 : plan.top) + spare),
      ],
    );
  }
}

/// The icons and the name.
class _Name extends StatelessWidget {
  const _Name({required this.project, required this.plan, required this.room});

  final Project project;
  final _Plan plan;
  final double room;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        StoreIcons(
          project: project,
          size: plan.icon,
          room: room,
          gap: plan.layout.isShort ? 10 : (plan.layout.isCompact ? 14 : 18),
        ),
        SizedBox(height: plan.layout.isShort ? 10 : 20),
        Heading(
          level: 2,
          child: ProjectName(
            HomeCopy.cards[project.slug]!.name,
            style: projectNameStyle(plan.layout, context.colors.text),
          ),
        ),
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

String _linkWords(Project project) => blockHref(project).startsWith('/apps/')
    ? HomeCopy.appLink
    : HomeCopy.chapterLink;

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
          child: RollingNumber(card.fact, style: plan.factStyle(context.type)),
        ),
        SizedBox(height: plan.layout.isShort ? 12 : 20),
        GhostButton(
          label: _linkWords(project),
          href: blockHref(project),
          semanticLabel: '${_linkWords(project)}, ${card.name}',
        ),
      ],
    );
  }
}

/// How high the name, the line and the fact of a project are in this window.
({double name, double line, double fact}) Function(Project) _wordHeights(
  BuildContext context,
  _Plan plan, {
  required double nameRoom,
  required double room,
}) {
  final type = context.type;
  final scaler = MediaQuery.textScalerOf(context);
  final nameStyle = projectNameStyle(plan.layout, context.colors.text);
  return (project) {
    final card = HomeCopy.cards[project.slug]!;
    double height(String words, TextStyle style) =>
        _measure(words, style, scaler, plan.lineRoom(room)).height;
    return (
      name: _measure(
        card.name,
        fitName(card.name, nameStyle, scaler, nameRoom),
        scaler,
        nameRoom,
      ).height,
      line: height(card.line, plan.lineStyle(type)),
      fact: height(card.fact, plan.factStyle(type)),
    );
  };
}

/// The largest [measure] of any project, so all blocks keep one height.
double _highestOfAll(double Function(Project) measure) => <Project>[
  ...projects,
  ...classicBlocks,
  familyHome,
].map(measure).reduce(math.max);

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
