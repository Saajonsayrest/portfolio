import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/motion.dart';
import '../../design/project_colour.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/icons.dart';
import '../../widgets/responsive.dart';
import '../../widgets/site_link.dart';
import 'case_rail.dart';
import 'case_screens.dart';
import 'case_title.dart';

/// The top of a case study, a block in the project's own colour: the way back, the name as wide as
/// the page, the facts, the store link and the app's own screens.
class CaseHeader extends StatelessWidget {
  const CaseHeader({required this.project, super.key});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final large = MediaQuery.textScalerOf(context).scale(16) / 16 > 1.3;
    // Two columns are too narrow for very large words.
    final beside = large ? null : _BesideHeader.screenWidth(project, layout);
    final Widget body;
    if (showsScreensBeside(layout, project)) {
      body = _WideHeader(project: project);
    } else if (layout.isWide && project.screenshots.isEmpty) {
      body = _IconHeader(project: project);
    } else if (beside != null) {
      body = _BesideHeader(project: project, width: beside);
    } else {
      body = _StackedHeader(project: project);
    }
    return XrayLabel(
      entry: Xray.caseHeader,
      child: GroundBlock(color: projectGround(project), child: body),
    );
  }
}

/// The way back and the name. The same on every window.
class _Name extends StatelessWidget {
  const _Name({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final lines = nameLines(project.name);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(height: layout.topBarClearance),
        const Align(alignment: Alignment.centerLeft, child: _BackLink()),
        SizedBox(height: layout.isCompact ? 8 : 12),
        CaseTitle(
          lines: lines,
          level: 1,
          // The name fills the width, but leaves the first window room for what is under it.
          maxSize: layout.height * (lines.length == 1 ? 0.26 : 0.17),
        ),
      ],
    );
  }
}

/// A wide window: words on the left, the screens large on the right, cut by the edge.
class _WideHeader extends StatelessWidget {
  const _WideHeader({required this.project});

  final Project project;

  static const double _gap = 28;

  /// The screens stop growing here, so one or two of them do not push the page down.
  static const double _widest = 320;

  /// Two large screens say more than three small ones, so under this width there is one less.
  static const double _narrowest = 230;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final room = caseRoom(layout);
    final wordsWidth = (room * 0.31).clamp(320.0, 400.0).toDouble();
    final picturesWidth = room - wordsWidth - 72;
    final widest = math.min(project.widestShot, _widest);
    // A little less for small pictures, which can not grow to fill the room.
    final narrowest = math.min(_narrowest, widest * 0.9);
    final shots = screensInHeader(
      screens: project.screenshots.length,
      ideas: project.bullets.length,
      room: ((picturesWidth + _gap) ~/ (narrowest + _gap)).clamp(1, 3).toInt(),
    );
    final width = math.min(
      widest,
      (picturesWidth - (shots.length - 1) * _gap) / shots.length,
    );
    return SiteContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Name(project: project),
          const SizedBox(height: 48),
          Stack(
            // The block itself cuts the phones, with its round corners.
            clipBehavior: Clip.none,
            children: <Widget>[
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: project.shotHeight(width) * 0.8,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 48),
                  child: SizedBox(
                    width: wordsWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _Headline(project: project),
                        // Above the facts, so a laptop shows it without scrolling.
                        _Action(project: project, gap: 28),
                        const SizedBox(height: 32),
                        _FactRows(facts: _factsOf(project)),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                width: CutScreens.rowWidth(shots.length, width, _gap),
                child: XrayLabel(
                  entry: Xray.caseScreens,
                  child: Semantics(
                    container: true,
                    image: true,
                    label: '${project.name} screens',
                    child: CutScreens(
                      project: project,
                      indexes: shots,
                      width: width,
                      gap: _gap,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A wide window for a project with no public screens: the headline, the facts and the real icon,
/// very large, in three columns.
class _IconHeader extends StatelessWidget {
  const _IconHeader({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final size = (caseRoom(layout) * 0.24).clamp(264.0, 300.0).toDouble();
    return SiteContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Name(project: project),
          const SizedBox(height: 48),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      project.headline,
                      // Larger than beside a row of phones, because here it carries the block.
                      style: context.type.h3.copyWith(
                        fontSize: fluid(layout.width, 28, 42),
                        height: 1.14,
                        letterSpacing: -0.4,
                      ),
                    ),
                    _Action(project: project, gap: 36),
                  ],
                ),
              ),
              const SizedBox(width: 48),
              Expanded(child: _FactRows(facts: _factsOf(project))),
              const SizedBox(width: 72),
              _IconAndNote(project: project, size: size),
            ],
          ),
          const SizedBox(height: 72),
        ],
      ),
    );
  }
}

