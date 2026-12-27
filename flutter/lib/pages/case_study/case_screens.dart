import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/motion.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/pressable.dart';
import '../../widgets/project_icon.dart';
import '../../widgets/screen_shot.dart';

/// Sizes of a project's pictures, frame included. All of them come from the facts of the project,
/// so other pictures, more of them or another shape need no change here.
extension CaseShotSizes on Project {
  double get _ratio => shotSize.$1 / shotSize.$2;

  /// The share of the frame's width that the picture itself takes (see [PhoneBody] and
  /// [PosterShot]).
  double get _share => posters ? 0.95 : 0.936;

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

/// On a wide and tall window the screens in the header are cut by the edge of the block, and one
/// phone stands whole beside the words further down. On every other window the header has all the
/// screens whole, in a row to swipe, and the words below stand alone.
bool showsScreensBeside(SiteLayout layout, Project project) =>
    layout.isWide && layout.height >= 640 && project.screenshots.isNotEmpty;

/// The screen that stands beside idea number [idea]. The first screens belong to the ideas in the
/// same order. With fewer screens than ideas, neighbours share one.
int screenBeside(int idea, {required int screens, required int ideas}) =>
    screens >= ideas
    ? idea
    : (idea * screens ~/ ideas).clamp(0, screens - 1).toInt();

/// The screens in the header of a wide window, [room] of them at most. When not all of them fit,
/// the ones that do not stand beside the words come first, so a visitor sees as many as possible
/// and the same one twice as little as possible.
List<int> screensInHeader({
  required int screens,
  required int ideas,
  required int room,
}) => <int>[
  if (screens > room)
    for (var i = ideas; i < screens; i++) i,
  for (var i = 0; i < screens; i++)
    if (screens <= room || i < ideas) i,
].take(room).toList();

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

/// One phone that shows picture [shown]. A new one swipes in, the way an app opens its next page.
/// With reduced motion it fades in. A click, a tap or Enter asks for the next picture.
class SwipingScreen extends StatelessWidget {
  const SwipingScreen({
    required this.project,
    required this.shown,
    required this.width,
    required this.onNext,
    super.key,
  });

  final Project project;
  final int shown;
  final double width;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    final radius = project.shotRadius(width);
    final count = project.screenshots.length;

    Widget page(int i, Widget child) => reduced
        ? AnimatedOpacity(
            duration: Motion.fast,
            opacity: i == shown ? 1 : 0,
            child: child,
          )
        : AnimatedSlide(
            duration: Motion.slow,
            curve: Motion.standard,
            offset: Offset((i - shown).toDouble(), 0),
            child: child,
          );

    final phone = _Lifted(
      radius: radius,
      child: project.posters
          // A poster has no phone around it, so the whole poster moves.
          ? ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Stack(
                children: <Widget>[
                  for (var i = 0; i < count; i++)
                    page(i, PosterShot(project.screenshots[i], width: width)),
                ],
              ),
            )
          : PhoneBody(
              width: width,
              ratio: project._ratio,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  for (var i = 0; i < count; i++)
                    page(i, ScreenPicture(project.screenshots[i])),
                ],
              ),
            ),
    );

    if (count == 1) {
      return Semantics(
        container: true,
        image: true,
        label: project.shotLabel(shown),
        child: phone,
      );
    }
    return Semantics(
      // On its own, or a screen reader would read the line under the phone as part of the button.
      container: true,
      child: Pressable(
        onPressed: onNext,
        semanticLabel: '${project.shotLabel(shown)}. ${CaseCopy.nextScreen}',
        focusRadius: radius,
        builder: (context, states) => AnimatedScale(
          duration: Motion.fast,
          curve: Motion.standard,
          scale: states.pressed && !reduced ? 0.985 : 1,
          child: phone,
        ),
      ),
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
