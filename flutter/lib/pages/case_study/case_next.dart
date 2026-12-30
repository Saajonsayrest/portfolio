import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../content/routes.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/motion.dart';
import '../../design/project_colour.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/icons.dart';
import '../../widgets/pressable.dart';
import '../../widgets/responsive.dart';
import '../../widgets/site_link.dart';
import 'case_screens.dart';
import 'case_title.dart';

/// "Need something like this?" in the project's own colour, with the button that opens the brief
/// with the right kind of work already chosen.
class CaseNeed extends StatelessWidget {
  const CaseNeed({required this.project, super.key});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    return XrayLabel(
      entry: Xray.caseNeed,
      child: GroundBlock(
        color: projectGround(project),
        child: SiteContainer(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: layout.isCompact ? 48 : 80),
            child: _NeedWords(project: project),
          ),
        ),
      ),
    );
  }
}

class _NeedWords extends StatelessWidget {
  const _NeedWords({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final line = CaseCopy.needLines[project.slug];
    final button = CaseButton(
      label: CaseCopy.needButton,
      href: '$contactPath?type=${project.briefType}',
    );
    final words = line == null
        ? const SizedBox.shrink()
        : ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: BalancedText(line, style: context.type.lede),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        CaseTitle(
          lines: layout.isWide
              ? const <String>[CaseCopy.needTitle]
              : nameLines(CaseCopy.needTitle),
          level: 2,
          maxSize: layout.isShort ? 72 : 120,
          stretch: 100,
          // The tail of the "g" stays clear of the line under it.
          lineHeight: 1.06,
        ),
        SizedBox(height: layout.isCompact ? 20 : 32),
        if (layout.isWide)
          Row(
            children: <Widget>[
              Expanded(
                child: Align(alignment: Alignment.centerLeft, child: words),
              ),
              const SizedBox(width: 48),
              button,
            ],
          )
        else ...<Widget>[
          words,
          const SizedBox(height: 28),
          Align(alignment: Alignment.centerLeft, child: button),
        ],
      ],
    );
  }
}

/// The project after this one, large and in its own colour, and the one before it in a slim block.
/// The order is the order of `projects`, round and round, so a visitor can go through all six.
class CaseNeighbours extends StatelessWidget {
  const CaseNeighbours({required this.project, super.key});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final index = projects.indexOf(project);
    final count = projects.length;
    return XrayLabel(
      entry: Xray.caseNeighbours,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Next(project: projects[(index + 1) % count].boards),
          _Previous(project: projects[(index - 1 + count) % count].boards),
        ],
      ),
    );
  }
}

/// An app that is not out yet says so here too.
String _linkLabel(String label, Project project) {
  final status = project.status;
  return '$label, ${project.name}. ${project.headline}.'
      '${status == null ? '' : ' $status.'}';
}

/// The link stands this far inside its block, so its focus ring is whole.
const double _ringRoom = 10;

