import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/motion.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../platform/dom.dart';
import '../../showcase/studio_glyph.dart';
import '../../widgets/glass.dart';
import '../../widgets/icons.dart';
import '../../widgets/pressable.dart';
import '../../widgets/project_icon.dart';
import '../../widgets/screen_shot.dart';
import '../../widgets/site_link.dart';
import '../../widgets/text_link.dart';
import 'call_screen.dart';
import 'reel_motion.dart';

/// How many screens the phone shows: the call, then every app of [heroApps].
final int kReelScreens = heroApps.length + 1;

/// The app on screen [index], or null for the call.
HeroApp? reelApp(int index) => index == 0 ? null : heroApps[index - 1];

/// One large phone. The screens inside it change with the scroll of the page and by themselves: a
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
  bool _announced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.motion.awake = TickerMode.valuesOf(context).enabled;
    final portrait = precacheImage(
      const AssetImage(CallScreen.portrait),
      context,
    );
    if (!_announced) {
      _announced = true;
      // The page waits for the picture of the first screen before it fades the app in, so the phone
      // is never empty for a moment. It completes when the picture failed, too.
      portrait.whenComplete(announceFirstScreenReady);
    }
    // Ready before they are shown, so no screen arrives empty.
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

/// Paints the one or two screens that can be seen. They are laid out once.
class _ReelFlow extends FlowDelegate {
  _ReelFlow(this.motion)
    : super(repaint: Listenable.merge(<Listenable>[motion.place, motion.fade]));

  final ReelMotion motion;

  /// How far the old screen goes while the new one covers it, and how dark it gets.
  static const double _follow = 0.28;
  static const double _dim = 0.5;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tight(constraints.biggest);

  @override
  void paintChildren(FlowPaintingContext context) {
    final count = context.childCount;
    final height = context.size.height;
    final place = motion.place.value;
    final under = place.floor();
    final gone = place - under;
    if (gone < 0.9995) {
      context.paintChild(
        under % count,
        transform: Matrix4.translationValues(0, -gone * _follow * height, 0),
        // The screen of a phone is dark behind its picture, so a faded one is a darker one.
        opacity: motion.fade.value * (1 - gone * _dim),
      );
    }
    if (gone > 0.0005) {
      context.paintChild(
        (under + 1) % count,
        transform: Matrix4.translationValues(0, (1 - gone) * height, 0),
        opacity: motion.fade.value,
      );
    }
  }

  @override
  bool shouldRepaint(_ReelFlow oldDelegate) => oldDelegate.motion != motion;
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
                      href: projectBySlug(app.slug)!.path,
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

/// A round arrow button, clear like glass. It gets lighter under the pointer and sinks a little
/// under a finger.
class ReelArrow extends StatelessWidget {
  const ReelArrow({required this.motion, this.up = false, super.key});

  final ReelMotion motion;
  final bool up;

  static const double size = 48;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Color white(double share) => Colors.white.withValues(alpha: share);
    return ReelKeys(
      motion: motion,
      child: _InUse(
        motion: motion,
        child: Pressable(
          onPressed: () => motion.step(up ? -1 : 1),
          semanticLabel: up ? HomeCopy.reelPrevious : HomeCopy.reelNext,
          focusRadius: size / 2,
          builder: (context, states) => AnimatedScale(
            scale: states.pressed && !Motion.reduced(context) ? 0.92 : 1,
            duration: Motion.fast,
            curve: Motion.standard,
            child: CustomPaint(
              painter: ShadowAround(
                radius: Corners.full,
                layers: Shadows.soft(c.bg),
              ),
              child: AnimatedContainer(
                duration: Motion.fast,
                curve: Motion.standard,
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  // Not so clear that an app behind it could hide the arrow.
                  color: c.isDark
                      ? Color.alphaBlend(
                          white(states.active ? 0.3 : 0.16),
                          c.bg.withValues(alpha: 0.72),
                        )
                      : white(states.active ? 1 : 0.82),
                  border: Border.all(color: white(c.isDark ? 0.24 : 0.9)),
                ),
                child: Center(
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
          ),
        ),
      ),
    );
  }
}

/// What is on the phone right now, on a pane of glass: the icon, the name, the fact and the way to
/// the project, with a dot for each screen and the button that stops them.
///
/// It always has the same size, so nothing around it moves when the screen changes.
class ReelCaption extends StatelessWidget {
  const ReelCaption({required this.motion, super.key});

  final ReelMotion motion;

