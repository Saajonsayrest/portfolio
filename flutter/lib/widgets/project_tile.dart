import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../content/copy.dart';
import '../content/profile.dart';
import '../design/breakpoints.dart';
import '../design/ground.dart';
import '../design/motion.dart';
import '../design/project_colour.dart';
import '../design/shape.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import 'balanced_text.dart';
import 'fitted_title.dart';
import 'icons.dart';
import 'pressable.dart';
import 'project_icon.dart';
import 'screen_shot.dart';
import 'site_link.dart';
import 'stretch_title.dart';

/// The one fact of a project that a tile shows: its status when it is not released, else its
/// installs, its listings, or who it was made for. Every word comes from the profile.
String projectFact(Project project) {
  final status = project.status;
  if (status != null) {
    return status;
  }
  final installs = project.installs;
  if (installs != null) {
    // "110,000+ across four listings" becomes "110,000+ installs across four listings".
    return installs.replaceFirst('+', '+ installs');
  }
  return project.link?.label ?? project.context;
}

/// The name in the display face. Shorter than the full name where Home has a shorter one.
String projectTitle(Project project) =>
    HomeCopy.cards[project.slug]?.name ?? project.name;

/// A project as a large tile in the app's own colour: the name, one line, one fact, and one
/// picture made of its real screens, cut by the tile's bottom edge.
///
/// The whole tile is one link to the case study. It lifts under a pointer, its phones rise a
/// little, and it sinks while it is pressed.
///
/// [beside] puts the words to the left of the picture, for a tile that has the whole row. Without
/// it the words stand on top. The tile grows with its words, so larger text never overflows. To
/// give two tiles in a row the same height, ask [heightFor] and pass the larger one as
/// [minHeight]: the picture stays at the bottom.
class ProjectTile extends StatelessWidget {
  const ProjectTile({
    required this.project,
    required this.width,
    this.beside = false,
    this.short = false,
    this.minHeight = 0,
    super.key,
  });

  final Project project;

  /// Outer width. The words and the pictures are sized by it.
  final double width;
  final bool beside;

  /// A low window, a phone on its side. The pictures show less of themselves.
  final bool short;
  final double minHeight;

  /// How tall a tile of this [width] is with the words on top.
  static double heightFor(
    BuildContext context,
    Project project, {
    required double width,
    bool short = false,
  }) {
    final m = _Measures.above(width, short: short);
    return m.pad + _Words.heightFor(context, project, m) + m.under + m.pictures;
  }

