import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../content/copy.dart';
import '../../design/motion.dart';
import '../../design/project_colour.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../platform/touch.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/glass.dart';
import '../../widgets/glass_drop.dart';
import '../../widgets/glass_pour.dart';
import '../../widgets/icons.dart';
import '../../widgets/opening.dart';
import '../../widgets/pressable.dart';
import '../../widgets/screen_shot.dart';
import '../../widgets/site_link.dart';
import 'call_screen.dart';
import 'reel_motion.dart';

/// How many screens the phone shows: the call, then every app of [heroApps].
final int kReelScreens = heroApps.length + 1;

/// The app on screen [index], or null for the call.
HeroApp? reelApp(int index) => index == 0 ? null : heroApps[index - 1];

/// One large phone. The screens inside it change with the scroll of the page and with the arrows: a
/// call from Sajon first, then real apps. A click on an app opens its project.
///
/// The phone never moves. A new screen comes up from below and covers the old one, like the next
/// short video in a feed.
class AppReel extends StatefulWidget {
  const AppReel({required this.motion, required this.width, super.key});

  final ReelMotion motion;

  /// Outer width of the phone.
  final double width;

  /// Width divided by height of the screen, the shape of nearly every picture in it.
  static const double ratio = 1080 / 2346;

  static double heightFor(double width) => PhoneBody.heightFor(width, ratio);

  @override
  State<AppReel> createState() => _AppReelState();
}

