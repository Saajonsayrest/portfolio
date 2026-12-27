import 'package:flutter/material.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/content/site.dart';
import 'package:sajon_portfolio/design/breakpoints.dart';
import 'package:sajon_portfolio/design/project_colour.dart';
import 'package:sajon_portfolio/design/shape.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/design/typography.dart';
import 'package:sajon_portfolio/pages/home/call_screen.dart';
import 'package:sajon_portfolio/widgets/screen_shot.dart';
import 'package:sajon_portfolio/widgets/stretch_title.dart';

/// The picture a link preview shows (WhatsApp, LinkedIn, Slack): 1200 by 630, one round block of
/// colour on paper, like the pages themselves. Only `test/brand_assets_test.dart` draws it. The
/// PNG files it writes live in `web/og/`.
///
/// A preview is often only 400 pixels wide, so there are few words and all of them are large. They
/// are the page's own words. Nothing here is new copy.
class OgCard extends StatelessWidget {
  const OgCard({required this.route, super.key});

  final RouteMeta route;

  static const Size size = Size(1200, 630);

  Project? get _project {
    for (final project in projects) {
      if (project.path == route.path) {
        return project;
      }
    }
    return null;
  }

  /// The colour, the lines of the title and their size for every page that is not Home or a
  /// project.
  static const Map<String, (Color, List<String>, double)> _pages =
      <String, (Color, List<String>, double)>{
        '/work/': (Color(0xFF15314B), <String>['Work'], 350),
        '/services/': (SiteColors.popFill, <String>['Services'], 350),
        '/about/': (SiteColors.popDeep, <String>['About'], 350),
        '/cv/': (Color(0xFFDFECF6), <String>['CV'], 390),
        '/contact/': (SiteColors.popInk, <String>['Start', 'a project'], 196),
      };

  @override
  Widget build(BuildContext context) {
    final project = _project;
    final Color ground;
    final Widget art;
    if (project != null) {
      ground = projectGround(project);
      art = _ProjectArt(project: project);
    } else if (route.path == '/') {
      ground = SiteColors.popFill;
      art = const _HomeArt();
    } else {
      final (colour, lines, titleSize) = _pages[route.path]!;
      ground = colour;
      art = _PageArt(lines: lines, size: titleSize);
    }

    // The same strip of paper and the same corners as a `GroundBlock` at this width. The colour
    // stays flat here: the soft light of a real block makes the file twice as heavy, and WhatsApp
    // drops a picture over 300 KB.
    final layout = SiteLayout.fromWidth(size.width);
    // The Material under it gives the text its default style (no debug underline).
    return Material(
      color: SiteColors.paper,
      child: Container(
        width: size.width,
        height: size.height,
        padding: EdgeInsets.all(blockInset(layout)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Corners.block(layout)),
          child: ColoredBox(
            color: ground,
            child: Theme(
              data: Theme.of(context).copyWith(
                extensions: <ThemeExtension<dynamic>>[SiteColors.on(ground)],
              ),
              child: art,
            ),
          ),
        ),
      ),
    );
  }
}

/// Space between the edge of the block and the words.
const double _pad = 60;

/// His name and the address of the site, at the two ends of one line.
class _Signature extends StatelessWidget {
  const _Signature({this.address = true});

  final bool address;

  @override
  Widget build(BuildContext context) {
    final style = context.type.h3.copyWith(fontSize: 34, height: 1.2);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(site.name, style: style),
        if (address)
          Text(
            site.url.replaceFirst('https://', ''),
            style: style.copyWith(
              fontVariations: const <FontVariation>[FontVariation('wght', 500)],
            ),
          ),
      ],
    );
  }
}

/// The headline, and the photo of Home in a tall round window.
class _HomeArt extends StatelessWidget {
  const _HomeArt();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Positioned(
          right: _pad,
          top: 44,
          bottom: 44,
          width: 300,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(44),
            child: Image.asset(
              CallScreen.portrait,
              fit: BoxFit.cover,
              alignment: const Alignment(0.7, 1),
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
        const Positioned(
          left: _pad,
          top: 44,
          bottom: 44,
          width: 520,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              StretchTitle(
                // HomeCopy.headline in four lines, for this narrow column.
                lines: <String>[
                  'I build',
                  'your app,',
                  'from first call',
                  'to app store.',
                ],
                size: 108,
                // The tail of the "y" would touch the "f" under it in closer lines.
                lineHeight: 1.04,
              ),
              _Signature(),
            ],
          ),
        ),
      ],
    );
  }
}

/// The name of the page over the whole width, as tall as the block allows.
class _PageArt extends StatelessWidget {
  const _PageArt({required this.lines, required this.size});

  final List<String> lines;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(_pad, 48, _pad, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Spacer(),
          StretchTitle(lines: lines, size: size),
          const Spacer(),
          const _Signature(),
        ],
      ),
    );
  }
}