  @override
  Widget build(BuildContext context) {
    final radius = math.min(Corners.block(context.layout), 40).toDouble();
    final color = projectGround(project);
    final reduced = Motion.reduced(context);
    final m = beside
        ? _Measures.beside(width, short: short, project: project)
        : _Measures.above(width, short: short);

    return SiteLink(
      href: project.path,
      semanticLabel:
          '${project.name}, ${project.headline}. ${projectFact(project)}. ${WorkCopy.openCaseStudy}',
      minSize: Size.zero,
      focusRadius: radius,
      builder: (context, states) {
        // The ring of the keyboard focus stands still, so a focused tile does too.
        final up = states.hovered && !states.focused && !reduced;
        return AnimatedScale(
          scale: states.pressed && !reduced ? 0.985 : 1,
          duration: Motion.base,
          curve: Motion.standard,
          child: AnimatedContainer(
            duration: Motion.base,
            curve: Motion.standard,
            transform: Matrix4.translationValues(0, up ? -6 : 0, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: up ? Shadows.lifted(color) : Shadows.soft(color),
            ),
            child: Ground(
              color: color,
              borderRadius: BorderRadius.circular(radius),
              child: Stack(
                // The whole width of the tile, not only what the words take.
                fit: StackFit.passthrough,
                children: <Widget>[
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minHeight),
                    child: beside
                        ? _Beside(project: project, measures: m, states: states)
                        : _Above(project: project, measures: m, states: states),
                  ),
                  Positioned(
                    right: width < 480 ? 14 : 24,
                    bottom: width < 480 ? 14 : 24,
                    child: _Arrow(
                      active: states.active || states.pressed,
                      size: width < 480 ? 44 : 52,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Every size inside a tile, from its width.
class _Measures {
  const _Measures({
    required this.width,
    required this.pad,
    required this.room,
    required this.title,
    required this.large,
    required this.pictures,
    this.under = 0,
  });

  factory _Measures.above(double width, {required bool short}) {
    final pad = width < 480 ? 24.0 : (width * 0.068).clamp(28, 44).toDouble();
    return _Measures(
      width: width,
      pad: pad,
      room: width - pad * 2,
      title: (width * 0.155).clamp(44, 88).toDouble(),
      large: width >= 560,
      under: short ? 20 : (width < 480 ? 28 : 40),
      pictures: short ? 150 : (width * 0.62).clamp(248, 400).toDouble(),
    );
  }

  factory _Measures.beside(
    double width, {
    required bool short,
    required Project project,
  }) {
    final pad = short ? 28.0 : (width * 0.045).clamp(28, 60).toDouble();
    final room = width * 0.36;
    var pictures = short ? 264.0 : (width * 0.4).clamp(320, 540).toDouble();
    if (project.screenshots.isNotEmpty) {
      // Small pictures get a lower tile, so there is no empty field over them.
      final one = _Screen.sharpWidth(project);
      pictures = math.min(
        pictures,
        math.max(320, pad * 1.6 + _Screen.heightFor(project, one) * 0.9),
      );
    }
    return _Measures(
      width: width,
      pad: pad,
      room: room,
      title: (width * 0.09).clamp(46, 112).toDouble(),
      large: width >= 900,
      pictures: pictures,
    );
  }

  final double width;
  final double pad;

  /// Width of the words.
  final double room;

  /// Font size of the name on one line.
  final double title;

  /// The larger size for the lines under the name.
  final bool large;

  /// Space between the words and the pictures under them.
  final double under;

  /// How tall the part with the pictures is.
  final double pictures;
}

/// Words on the left, pictures on the right.
class _Beside extends StatelessWidget {
  const _Beside({
    required this.project,
    required this.measures,
    required this.states,
  });

  final Project project;
  final _Measures measures;
  final PressStates states;

  @override
  Widget build(BuildContext context) {
    final m = measures;
    final from = m.pad * 2 + m.room;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: m.pictures),
      child: Stack(
        children: <Widget>[
          // From the bottom up, so the pictures still reach the edge when larger text makes the
          // tile taller.
          Positioned(
            left: from,
            right: 0,
            bottom: 0,
            height: m.pictures,
            child: _Pictures(
              project: project,
              width: m.width - from,
              height: m.pictures,
              pad: m.pad,
              lifted: states.active || states.pressed,
              beside: true,
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(m.pad, m.pad, 0, m.pad),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: m.room,
                maxWidth: m.room,
                minHeight: m.pictures - m.pad * 2,
              ),
              child: _Words(project: project, measures: m),
            ),
          ),
        ],
      ),
    );
  }
}

/// Words on top, pictures under them.
class _Above extends StatelessWidget {
  const _Above({
    required this.project,
    required this.measures,
    required this.states,
  });

  final Project project;
  final _Measures measures;
  final PressStates states;

  @override
  Widget build(BuildContext context) {
    final m = measures;
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(m.pad, m.pad, m.pad, m.under),
          child: _Words(project: project, measures: m),
        ),
        SizedBox(
          height: m.pictures,
          child: _Pictures(
            project: project,
            width: m.width,
            height: m.pictures,
            pad: m.pad,
            lifted: states.active || states.pressed,
          ),
        ),
      ],
    );
  }
}

/// The name, what it is, and one fact. In a taller box the name stays at the top and the two lines
/// go to the bottom.
class _Words extends StatelessWidget {
  const _Words({required this.project, required this.measures});

  final Project project;
  final _Measures measures;

  static const double _narrowest = 64;
  static const double _twoLines = 0.72;
  static const double _lineHeight = 0.96;
  static const double _between = 4;

  static double _gap(_Measures m) => m.large ? 20 : 12;

  static TextStyle _line(BuildContext context, _Measures m) =>
      (m.large ? context.type.lede : context.type.body).copyWith(height: 1.35);

  /// The same height that [build] takes, for two tiles that must be equally tall. Only for a
  /// normal text size: with large text every tile has a row of its own.
  static double heightFor(BuildContext context, Project project, _Measures m) {
    final name = fitTitle(
      projectTitle(project),
      room: m.room,
      size: m.title,
      twoLineSize: m.title * _twoLines,
      narrowest: _narrowest,
    );
    double textHeight(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: _line(context, m)),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: m.room);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    // A short name gets larger letters than it asked for, and then its line is taller too.
    var title = 0.0;
    for (final line in name.lines) {
      final fit = fitLine(line, room: m.room, size: name.size);
      title += (math.max(fit.size, name.size) * _lineHeight).ceilToDouble();
    }
    return title +
        _gap(m) +
        textHeight(project.headline) +
        _between +
        textHeight(projectFact(project));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final line = _line(context, measures);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.only(bottom: _gap(measures)),
          child: FittedTitle(
            projectTitle(project),
            size: measures.title,
            twoLineSize: measures.title * _twoLines,
            level: 2,
            narrowest: _narrowest,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            BalancedText(
              project.headline,
              style: line.copyWith(color: c.text),
              room: measures.room,
            ),
            const SizedBox(height: _between),
            BalancedText(
              projectFact(project),
              style: line.copyWith(color: c.textMuted),
              room: measures.room,
            ),
          ],
        ),
      ],
    );
  }
}