/// A tablet or a very flat window, when all screens fit with room for the words on their left: the
/// screens stand whole on the right, where the light of the dark theme is.
class _BesideHeader extends StatelessWidget {
  const _BesideHeader({required this.project, required this.width});

  final Project project;

  /// Outer width of one screen.
  final double width;

  /// The least the words need, and the space between them and the screens.
  static const double _words = 200;
  static const double _between = 40;

  /// Width of one screen, or null when this header does not suit the project or the window.
  static double? screenWidth(Project project, SiteLayout layout) {
    final count = project.screenshots.length;
    if (layout.isCompact || count == 0) {
      return null;
    }
    final full = ScreenRail.frameWidth(project, layout);
    final gaps = (count - 1) * ScreenRail.gapOn(layout);
    final most = (caseRoom(layout) - _words - _between - gaps) / count;
    // They may be a little smaller than in a row of their own, but they stay the main thing.
    return most < full * 0.75 ? null : math.min(full, most);
  }

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final gap = ScreenRail.gapOn(layout);
    final row = CutScreens.rowWidth(project.screenshots.length, width, gap);
    final words = math.min(caseRoom(layout) - row - _between, 480.0);
    final narrow = words < 300;
    return SiteContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Name(project: project),
          const SizedBox(height: 36),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: words,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (narrow) ...<Widget>[
                      CaseIcon(project: project, size: 64),
                      const SizedBox(height: 16),
                      BalancedText(project.headline, style: context.type.h3),
                    ] else
                      _Headline(project: project),
                    _Action(project: project, gap: 24, withStatus: true),
                    const SizedBox(height: 32),
                    _FactRows(
                      facts: _factsOf(project, withStatus: false),
                      stacked: narrow,
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: row,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    XrayLabel(
                      entry: Xray.caseScreens,
                      child: ScreenRow(
                        project: project,
                        width: width,
                        gap: gap,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ScreenNote(project: project),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

/// A phone, and a tablet with many screens or none: the name, one line, one button, and the app
/// right under them. The facts come after the screens. "Not released yet" does not wait that long: it
/// stands where the store button would be.
class _StackedHeader extends StatelessWidget {
  const _StackedHeader({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final compact = context.layout.isCompact;
    final noScreens = project.screenshots.isEmpty;
    final facts = _factsOf(project, withStatus: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SiteContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Name(project: project),
              SizedBox(height: compact ? 20 : 28),
              if (noScreens)
                Text(project.headline, style: context.type.h3)
              else
                _Headline(project: project),
              Align(
                alignment: Alignment.centerLeft,
                child: _Action(project: project, gap: 24, withStatus: true),
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 32 : 40),
        if (noScreens && !compact)
          SiteContainer(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _IconAndNote(project: project, size: 264),
                const SizedBox(width: 48),
                Expanded(child: _FactRows(facts: facts)),
              ],
            ),
          )
        else ...<Widget>[
          if (noScreens)
            SiteContainer(child: _IconAndNote(project: project, size: 176))
          else ...<Widget>[
            XrayLabel(
              entry: Xray.caseScreens,
              child: ScreenRail(project: project),
            ),
            const SizedBox(height: 24),
            SiteContainer(child: ScreenNote(project: project)),
          ],
          SizedBox(height: compact ? 32 : 40),
          SiteContainer(
            child: compact
                ? _FactRows(facts: facts)
                : _FactColumns(facts: facts),
          ),
        ],
        SizedBox(height: compact ? 28 : 48),
      ],
    );
  }
}

/// No public screens: the real icon, very large, and a line that says so.
class _IconAndNote extends StatelessWidget {
  const _IconAndNote({required this.project, required this.size});

  final Project project;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: math.max(size, 264)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CaseIcon(project: project, size: size),
          const SizedBox(height: 24),
          ScreenNote(project: project),
        ],
      ),
    );
  }
}

