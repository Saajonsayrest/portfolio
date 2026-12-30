import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/project_icon.dart';
import '../../widgets/screen_shot.dart';

/// Sizes of a project's pictures, frame included. All of them come from the facts of the project,
/// so other pictures, more of them or another shape need no change here.
extension CaseShotSizes on Project {
  double get _ratio => shotSize.$1 / shotSize.$2;

  /// The share of the frame's width that the picture itself takes (see [PhoneBody] and
  /// [PosterShot]).
  double get _share => posters ? 0.976 : 0.936;

  /// Outer height of a frame of [width].
  double shotHeight(double width) => posters
      ? width * _share / PosterShot.ratio + width * (1 - _share)
      : PhoneBody.heightFor(width, _ratio);

  /// Outer width of a frame of [height].
  double shotWidth(double height) => height / shotHeight(1);

  /// Corner radius of a frame of [width].
  double shotRadius(double width) => width * (posters ? 0.11 : 0.15);

  /// The widest a frame may be: the picture has two of its own pixels for each one on the page,
  /// so it is sharp on a sharp screen.
  double get widestShot => shotSize.$1 / 2 / _share;

  /// What a screen reader says for one picture.
  String shotLabel(int index) =>
      '$name, screen ${index + 1} of ${screenshots.length}';
}

/// Width of the words and the pictures on this page. The coloured blocks stand a little inside the
/// window, and what is on the plain page keeps the same left and right edge as what is in them.
double caseRoom(SiteLayout layout) => math.min(
  layout.width - (blockInset(layout) + layout.sidePadding) * 2,
  SiteLayout.contentMaxWidth,
);

/// A soft shadow in the colour of the ground, under a phone or a large app icon.
class _Lifted extends StatelessWidget {
  const _Lifted({required this.radius, required this.child});

  /// Corner radius of [child].
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final on = context.colors.bg;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: Shadows.lifted(on),
      ),
      child: child,
    );
  }
}

/// The app's icon as it looks on a phone: on white, with a soft shadow. Some of the icon files are
/// clear around the mark, and on a coloured ground the mark alone would look lost.
class CaseIcon extends StatelessWidget {
  const CaseIcon({required this.project, required this.size, super.key});

  final Project project;
  final double size;

  @override
  Widget build(BuildContext context) {
    final on = context.colors.bg;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        // The same corner as `ProjectIcon`.
        borderRadius: BorderRadius.circular(size * 0.24),
        boxShadow: size < 100 ? Shadows.soft(on) : Shadows.lifted(on),
      ),
      child: ProjectIcon(project: project, size: size),
    );
  }
}

/// One picture of an app in its frame: a phone, or for a store poster a plain white edge.
class CaseShot extends StatelessWidget {
  const CaseShot({
    required this.project,
    required this.index,
    required this.width,
    super.key,
  });

  final Project project;

  /// Which one of `project.screenshots`.
  final int index;

  /// Outer width of the frame.
  final double width;

  @override
  Widget build(BuildContext context) {
    final asset = project.screenshots[index];
    return _Lifted(
      radius: project.shotRadius(width),
      child: project.posters
          ? PosterShot(asset, width: width)
          : PhoneShot(asset, width: width, ratio: project._ratio),
    );
  }
}

/// Screens side by side that run out of the bottom of their box, so the round edge of the coloured
/// block cuts them. The box gives the height, the pictures keep their exact shape. In a box as
/// tall as a phone the row starts lower, so the cut always looks meant.
class CutScreens extends StatelessWidget {
  const CutScreens({
    required this.project,
    required this.indexes,
    required this.width,
    required this.gap,
    this.step = 0,
    super.key,
  });

  final Project project;
  final List<int> indexes;

  /// Outer width of one frame.
  final double width;
  final double gap;

  /// How much lower each phone stands than the one before it.
  final double step;

  /// The largest share of a phone's height that is seen.
  static const double _mostSeen = 0.88;

  /// Width of the whole row.
  static double rowWidth(int count, double width, double gap) =>
      count * width + (count - 1) * gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final down = math.max(
          0.0,
          box.maxHeight - project.shotHeight(width) * _mostSeen,
        );
        return OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: 0,
          maxWidth: double.infinity,
          minHeight: 0,
          maxHeight: double.infinity,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final (place, index) in indexes.indexed)
                Padding(
                  padding: EdgeInsets.only(
                    left: place == 0 ? 0 : gap,
                    top: down + step * place,
                  ),
                  child: CaseShot(project: project, index: index, width: width),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The line under a project's screens. It says where they come from, and for an app that is not
/// out yet that it is still being built.
class ScreenNote extends StatelessWidget {
  const ScreenNote({required this.project, super.key});

  final Project project;

  @override
  Widget build(BuildContext context) => Text(
    project.screenshots.isEmpty
        ? CaseCopy.noScreens
        : CaseCopy.screenNoteFor(project),
    style: context.type.small,
  );
}
