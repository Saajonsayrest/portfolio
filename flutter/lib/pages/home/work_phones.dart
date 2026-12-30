import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/profile.dart';
import '../../design/motion.dart';
import '../../design/project_colour.dart';
import '../../design/shape.dart';
import '../../widgets/screen_shot.dart';
import '../../widgets/site_link.dart';
import 'phone_moves.dart';

/// One phone (or store poster) of a [PhoneGroup] and where it stands.
@immutable
class PhoneSpot {
  const PhoneSpot(
    this.asset, {
    required this.width,
    required this.left,
    required this.top,
  });

  final String asset;
  final double left;
  final double top;
  final double width;
}

/// Up to three phones side by side, all whole. Every project uses this same arrangement at the same
/// size, so the blocks read as one family and only the colour and the pictures change. The best
/// screen comes first. Nothing overlaps and nothing is cut (Sajon, 2026-12-30).
@immutable
class PhoneGroup {
  const PhoneGroup._(this.width, this.height, this.phones);

  factory PhoneGroup(
    Project project, {
    required double room,
    required double height,
    required int most,
    double gap = 16,
  }) {
    final shots = pictures(project);
    final count = math.min(most, shots.length);
    if (count == 0) {
      return PhoneGroup._(0, 0, const <PhoneSpot>[]);
    }
    final width = <double>[
      (room - gap * (count - 1)) / count,
      height / _tall(project, 1),
      _sharp(project),
    ].reduce(math.min);
    return PhoneGroup._(
      count * width + gap * (count - 1),
      _tall(project, width),
      <PhoneSpot>[
        for (var i = 0; i < count; i++)
          PhoneSpot(shots[i], left: i * (width + gap), top: 0, width: width),
      ],
    );
  }

  final double width;

  /// The height of one phone.
  final double height;

  /// From left to right, the best screen first.
  final List<PhoneSpot> phones;

  /// The pictures for a block, the best one first. The covers lead, the other screens follow.
  static List<String> pictures(Project project) => project.posterShots.isEmpty
      ? <String>{...project.cardShots, ...project.screenshots}.toList()
      : project.posterShots;

  static bool _boards(Project project) =>
      project.posters || project.posterShots.isNotEmpty;

  /// Height of one picture of [project], its frame included, when it is [width] wide.
  static double _tall(Project project, double width) => _boards(project)
      ? width / PosterShot.ratio
      : PhoneBody.heightFor(width, project.shotSize.$1 / project.shotSize.$2);

  /// The widest a picture may be drawn with two of its pixels for one of the page.
  static double _sharp(Project project) => project.posterShots.isNotEmpty
      ? 900 / 2 / 0.976
      : project.shotSize.$1 / 2 / (project.posters ? 0.975 : 0.936);
}

/// Draws a [PhoneGroup]. All of it opens the case study with a click or a tap. The words of the
/// block already hold the same link, so a screen reader and the Tab key do not meet it twice.
///
/// The phones come in and leave with the one movement of the page (see [phonePlace]), tied to the
/// scroll, and stand still around the middle of the window. They come up a little under the pointer.
class WorkPhones extends StatelessWidget {
  const WorkPhones({required this.project, required this.group, super.key});

  final Project project;
  final PhoneGroup group;

  @override
  Widget build(BuildContext context) {
    final still = Motion.reduced(context);
    return ExcludeSemantics(
      child: ExcludeFocus(
        child: SiteLink(
          href: blockHref(project),
          minSize: Size.zero,
          builder: (context, states) {
            final up = states.hovered && !states.pressed && !still;
            return SizedBox(
              width: group.width,
              height: group.height,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  for (final (i, spot) in group.phones.indexed)
                    Positioned(
                      left: spot.left,
                      top: spot.top,
                      child: AnimatedSlide(
                        // Each one comes up a little more than the one before it.
                        offset: Offset(0, up ? -0.012 * (i + 1) : 0),
                        duration: Motion.base,
                        curve: Motion.standard,
                        child: MovingPhone(
                          fromFront: i,
                          top: spot.top,
                          room: group.height,
                          child: WorkPhone(
                            spot.asset,
                            project: project,
                            width: spot.width,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// One real screen of [project] in its phone, or one of its store posters, with a soft shadow in
/// the colour it stands on.
class WorkPhone extends StatelessWidget {
  const WorkPhone(
    this.asset, {
    required this.project,
    required this.width,
    super.key,
  });

  final String asset;
  final Project project;
  final double width;

  @override
  Widget build(BuildContext context) {
    final (w, h) = project.shotSize;
    final poster = PhoneGroup._boards(project);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(width * (poster ? 0.11 : 0.15)),
        boxShadow: Shadows.lifted(projectGround(project)),
      ),
      child: poster
          ? PosterShot(asset, width: width)
          : PhoneShot(asset, width: width, ratio: w / h),
    );
  }
}
