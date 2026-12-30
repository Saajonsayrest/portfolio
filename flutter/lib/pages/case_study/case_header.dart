import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/app_stories.dart';
import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/motion.dart';
import '../../design/project_colour.dart';
import '../../design/project_name.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/heading.dart';
import '../../widgets/icons.dart';
import '../../widgets/responsive.dart';
import '../../widgets/site_link.dart';
import 'case_screens.dart';
import 'case_title.dart';

/// The top of a case study, a block in the project's own colour: the way back, the name, the facts,
/// the store link and every screen whole, each with a line on what is on it.
class CaseHeader extends StatelessWidget {
  const CaseHeader({required this.project, super.key});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final large = MediaQuery.textScalerOf(context).scale(16) / 16 > 1.3;
    final beside = layout.isWide && !large;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Headline(project: project),
        _Action(project: project, gap: 24, withStatus: true),
        const SizedBox(height: 28),
        _FactRows(facts: _factsOf(project, withStatus: false), stacked: large),
      ],
    );
    final screens = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (project.screenshots.isNotEmpty) ...<Widget>[
          XrayLabel(
            entry: Xray.caseScreens,
            child: _Screens(project: project),
          ),
          const SizedBox(height: 20),
        ],
        ScreenNote(project: project),
      ],
    );
    return XrayLabel(
      entry: Xray.caseHeader,
      child: GroundBlock(
        color: projectGround(project),
        child: SiteContainer(
          child: Padding(
            padding: EdgeInsets.only(bottom: layout.isCompact ? 28 : 56),
            child: Builder(
              builder: (context) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(height: layout.topBarClearance),
                  const _BackLink(),
                  SizedBox(height: layout.isCompact ? 8 : 16),
                  Heading(
                    level: 1,
                    child: ProjectName(
                      project.name,
                      style: projectNameStyle(
                        layout,
                        context.colors.text,
                        page: true,
                      ),
                    ),
                  ),
                  SizedBox(height: layout.isCompact ? 20 : 32),
                  if (beside)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(flex: 4, child: words),
                        const SizedBox(width: 48),
                        Expanded(flex: 8, child: screens),
                      ],
                    )
                  else ...<Widget>[
                    words,
                    SizedBox(height: layout.isCompact ? 28 : 40),
                    screens,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Every screen of the project, never cut, with what is on it. Side by side where there is room,
/// and on a phone each with its words beside it.
class _Screens extends StatelessWidget {
  const _Screens({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final count = project.screenshots.length;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 20.0;
        final rows = box.maxWidth < 560;
        final columns = math.min(3, count);
        final width = math.min(
          math.min(280.0, project.widestShot),
          rows
              ? box.maxWidth * 0.46
              : (box.maxWidth - gap * (columns - 1)) / columns,
        );
        Widget words(int i) => Text(
          screenTextOf(project.screenshots[i]) ?? '',
          style: rows ? context.type.small : context.type.body,
        );
        Widget shot(int i) => Semantics(
          container: true,
          image: true,
          label: project.shotLabel(i),
          child: CaseShot(project: project, index: i, width: width),
        );
        if (rows) {
          return Column(
            children: <Widget>[
              for (var i = 0; i < count; i++)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 20),
                  child: Row(
                    children: <Widget>[
                      shot(i),
                      const SizedBox(width: 18),
                      Expanded(child: words(i)),
                    ],
                  ),
                ),
            ],
          );
        }
        return Wrap(
          spacing: gap,
          runSpacing: 28,
          children: <Widget>[
            for (var i = 0; i < count; i++)
              SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    shot(i),
                    const SizedBox(height: 14),
                    words(i),
                  ],
                ),
              ),
          ],
        );
      },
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
    final type = context.type;
    final above =
        stacked || MediaQuery.textScalerOf(context).scale(16) / 16 > 1.3;
    final valueStyle = type.body.copyWith(height: 1.45);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final fact in facts)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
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