/// The round sign in the corner that the tile opens something. The arrow moves on a little while
/// the tile is hovered, focused or pressed, and the sign turns to the tile's own colour.
class _Arrow extends StatelessWidget {
  const _Arrow({required this.active, required this.size});

  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: Motion.fast,
      curve: Motion.standard,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: active ? c.surface : c.button,
        shape: BoxShape.circle,
        boxShadow: Shadows.lifted(c.bg),
      ),
      child: Center(
        child: AnimatedSlide(
          offset: active && !Motion.reduced(context)
              ? const Offset(0.09, -0.09)
              : Offset.zero,
          duration: Motion.base,
          curve: Motion.standard,
          child: SiteIcon(
            SiteIconKind.arrowUpRight,
            size: size * 0.5,
            strokeWidth: 2.3,
            color: active ? c.text : c.onButton,
          ),
        ),
      ),
    );
  }
}

/// Where one screen stands inside the tile.
class _Place {
  const _Place(this.shot, this.width, this.left, this.top, this.rise);

  /// Which of the project's pictures.
  final int shot;
  final double width;
  final double left;
  final double top;

  /// How far it rises while the tile is hovered, focused or pressed.
  final double rise;
}

/// One picture made of up to three real screens, or the app icon when an app has none in public.
class _Pictures extends StatelessWidget {
  const _Pictures({
    required this.project,
    required this.width,
    required this.height,
    required this.pad,
    required this.lifted,
    this.beside = false,
  });

  final Project project;

  /// Width of the part of the tile that belongs to the pictures, up to its right edge.
  final double width;
  final double height;
  final double pad;
  final bool lifted;
  final bool beside;

