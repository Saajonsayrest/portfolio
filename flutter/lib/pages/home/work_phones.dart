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

/// Up to three phones behind one another, reaching past the bottom of the block, which cuts them.
///
/// Every project uses this same arrangement at the same size, so the blocks read as one family and
/// only the colour and the pictures change. The front phone is the largest and stands at the right,
/// so the start of every screen behind it can still be read.
@immutable
class PhoneGroup {
  const PhoneGroup._(this.width, this.height, this.phones);

  factory PhoneGroup(
    Project project, {
    required double room,
    required double height,
    required int most,
    required double spread,
  }) {
    final shots = pictures(project);
    final count = math.min(most, shots.length);
    if (count == 0) {
      return PhoneGroup._(0, height, const <PhoneSpot>[]);
    }
    final shape = _tall(project, 1);
    final front = <double>[
      room / (count == 1 ? 1 : spread),
      // At least the lower edge of the phone stays outside the block.
      height * 1.18 / shape,
      _sharp(project) * 1.2,
    ].reduce(math.min);
    final width = count == 1 ? front : math.min(room, front * spread);
    final free = width - front;
    // A phone that is shorter than the room for it stands lower, never in the air.
    final start = math.max(0.0, height - _tall(project, front) * 0.94);
    return PhoneGroup._(width, height, <PhoneSpot>[
      if (count == 3)
        PhoneSpot(
          shots[2],
          left: 0,
          top: start + front * 0.34,
          width: front * 0.72,
        ),
      if (count >= 2)
        PhoneSpot(
          shots[1],
          left: count == 3 ? free * 0.44 : 0,
          top: start + front * 0.17,
          width: front * 0.86,
        ),
      PhoneSpot(shots[0], left: free, top: start, width: front),
    ]);
  }

  final double width;

  /// The part of the phones that can be seen.
  final double height;

  /// The first one is drawn first, so it stands at the back.
  final List<PhoneSpot> phones;

  /// The pictures for a block, the best one first. The covers lead, the other screens follow.
  static List<String> pictures(Project project) =>
      <String>{...project.cardShots, ...project.screenshots}.toList();

  /// Height of one picture of [project], its frame included, when it is [width] wide.
  static double _tall(Project project, double width) => project.posters
      ? width / PosterShot.ratio
      : PhoneBody.heightFor(width, project.shotSize.$1 / project.shotSize.$2);

  /// The widest a picture may be drawn with two of its pixels for one of the page.
  static double _sharp(Project project) =>
      project.shotSize.$1 / 2 / (project.posters ? 0.95 : 0.936);
}

/// Draws a [PhoneGroup]. All of it opens the case study with a click or a tap. The words of the
/// block already hold the same link, so a screen reader and the Tab key do not meet it twice.
///
/// The phones come in and leave with the movement of their project (see [PhoneMove]) and stand still
/// around the middle of the window. They come up a little under the pointer.
class WorkPhones extends StatelessWidget {
  const WorkPhones({required this.project, required this.group, super.key});

  final Project project;
  final PhoneGroup group;

  @override
  Widget build(BuildContext context) {
    final still = Motion.reduced(context);
    final move = PhoneMove.of(project.slug);
    return ExcludeSemantics(
      child: ExcludeFocus(
        child: SiteLink(
          href: project.path,
          minSize: Size.zero,
          builder: (context, states) {
            final up = states.hovered && !states.pressed && !still;
            return SizedBox(
              width: group.width,
              height: group.height,
              child: PhoneStage(
                move: move,
                count: group.phones.length,
                builder: (context, away) => Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    for (final (i, spot) in group.phones.indexed)
                      Positioned(
                        left: spot.left,
                        top: spot.top,
                        child: AnimatedSlide(
                          // The ones in front come up more than the ones behind.
                          offset: Offset(0, up ? -0.012 * (i + 1) : 0),
                          duration: Motion.base,
                          curve: Motion.standard,
                          child: MovingPhone(
                            move: move,
                            away: away[i],
                            fromFront: group.phones.length - 1 - i,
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
    return DecoratedBox(
      decoration: BoxDecoration(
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