  static const double _icon = 52;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return ReelKeys(
      motion: motion,
      child: _InUse(
        motion: motion,
        child: Glass(
          radius: Corners.tile,
          // It lies on the block, so it is a lighter pane of the same colour.
          tint: context.colors.bg,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 6),
            child: ValueListenableBuilder<int>(
              valueListenable: motion.front,
              builder: (context, front, _) => Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _OneOf(
                          front: front,
                          children: <Widget>[
                            for (var i = 0; i < kReelScreens; i++)
                              _about(context, reelApp(i)),
                          ],
                        ),
                      ),
                      if (motion.canPlay) ...<Widget>[
                        const SizedBox(width: 6),
                        ReelPlayButton(motion: motion),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      CustomPaint(
                        size: Size(_DotsPainter.widthFor(kReelScreens), 8),
                        painter: _DotsPainter(
                          place: motion.place,
                          count: kReelScreens,
                          color: context.colors.text,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _OneOf(
                          front: front - 1,
                          alignment: Alignment.centerRight,
                          children: <Widget>[
                            for (final app in heroApps)
                              TextLink(
                                label: app.link,
                                href: projectBySlug(app.slug)!.path,
                                arrow: true,
                                style: type.button,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _about(BuildContext context, HeroApp? app) {
    final type = context.type;
    final c = context.colors;
    return Row(
      children: <Widget>[
        if (app == null)
          DecoratedBox(
            decoration: BoxDecoration(
              color: quietFill(c),
              borderRadius: BorderRadius.circular(_icon * 0.24),
            ),
            child: SizedBox.square(
              dimension: _icon,
              child: Center(
                child: SiteIcon(SiteIconKind.work, size: 26, color: c.text),
              ),
            ),
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_icon * 0.24),
              boxShadow: Shadows.soft(c.bg),
            ),
            child: ProjectIcon(project: projectBySlug(app.slug)!, size: _icon),
          ),
        const SizedBox(width: 14),
        Expanded(
          child: Semantics(
            // Read out when the visitor moves the screens, and not when they go on by themselves.
            liveRegion: motion.byHand,
            container: true,
            label: app?.label ?? '${HomeCopy.reelTitle}. ${HomeCopy.reelHint}',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(app?.name ?? HomeCopy.reelTitle, style: type.h3),
                Text(app?.fact ?? HomeCopy.reelHint, style: type.small),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Stops the screens, and lets them go on again. A mouse on it or the keyboard focus does not count
/// as using the phone, or the screens would not start while the hand is still there.
class ReelPlayButton extends StatelessWidget {
  const ReelPlayButton({required this.motion, super.key});

  final ReelMotion motion;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: motion.plays,
    builder: (context, plays, _) => Semantics(
      container: true,
      child: Pressable(
        onPressed: motion.togglePlay,
        semanticLabel: plays ? HomeCopy.reelPause : HomeCopy.reelPlay,
        focusRadius: 18,
        builder: (context, states) {
          final c = context.colors;
          return PressMotion(
            states: states,
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: quietFill(c, active: states.active),
                shape: BoxShape.circle,
              ),
              child: StudioGlyph(
                plays ? GlyphKind.pause : GlyphKind.play,
                color: c.text,
                size: 17,
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// Tells the reel that the mouse or the keyboard focus is on [child], so the screens wait.
class _InUse extends StatefulWidget {
  const _InUse({required this.motion, required this.child});

  final ReelMotion motion;
  final Widget child;

  @override
  State<_InUse> createState() => _InUseState();
}

class _InUseState extends State<_InUse> {
  bool _over = false;
  bool _focused = false;

  void _tell() => widget.motion.use(this, on: _over || _focused);

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onFocusChange: (focused) {
      _focused = focused;
      _tell();
    },
    child: MouseRegion(
      opaque: false,
      onEnter: (_) {
        _over = true;
        _tell();
      },
      onExit: (_) {
        _over = false;
        _tell();
      },
      child: widget.child,
    ),
  );
}

/// A dot for each screen. The one of the screen that is shown is long, and it hands its length to
/// the next while the screens move.
class _DotsPainter extends CustomPainter {
  _DotsPainter({required this.place, required this.count, required this.color})
    : super(repaint: place);

  final Animation<double> place;
  final int count;
  final Color color;

  static const double _dot = 7;
  static const double _long = 20;
  static const double _gap = 6;

  static double widthFor(int count) =>
      count * (_dot + _gap) - _gap + _long - _dot;

  @override
  void paint(Canvas canvas, Size size) {
    final now = place.value % count;
    var x = 0.0;
    for (var i = 0; i < count; i++) {
      final far = (now - i).abs();
      final near = math.max(0.0, 1 - math.min(far, count - far));
      final width = _dot + (_long - _dot) * near;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, (size.height - _dot) / 2, width, _dot),
          const Radius.circular(_dot / 2),
        ),
        Paint()..color = color.withValues(alpha: 0.32 + 0.68 * near),
      );
      x += width + _gap;
    }
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) =>
      oldDelegate.place != place ||
      oldDelegate.count != count ||
      oldDelegate.color != color;
}

/// Shows child [front] and keeps the room of the tallest one. None of them while [front] is not one
/// of them.
class _OneOf extends StatelessWidget {
  const _OneOf({
    required this.front,
    required this.children,
    this.alignment = Alignment.centerLeft,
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