  @override
  Widget build(BuildContext context) {
    final up = lifted && !Motion.reduced(context);
    // The ones chosen for a card first, then the rest.
    final shots = <String>{
      ...project.cardShots,
      ...project.screenshots,
    }.toList();
    if (shots.isEmpty) {
      return _Icon(
        project: project,
        size: math.min(width * 0.44, height * 0.68),
        lifted: up,
      );
    }
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        for (final place in _places(shots.length))
          Positioned(
            left: place.left,
            top: place.top,
            child: AnimatedContainer(
              duration: Motion.slow,
              curve: Motion.standard,
              transform: Matrix4.translationValues(0, up ? -place.rise : 0, 0),
              child: _Screen(
                project: project,
                asset: shots[place.shot],
                width: place.width,
              ),
            ),
          ),
      ],
    );
  }

  List<_Place> _places(int count) {
    final sharp = _Screen.sharpWidth(project);
    final gap = (width * 0.032).clamp(12, 24).toDouble();

    // Every picture is cut by the bottom edge. One that would just fit looks like it floats.
    double top(double wanted, double width) =>
        math.max(wanted, height - _Screen.heightFor(project, width) * 0.9);

    if (beside) {
      if (count == 1) {
        final one = math.min(sharp, width * 0.46);
        return <_Place>[
          _Place(0, one, (width - pad - one) / 2, top(pad, one), 14),
        ];
      }
      if (width < 460) {
        // Little room: one whole and large, and a second that runs out of the tile.
        final one = <double>[
          sharp,
          width * 0.58,
          height * 0.75,
        ].reduce(math.min);
        return <_Place>[
          _Place(0, one, 0, top(pad, one), 14),
          _Place(1, one, one + gap, top(pad * 2, one), 9),
        ];
      }
      // Two whole ones, and a third that runs out of the tile on the right.
      final one = math.min(
        sharp,
        count == 2 ? (width - pad - gap) / 2 : width * 0.4,
      );
      // Small pictures do not reach the edge. Then the row stands at the right as a whole.
      final shown = math.min(count, 3);
      final row = one * shown + gap * (shown - 1);
      final left = math.max(0.0, width - pad - row);
      return <_Place>[
        _Place(0, one, left, top(pad, one), 14),
        _Place(1, one, left + one + gap, top(pad * 2, one), 9),
        if (count > 2)
          _Place(2, one, left + (one + gap) * 2, top(pad * 1.4, one), 5),
      ];
    }

    final small = width < 480;
    if (count == 2) {
      final one = math.min(sharp, width * (small ? 0.56 : 0.39));
      final left = small ? pad : (width - one * 2 - gap) / 2;
      return <_Place>[
        _Place(0, one, left, top(0, one), 14),
        _Place(1, one, left + one + gap, top(small ? 36 : 48, one), 9),
      ];
    }
    // The best screen in the middle. The two beside it stand lower and run out at the sides.
    final one = math.min(sharp, width * (small ? 0.56 : 0.39));
    final middle = (width - one) / 2;
    return <_Place>[
      if (count > 2) ...<_Place>[
        _Place(1, one, middle - one - gap, top(small ? 36 : 56, one), 7),
        _Place(2, one, middle + one + gap, top(small ? 36 : 56, one), 7),
      ],
      _Place(0, one, middle, top(0, one), 14),
    ];
  }
}

/// One real screen: a phone, or a store poster for a project whose pictures are posters.
class _Screen extends StatelessWidget {
  const _Screen({
    required this.project,
    required this.asset,
    required this.width,
  });

  final Project project;
  final String asset;
  final double width;

  /// The widest it may be: two pixels of the picture for each pixel here, so it stays sharp on a
  /// double density screen. The rest is the phone's body, or the white edge of a poster.
  static double sharpWidth(Project project) =>
      project.shotSize.$1 / 2 / (project.posters ? 0.95 : 0.936);

  static double heightFor(Project project, double width) {
    final (w, h) = project.shotSize;
    return project.posters
        ? width / PosterShot.ratio
        : PhoneBody.heightFor(width, w / h);
  }

  @override
  Widget build(BuildContext context) {
    final (w, h) = project.shotSize;
    return DecoratedBox(
      decoration: BoxDecoration(
        // The corners of the poster or of the phone's body.
        borderRadius: BorderRadius.circular(
          width * (project.posters ? 0.11 : 0.15),
        ),
        boxShadow: Shadows.lifted(projectGround(project)),
      ),
      child: project.posters
          ? PosterShot(asset, width: width)
          : PhoneShot(asset, width: width, ratio: w / h),
    );
  }
}

/// The real launcher icon, very large. Nothing stands in for a screen that is not public.
class _Icon extends StatelessWidget {
  const _Icon({
    required this.project,
    required this.size,
    required this.lifted,
  });

  final Project project;
  final double size;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedContainer(
        duration: Motion.slow,
        curve: Motion.standard,
        transform: Matrix4.translationValues(0, lifted ? -10 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.24),
          boxShadow: Shadows.lifted(projectGround(project)),
        ),
        child: ProjectIcon(project: project, size: size),
      ),
    );
  }
}