/// The app icon and the one line that says what the app is.
class _Headline extends StatelessWidget {
  const _Headline({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        CaseIcon(project: project, size: 64),
        const SizedBox(width: 16),
        Expanded(child: BalancedText(project.headline, style: context.type.h3)),
      ],
    );
  }
}

/// The store link as the main button, with [gap] above it. Nothing when there is none, or with
/// [withStatus] the status of an app that is not out yet.
class _Action extends StatelessWidget {
  const _Action({
    required this.project,
    required this.gap,
    this.withStatus = false,
  });

  final Project project;
  final double gap;
  final bool withStatus;

  @override
  Widget build(BuildContext context) {
    final link = project.link;
    final status = project.status;
    final Widget action;
    if (link != null) {
      action = CaseButton(label: link.label, href: link.url);
    } else if (withStatus && status != null) {
      action = Text(
        status,
        style: context.type.button.copyWith(color: context.colors.text),
      );
    } else {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(top: gap),
      child: action,
    );
  }
}

typedef _Fact = ({String label, String value});

/// Context, period, installs and status, only the ones the project has.
List<_Fact> _factsOf(Project project, {bool withStatus = true}) {
  final installs = project.installs;
  final status = project.status;
  return <_Fact>[
    (label: CaseCopy.context, value: project.context),
    (label: CaseCopy.period, value: project.period),
    if (installs != null) (label: CaseCopy.installs, value: installs),
    if (withStatus && status != null) (label: CaseCopy.status, value: status),
  ];
}

/// The facts under each other, the name of the fact on the left. In a narrow column ([stacked]) and
/// with a large text setting the name stands above the fact, because there is no room for two.
class _FactRows extends StatelessWidget {
  const _FactRows({required this.facts, this.stacked = false});

  final List<_Fact> facts;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final above =
        stacked || MediaQuery.textScalerOf(context).scale(16) / 16 > 1.3;
    final valueStyle = type.body.copyWith(height: 1.45);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final fact in facts)
          MergeSemantics(
            child: Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: above
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(fact.label, style: type.small),
                        Text(fact.value, style: valueStyle),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        SizedBox(
                          width: 76,
                          child: Text(fact.label, style: type.small),
                        ),
                        Expanded(
                          child: BalancedText(fact.value, style: valueStyle),
                        ),
                      ],
                    ),
            ),
          ),
      ],
    );
  }
}

/// The facts beside each other under one thin line, for the width of a tablet.
class _FactColumns extends StatelessWidget {
  const _FactColumns({required this.facts});

  final List<_Fact> facts;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.line)),
      ),
      padding: const EdgeInsets.only(top: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final (i, fact) in facts.indexed) ...<Widget>[
            if (i > 0) const SizedBox(width: 32),
            Expanded(
              // The context is a sentence, the others are a word or two.
              flex: i == 0 ? 3 : 2,
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(fact.label, style: type.small),
                    const SizedBox(height: 4),
                    Text(fact.value, style: type.body.copyWith(height: 1.45)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Back to the list of all work, with an arrow that points the way.
class _BackLink extends StatelessWidget {
  const _BackLink();

  @override
  Widget build(BuildContext context) {
    return SiteLink(
      href: '/work/',
      semanticLabel: CaseCopy.back,
      alignment: Alignment.centerLeft,
      focusRadius: 8,
      builder: (context, states) {
        final color = context.colors.text;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AnimatedSlide(
              duration: Motion.fast,
              curve: Motion.standard,
              offset: Offset(
                states.active && !Motion.reduced(context) ? -0.2 : 0,
                0,
              ),
              child: Transform.flip(
                flipX: true,
                child: SiteIcon(
                  SiteIconKind.arrowRight,
                  size: 20,
                  color: color,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              CaseCopy.back,
              style: context.type.button.copyWith(color: color),
            ),
          ],
        );
      },
    );
  }
}