class _Next extends StatelessWidget {
  const _Next({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    return GroundBlock(
      color: projectGround(project),
      topGap: false,
      child: Padding(
        padding: const EdgeInsets.all(_ringRoom),
        child: SiteLink(
          href: project.path,
          semanticLabel: _linkLabel(CaseCopy.next, project),
          focusRadius: Corners.block(layout) - _ringRoom - 4,
          builder: (context, states) => SizedBox(
            width: double.infinity,
            child: Center(
              heightFactor: 1,
              child: SizedBox(
                width: caseRoom(layout),
                child: layout.isWide
                    ? _wide(context, states)
                    : _narrow(context, states),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _words(BuildContext context, PressStates states) {
    final layout = context.layout;
    final type = context.type;
    final lines = nameLines(project.name);
    final status = project.status;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(CaseCopy.next, style: type.label),
        SizedBox(height: layout.isCompact ? 12 : 16),
        CaseTitle(
          lines: lines,
          level: 2,
          maxSize: layout.isShort ? 88 : (lines.length == 1 ? 168 : 112),
        ),
        SizedBox(height: layout.isCompact ? 14 : 20),
        Row(
          children: <Widget>[
            Flexible(child: Text(project.headline, style: type.lede)),
            const SizedBox(width: 12),
            AnimatedSlide(
              duration: Motion.fast,
              curve: Motion.standard,
              offset: Offset(
                states.active && !Motion.reduced(context) ? 0.25 : 0,
                0,
              ),
              child: SiteIcon(
                SiteIconKind.arrowRight,
                size: 24,
                color: context.colors.text,
              ),
            ),
          ],
        ),
        if (status != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(status, style: type.small),
        ],
      ],
    );
  }

  Widget _wide(BuildContext context, PressStates states) {
    final room = caseRoom(context.layout);
    final width = math.min(project.widestShot, room * 0.19);
    const gap = 24.0;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(0, 64, room * 0.44, 72),
          child: _words(context, states),
        ),
        if (project.screenshots.isEmpty)
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            child: Center(
              child: _Lift(
                states: states,
                child: CaseIcon(
                  project: project,
                  size: math.min(240, room * 0.2),
                ),
              ),
            ),
          )
        else
          Positioned(
            top: 48,
            bottom: 0,
            right: 0,
            width: CutScreens.rowWidth(_leading.length, width, gap),
            child: _Lift(states: states, child: _screens(width, gap, step: 44)),
          ),
      ],
    );
  }

  Widget _narrow(BuildContext context, PressStates states) {
    final layout = context.layout;
    final width = math.min(
      project.widestShot,
      layout.isCompact ? layout.width * 0.4 : 220.0,
    );
    final gap = layout.isCompact ? 16.0 : 24.0;
    // On a tablet the pictures do not fill the row. They stand on the right, where the light of
    // the dark theme is.
    final side = layout.isCompact
        ? Alignment.centerLeft
        : Alignment.centerRight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(height: layout.isCompact ? 30 : 48),
        _words(context, states),
        SizedBox(height: layout.isCompact ? 28 : 36),
        if (project.screenshots.isEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: layout.isCompact ? 30 : 48),
            child: Align(
              alignment: side,
              child: _Lift(
                states: states,
                child: CaseIcon(project: project, size: 128),
              ),
            ),
          )
        else
          Align(
            alignment: side,
            child: SizedBox(
              width: CutScreens.rowWidth(_leading.length, width, gap),
              height: project.shotHeight(width) * 0.62,
              child: _Lift(
                states: states,
                child: _screens(width, gap, step: 0),
              ),
            ),
          ),
      ],
    );
  }

  /// The two screens that lead the project everywhere on the site, the best one first.
  List<int> get _leading => <int>[
    for (final asset in project.cardShots)
      if (project.screenshots.contains(asset))
        project.screenshots.indexOf(asset),
  ].take(2).toList();

  Widget _screens(double width, double gap, {required double step}) =>
      CutScreens(
        project: project,
        indexes: _leading,
        width: width,
        gap: gap,
        step: step,
      );
}

/// Rises a little under a mouse or with the keyboard focus, and sinks a little when pressed.
class _Lift extends StatelessWidget {
  const _Lift({required this.states, required this.child});

  final PressStates states;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final still = Motion.reduced(context);
    return AnimatedScale(
      duration: Motion.fast,
      curve: Motion.standard,
      scale: states.pressed && !still ? 0.985 : 1,
      child: AnimatedContainer(
        duration: Motion.base,
        curve: Motion.standard,
        transform: Matrix4.translationValues(
          0,
          states.active && !states.pressed && !still ? -10 : 0,
          0,
        ),
        child: child,
      ),
    );
  }
}

class _Previous extends StatelessWidget {
  const _Previous({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    return GroundBlock(
      color: projectGround(project),
      topGap: false,
      child: Padding(
        padding: const EdgeInsets.all(_ringRoom),
        child: SiteLink(
          href: project.path,
          semanticLabel: _linkLabel(CaseCopy.previous, project),
          focusRadius: Corners.block(layout) - _ringRoom - 4,
          builder: (context, states) => SizedBox(
            width: double.infinity,
            child: Center(
              heightFactor: 1,
              child: SizedBox(
                width: caseRoom(layout),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: <Widget>[
                      Transform.flip(
                        flipX: true,
                        child: SiteIcon(
                          SiteIconKind.arrowRight,
                          size: 24,
                          color: context.colors.text,
                        ),
                      ),
                      const SizedBox(width: 16),
                      CaseIcon(project: project, size: 56),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(CaseCopy.previous, style: context.type.label),
                            const SizedBox(height: 2),
                            BalancedText(project.name, style: context.type.h3),
                            if (project.status case final String status)
                              Text(status, style: context.type.small),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