class _AppReelState extends State<AppReel> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ready before they are shown, so no screen arrives empty.
    precacheImage(const AssetImage(CallScreen.portrait), context);
    for (final app in heroApps) {
      precacheImage(AssetImage(app.screen), context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final motion = widget.motion;
    return SelectionContainer.disabled(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.width * 0.15),
          boxShadow: Shadows.lifted(context.colors.bg),
        ),
        child: PhoneBody(
          width: widget.width,
          ratio: AppReel.ratio,
          child: Flow(
            delegate: _ReelFlow(motion),
            children: <Widget>[
              for (var i = 0; i < kReelScreens; i++)
                ReelScreen(index: i, motion: motion),
              IgnorePointer(
                child: CustomPaint(painter: _DuskPainter(motion.place)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Left and right arrow keys for whatever part of the reel has the focus. Up and down scroll the
/// page, and that moves the screens, too.
class ReelKeys extends StatelessWidget {
  const ReelKeys({required this.motion, required this.child, super.key});

  final ReelMotion motion;
  final Widget child;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
          motion.step(-1),
      const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
          motion.step(1),
    },
    child: child,
  );
}

/// Paints the one or two screens that can be seen. They are laid out once. The last child is the dusk
/// that falls on the old screen while the new one covers it.
class _ReelFlow extends FlowDelegate {
  _ReelFlow(this.motion)
    : super(repaint: Listenable.merge(<Listenable>[motion.place, motion.fade]));

  final ReelMotion motion;

  /// How far the old screen goes while the new one covers it.
  static const double _follow = 0.28;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tight(constraints.biggest);

  @override
  void paintChildren(FlowPaintingContext context) {
    final count = context.childCount - 1;
    final height = context.size.height;
    final place = motion.place.value;
    final under = place.floor();
    final gone = place - under;
    // Less than 1 only for a visitor who asked for less motion. A see-through screen costs a layer
    // of its own, so the others never have one.
    final opacity = motion.fade.value;
    if (gone < 0.9995) {
      context.paintChild(
        under % count,
        transform: Matrix4.translationValues(0, -gone * _follow * height, 0),
        opacity: opacity,
      );
    }
    if (gone > 0.0005) {
      context
        ..paintChild(count)
        ..paintChild(
          (under + 1) % count,
          transform: Matrix4.translationValues(0, (1 - gone) * height, 0),
          opacity: opacity,
        );
    }
  }

  @override
  bool shouldRepaint(_ReelFlow oldDelegate) => oldDelegate.motion != motion;
}

/// A dark film over the old screen, darker the more of it is covered.
class _DuskPainter extends CustomPainter {
  _DuskPainter(this.place) : super(repaint: place);

  final Animation<double> place;

  static const double _dark = 0.5;

  @override
  void paint(Canvas canvas, Size size) {
    final gone = place.value - place.value.floorToDouble();
    if (gone > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = Color.fromRGBO(0, 0, 0, gone * _dark),
      );
    }
  }

  @override
  bool shouldRepaint(_DuskPainter oldDelegate) => oldDelegate.place != place;
}

/// One screen of the phone: the live call, or a real screen of an app that opens its project.
class ReelScreen extends StatelessWidget {
  const ReelScreen({required this.index, required this.motion, super.key});

  /// Its number. 0 is the call.
  final int index;
  final ReelMotion motion;

  @override
  Widget build(BuildContext context) {
    final app = reelApp(index);
    return ValueListenableBuilder<int>(
      valueListenable: motion.front,
      builder: (context, front, child) => ExcludeSemantics(
        excluding: front != index,
        child: IgnorePointer(ignoring: front != index, child: child),
      ),
      child: Semantics(
        container: true,
        image: true,
        label: app?.screenLabel ?? HomeCopy.callLabel,
        child: DecoratedBox(
          // Falls on the old screen while this one slides over it.
          decoration: const BoxDecoration(
            boxShadow: <BoxShadow>[
              BoxShadow(color: Color(0x59000000), blurRadius: 26),
            ],
          ),
          child: app == null
              ? const CallScreen()
              // With a pointer only. The same link stands in the caption for the keyboard and for a
              // screen reader.
              : ExcludeFocus(
                  child: ExcludeSemantics(
                    child: SiteLink(
                      href: app.href,
                      builder: (context, states) =>
                          SizedBox.expand(child: ScreenPicture(app.screen)),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// The phone with the two arrows at its right. [side] is the room for them beside the phone. With
/// less than [ReelArrow.size] they lie over its edge, and with nothing there are none: on a phone
/// the thumb scrolls anyway.
class ReelStage extends StatelessWidget {
  const ReelStage({
    required this.motion,
    required this.phoneWidth,
    required this.side,
    super.key,
  });

  final ReelMotion motion;
  final double phoneWidth;
  final double side;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: phoneWidth + side,
    height: AppReel.heightFor(phoneWidth),
    child: Stack(
      alignment: Alignment.centerLeft,
      children: <Widget>[
        AppReel(motion: motion, width: phoneWidth),
        if (side > 0)
          Align(
            alignment: Alignment.centerRight,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: <Widget>[
                ReelArrow(motion: motion, up: true),
                ReelArrow(motion: motion),
              ],
            ),
          ),
      ],
    ),
  );
}

/// A round button of liquid glass: the drop of the site, clear, on whatever colour the block has.
/// It swells under the pointer, its arrow leans the way it goes, and it sinks under a finger.
class ReelArrow extends StatelessWidget {
  const ReelArrow({required this.motion, this.up = false, super.key});

  final ReelMotion motion;
  final bool up;

  static const double size = 52;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final still = Motion.reduced(context);
    return ReelKeys(
      motion: motion,
      child: Pressable(
        onPressed: () => motion.step(up ? -1 : 1),
        semanticLabel: up ? HomeCopy.reelPrevious : HomeCopy.reelNext,
        focusRadius: size / 2,
        builder: (context, states) => AnimatedScale(
          scale: still
              ? 1
              : (states.pressed ? 0.9 : (states.active ? 1.12 : 1)),
          duration: Motion.base,
          curve: Curves.easeOutBack,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: states.active || states.pressed ? 1 : 0),
            duration: still ? Duration.zero : Motion.base,
            curve: Motion.standard,
            builder: (context, lit, arrow) => CustomPaint(
              painter: _Bead(night: c.isDark, lit: lit),
              child: SizedBox.square(
                dimension: size,
                child: Center(
                  child: Transform.translate(
                    offset: Offset(0, still ? 0 : (up ? -3 : 3) * lit),
                    child: arrow,
                  ),
                ),
              ),
            ),
            child: RotatedBox(
              quarterTurns: up ? 3 : 1,
              child: SiteIcon(
                SiteIconKind.arrowRight,
                size: 22,
                strokeWidth: 2.25,
                color: c.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The glass of a [ReelArrow].
class _Bead extends CustomPainter {
  const _Bead({required this.night, required this.lit});

  final bool night;
  final double lit;

  @override
  void paint(Canvas canvas, Size size) => GlassDrop(
    night: night,
    body: Colors.white.withValues(alpha: night ? 0.16 : 0.36),
  ).paint(canvas, Offset.zero & size, lift: 0.7 + 0.3 * lit);

  @override
  bool shouldRepaint(_Bead old) => old.night != night || old.lit != lit;
}

/// The card of glass by the phone: the icons of the real apps to tap, with a frame around the one
/// that is on the phone. Over them stands which app it is.
///
/// It always has the same size, so nothing around it moves when the screen changes.
class ReelCaption extends StatelessWidget {
  const ReelCaption({required this.motion, this.named = true, super.key});

  final ReelMotion motion;

  /// Whether the name, the fact and the way to the project stand on the card. Not on a laptop, where
  /// the big words beside the phone say all that.
  final bool named;

  /// From the edge of the card to the words and to the first and the last icon.
  static const double _edge = 16;

  /// The width at which the icons fill the card from edge to edge.
  static final double width =
      _edge * 2 + heroApps.length * _Apps.cell - (_Apps.cell - _Apps.icon);

  @override
  Widget build(BuildContext context) => ReelKeys(
    motion: motion,
    child: Glass.still(
      // It lies on the block, so it is a lighter pane of the same colour.
      tint: context.colors.bg,
      child: Padding(
        padding: const EdgeInsets.only(top: 13, bottom: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _edge),
              child: ValueListenableBuilder<int>(
                valueListenable: motion.front,
                builder: (context, front, _) => named
                    ? OneOf(
                        front: front,
                        children: <Widget>[
                          for (var i = 0; i < kReelScreens; i++)
                            _about(context, reelApp(i)),
                        ],
                      )
                    : _told(
                        reelApp(front),
                        Text(HomeCopy.reelTitle, style: context.type.button),
                      ),
              ),
            ),
            SizedBox(height: named ? 8 : 4),
            _Apps(motion: motion, edge: _edge),
          ],
        ),
      ),
    ),
  );

  /// What a screen reader hears when another app is on the phone.
  Widget _told(HeroApp? app, Widget child) => Semantics(
    // Only for the arrows and the icons, and not for a scroll.
    liveRegion: motion.byHand,
    container: true,
    label: app?.label ?? '${HomeCopy.reelTitle}. ${HomeCopy.reelHint}',
    excludeSemantics: true,
    child: child,
  );

  Widget _about(BuildContext context, HeroApp? app) {
    final type = context.type;
    final c = context.colors;
    return Row(
      children: <Widget>[
        Expanded(
          child: _told(
            app,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (app == null)
                  Text(HomeCopy.reelTitle, style: type.h3)
                else
                  // In the letters of the big titles, because this is the title of what is shown.
                  OpensInTurn(
                    front: motion.front,
                    index: heroApps.indexOf(app) + 1,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        app.name,
                        maxLines: 1,
                        style: displayStyle(
                          size: 27,
                          stretch: 108,
                          weight: 760,
                          height: 1.12,
                          color: c.text,
                        ),
                      ),
                    ),
                  ),
                Text(app?.fact ?? HomeCopy.reelHint, style: type.small),
              ],
            ),
          ),
        ),
        if (app != null) ...<Widget>[
          const SizedBox(width: 10),
          SiteLink(
            href: app.href,
            semanticLabel: app.link,
            focusRadius: 22,
            builder: (context, states) => PressMotion(
              states: states,
              child: GlassPill(
                lit: states.active,
                drop: GlassDrop.bead(c.button),
                child: SizedBox.square(
                  dimension: 44,
                  child: Center(
                    child: SiteIcon(
                      SiteIconKind.arrowRight,
                      size: 21,
                      strokeWidth: 2.25,
                      color: c.onButton,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The icons of the apps in one row, from [edge] to [edge] of the card. A tap brings the app onto the
/// phone.
class _Apps extends StatelessWidget {
  const _Apps({required this.motion, required this.edge});

  final ReelMotion motion;
  final double edge;

  /// An icon, and the room it has for a finger.
  static const double icon = 42;
  static const double cell = 52;
  static const double _high = 54;

  @override
  Widget build(BuildContext context) {
    final ground = context.colors.bg;
    return LayoutBuilder(
      builder: (context, box) {
        final count = heroApps.length;
        final icon = math.min(_Apps.icon, box.maxWidth / count * 0.8);
        // The first icon stands in line with the words over it, and the last one as far from the
        // other edge. The room around them reaches further out.
        final side = math.max(
          0.0,
          (edge + icon / 2 - box.maxWidth / count / 2) / (1 - 1 / count),
        );
        final cell = (box.maxWidth - side * 2) / count;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
          child: CustomPaint(
            // Over the icons, so the colour under the pointer never hides which app is on the phone.
            foregroundPainter: _FramePainter(
              place: motion.place,
              count: heroApps.length,
              icon: icon,
              color: context.colors.text,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (final (i, app) in heroApps.indexed)
                  Pressable(
                    onPressed: () => motion.show(i + 1),
                    semanticLabel: app.show,
                    minSize: Size(cell, _high),
                    focusRadius: icon * 0.23,
                    builder: (context, states) {
                      final plain = AppIcon(
                        app.icon,
                        size: icon,
                        ground: ground,
                      );
                      // Under a finger the icons stay plain and still (Sajon, 2026-12-30). Only the
                      // frame goes to the one that was tapped.
                      if (isTouchPlatform) {
                        return plain;
                      }
                      return PressMotion(
                        states: states,
                        sink: 0.88,
                        child: AppTip(
                          name: app.name,
                          icon: app.icon,
                          // The colour of the app flows from icon to icon with the pointer.
                          child: GlassPour(
                            colour: projectGroundOf(app.slug),
                            radius: 16,
                            sideways: true,
                            lit: SizedBox(
                              width: cell,
                              height: _high,
                              child: Center(
                                child: DecoratedBox(
                                  position: DecorationPosition.foreground,
                                  decoration: BoxDecoration(
                                    borderRadius: AppIcon.cornersFor(icon),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: plain,
                                ),
                              ),
                            ),
                            child: SizedBox(
                              width: cell,
                              height: _high,
                              child: Center(child: plain),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The frame around the icon of the app that is on the phone. It goes over to the next icon together
/// with the screens. While the call is on the phone there is none.
class _FramePainter extends CustomPainter {
  _FramePainter({
    required this.place,
    required this.count,
    required this.icon,
    required this.color,
  }) : super(repaint: place);

  final Animation<double> place;

  /// How many icons. The ring of screens has one more, the call.
  final int count;
  final double icon;
  final Color color;

  static const double _gap = 3;
  static const double _line = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    final now = place.value % (count + 1);
    // From the call to the first app, and from the last app to the call.
    final seen = now < 1 ? now : math.min(1.0, count + 1 - now);
    if (seen < 0.01) {
      return;
    }
    final at = (now - 1).clamp(0, count - 1);
    final frame = Rect.fromCenter(
      center: Offset(size.width / count * (at + 0.5), size.height / 2),
      width: icon,
      height: icon,
    ).inflate(_gap + _line / 2 + (1 - seen) * 5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(frame, Radius.circular(frame.width * 0.25)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _line
        ..color = color.withValues(alpha: seen),
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.place != place ||
      old.count != count ||
      old.icon != icon ||
      old.color != color;
}

/// Shows child [front] and keeps the room of the tallest one, so a change only fades and nothing is
/// laid out again.
class OneOf extends StatelessWidget {
  const OneOf({
    required this.front,
    required this.children,
    this.alignment = Alignment.centerLeft,
    super.key,
  });

  final int front;
  final List<Widget> children;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: alignment,
    children: <Widget>[
      for (final (i, child) in children.indexed)
        IgnorePointer(
          ignoring: i != front,
          child: ExcludeFocus(
            excluding: i != front,
            child: ExcludeSemantics(
              excluding: i != front,
              child: AnimatedOpacity(
                opacity: i == front ? 1 : 0,
                duration: Motion.base,
                // The old words are gone before the new ones come, so the two are never mixed.
                curve: i == front
                    ? const Interval(0.45, 1, curve: Curves.easeOut)
                    : const Interval(0, 0.45, curve: Curves.easeOut),
                child: child,
              ),
            ),
          ),
        ),
    ],
  );
}