/// The name of the project, what it is, and its real screens cut by the bottom edge of the block.
/// A project without public screens shows its real icon very large.
class _ProjectArt extends StatelessWidget {
  const _ProjectArt({required this.project});

  final Project project;

  /// The name on the card, split so that each line is short.
  static const Map<String, List<String>> _lines = <String, List<String>>{
    'wipray': <String>['WiPray'],
    'we-preach': <String>['We', 'Preach'],
    'classic-tech': <String>['Classic', 'Tech'],
    'smartsikshya': <String>['Smart', 'Sikshya'],
    'luminate': <String>['Luminate'],
    'jeewit-bachan': <String>['Jeewit', 'Bachan'],
    'ncash': <String>['NCash'],
  };

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final lines = _lines[project.slug]!;
    final fact = HomeCopy.cards[project.slug]?.fact;
    return Stack(
      children: <Widget>[
        Positioned.fill(child: _Screens(project: project)),
        Positioned(
          left: _pad,
          top: 48,
          bottom: 48,
          width: 500,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              StretchTitle(
                lines: lines,
                size: switch (lines.length) {
                  1 => 190,
                  2 => 150,
                  _ => 112,
                },
              ),
              const SizedBox(height: 20),
              Text(
                fact ?? project.headline,
                style: type.h3.copyWith(
                  // One line for "In development, not released yet" too.
                  fontSize: 32,
                  height: 1.2,
                ),
              ),
              if (fact != null) ...<Widget>[
                const SizedBox(height: 8),
                _EvenLines(
                  project.headline,
                  width: 500,
                  style: type.lede.copyWith(fontSize: 30, height: 1.25),
                ),
              ],
              const Spacer(),
              const _Signature(address: false),
            ],
          ),
        ),
      ],
    );
  }
}

/// Text whose lines are about equally long, so no word is left alone on the last one.
class _EvenLines extends StatelessWidget {
  const _EvenLines(this.text, {required this.width, required this.style});

  final String text;
  final double width;
  final TextStyle style;

  int _linesAt(double room) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: room);
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    final lines = _linesAt(width);
    var room = width;
    while (room > 100 && _linesAt(room - 4) == lines) {
      room -= 4;
    }
    return SizedBox(
      width: room,
      child: Text(text, style: style),
    );
  }
}

class _Screens extends StatelessWidget {
  const _Screens({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final shots = project.cardShots;
    final ground = projectGround(project);
    if (shots.isEmpty) {
      return Stack(
        children: <Widget>[
          Positioned(
            left: 668,
            top: 94,
            child: _Icon(asset: project.icon!, size: 410, ground: ground),
          ),
        ],
      );
    }
    // Both end left of the round corner, and the edge of the block cuts both at the bottom.
    if (project.posters) {
      return Stack(
        children: <Widget>[
          Positioned(
            left: 838,
            top: 194,
            child: PosterShot(shots[1], width: 290),
          ),
          Positioned(
            left: 584,
            top: 118,
            child: PosterShot(shots[0], width: 290),
          ),
        ],
      );
    }
    final (w, h) = project.shotSize;
    return Stack(
      children: <Widget>[
        Positioned(
          left: 854,
          top: 180,
          child: PhoneShot(shots[1], width: 260, ratio: w / h),
        ),
        Positioned(
          left: 600,
          top: 100,
          child: PhoneShot(shots[0], width: 260, ratio: w / h),
        ),
      ],
    );
  }
}

/// A real app icon with the round corners of a phone's home screen and a soft shadow.
class _Icon extends StatelessWidget {
  const _Icon({required this.asset, required this.size, required this.ground});

  final String asset;
  final double size;
  final Color ground;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(size * 0.24);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: Shadows.lifted(ground),
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: Image.asset(
          asset,
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

/// The icons of the site: his name in white on the dark blue of the site. A browser tab is too small
/// for five letters, so [text] is only the first one there, and [round] cuts round corners.
class NameIcon extends StatelessWidget {
  const NameIcon({
    required this.text,
    required this.share,
    this.round = false,
    super.key,
  });

  final String text;

  /// How much of the width the letters take. The maskable icons need air around them, because a
  /// phone may crop their edge.
  final double share;
  final bool round;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final edge = box.maxWidth;
      return ClipRRect(
        borderRadius: BorderRadius.circular(round ? edge * 0.26 : 0),
        child: ColoredBox(
          color: SiteColors.popInk,
          child: Center(
            child: SizedBox(
              width: edge * share,
              height: edge * 0.8,
              child: FittedBox(
                child: Text(
                  text,
                  style: displayStyle(
                    size: 100,
                    stretch: text.length == 1 ? 120 : 84,
                    weight: 860,
                    color: const Color(0xFFFFFFFF),
                  ).copyWith(decoration: TextDecoration.none),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
