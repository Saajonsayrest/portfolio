import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../content/copy.dart';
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
import '../../widgets/active_when_visible.dart';
import '../../widgets/buttons.dart';
import '../../widgets/heading.dart';
import '../../widgets/opening.dart';
import '../../widgets/pinned_steps.dart';
import '../../widgets/stretch_title.dart';
import 'app_reel.dart';
import 'reel_motion.dart';

/// The first screen, as high as the window: the headline, who I am and the two buttons on the left,
/// one large phone on the right. It stays on the window while the page scrolls through the apps on
/// the phone. The whole block takes the colour of the app that is on it, and beside the phone the
/// headline makes room for the name of that app. The top of the page is always the call with his photo
/// and the headline: nothing changes there by itself.
class HeroSection extends StatefulWidget {
  const HeroSection({super.key});

  @override
  State<HeroSection> createState() => _HeroSectionState();
}

class _HeroSectionState extends State<HeroSection>
    with TickerProviderStateMixin {
  // Kept here and not in the phone, so the same app stays on it when the window is resized.
  late final ReelMotion _reel = ReelMotion(vsync: this, count: kReelScreens);

  // They stand at another place in the tree on a phone than on a laptop. With these they move there
  // as they are when the window is resized, so the title does not open a second time.
  final GlobalKey _titleKey = GlobalKey(debugLabel: 'Hero title');
  final GlobalKey _phoneKey = GlobalKey(debugLabel: 'Hero phone');

  /// The page has scrolled so far that the phone is held, and moves it through the apps.
  final ValueNotifier<bool> _held = ValueNotifier<bool>(false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reel.reduced = Motion.reduced(context);
  }

  @override
  void dispose() {
    _held.dispose();
    _reel.dispose();
    super.dispose();
  }

  void _startAt(double at) {
    _held.value = at > 0.05;
    _reel.startAt(at);
  }

  void _follow(double at, double by) {
    _held.value = at > 0.05;
    _reel.follow(at, by);
  }

  @override
  Widget build(BuildContext context) {
    final call = context.colors.heroGround;
    return PinnedSteps(
      // A phone on its side cannot show the words and the phone at once, so there the page just
      // scrolls.
      steps: context.layout.isShort ? 0 : kReelScreens - 1,
      onStart: _startAt,
      onPlace: _follow,
      onRest: _reel.rest,
      child: ValueListenableBuilder<int>(
        valueListenable: _reel.front,
        child: _HeroContent(
          reel: _reel,
          held: _held,
          titleKey: _titleKey,
          phoneKey: _phoneKey,
        ),
        builder: (context, front, child) {
          final app = reelApp(front);
          return GroundBlock(
            color: app == null ? call : projectGroundOf(app.slug),
            duration: const Duration(milliseconds: 460),
            child: child!,
          );
        },
      ),
    );
  }
}

class _HeroContent extends StatelessWidget {
  const _HeroContent({
    required this.reel,
    required this.held,
    required this.titleKey,
    required this.phoneKey,
  });

  final ReelMotion reel;
  final ValueListenable<bool> held;
  final GlobalKey titleKey;
  final GlobalKey phoneKey;

  @override
  Widget build(BuildContext context) {
    final plan = _Plan.of(context);
    // In one column the page scrolls away from the headline before the first app comes. There the
    // card under the phone says which app it is.
    final beside = plan.order != _Order.stacked;
    final headline = StretchTitle(
      key: titleKey,
      lines: plan.lines,
      size: plan.titleSize,
      lineHeight: _Plan.lineHeight,
      opens: true,
    );
    final title = beside
        ? _OnPhone(
            reel: reel,
            alignment: Alignment.bottomLeft,
            call: headline,
            app: (app) => _AppTitle(reel: reel, app: app, size: plan.nameSize),
          )
        : headline;
    final intro = _Intro(reel: beside ? reel : null);
    // A group of its own, so the Tab key goes through the words first and not across to an arrow.
    final phone = FocusTraversalGroup(
      child: ActiveWhenVisible(
        key: phoneKey,
        child: ReelStage(
          motion: reel,
          phoneWidth: plan.phoneWidth,
          side: plan.side,
        ),
      ),
    );
    final caption = ReelCaption(motion: reel, named: !beside);

    final Widget body;
    if (plan.order == _Order.stacked) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: plan.margin),
            child: _GoneWhile(
              held: held,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  title,
                  SizedBox(height: plan.titleGap),
                  intro,
                ],
              ),
            ),
          ),
          SizedBox(height: plan.phoneGap),
          SizedBox(
            width: double.infinity,
            child: Column(
              children: <Widget>[
                phone,
                // It lies over the feet of the phone, and not over the words of the call.
                Transform.translate(
                  offset: const Offset(0, -_Plan.lap),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: plan.margin),
                    child: ConstrainedBox(
                      // As wide as its icons, and wider only for large text.
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.textScalerOf(context)
                            .scale(ReelCaption.width)
                            .clamp(ReelCaption.width, 440),
                      ),
                      child: caption,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      final words = ConstrainedBox(
        // The title starts at the head of the phone, and the caption ends at its feet.
        constraints: BoxConstraints(
          minHeight: plan.order == _Order.lying
              ? 0
              : AppReel.heightFor(plan.phoneWidth),
        ),
        child: Column(
          // Under a title of its own the words stand together at the middle of the phone, or there
          // would be a hole between them.
          mainAxisAlignment: plan.order == _Order.across
              ? MainAxisAlignment.center
              : MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (plan.order != _Order.across) ...<Widget>[
                  title,
                  SizedBox(height: plan.titleGap),
                ],
                intro,
              ],
            ),
            Padding(
              padding: EdgeInsets.only(
                top: plan.order == _Order.across ? 44 : 28,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: ReelCaption.width),
                child: caption,
              ),
            ),
          ],
        ),
      );
      final row = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: plan.column,
            child: FocusTraversalGroup(child: words),
          ),
          Expanded(
            child: Align(alignment: Alignment(plan.shift, 0), child: phone),
          ),
        ],
      );
      body = Padding(
        padding: EdgeInsets.symmetric(horizontal: plan.margin),
        child: plan.order == _Order.across
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  title,
                  SizedBox(height: plan.titleGap),
                  row,
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[row],
              ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(top: plan.top, bottom: plan.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: plan.least),
        child: XrayLabel(entry: Xray.hero, child: body),
      ),
    );
  }
}

/// In one column the feet of the two buttons would look out over the top bar as long as the phone is
/// [held]. So the words go for that time. They are only out of sight: a screen reader and the Tab
/// key still find them.
class _GoneWhile extends StatelessWidget {
  const _GoneWhile({required this.held, required this.child});

  final ValueListenable<bool> held;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: held,
    child: child,
    builder: (context, gone, child) => IgnorePointer(
      ignoring: gone,
      child: AnimatedOpacity(
        opacity: gone ? 0 : 1,
        duration: Motion.reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 240),
        alwaysIncludeSemantics: true,
        child: child,
      ),
    ),
  );
}

/// One place with two uses: [call] stands there while the call is on the phone, and [app] makes what
/// stands there for each of the apps. All of them are laid out from the start and only fade.
class _OnPhone extends StatelessWidget {
  const _OnPhone({
    required this.reel,
    required this.call,
    required this.app,
    this.alignment = Alignment.centerLeft,
  });

  final ReelMotion reel;
  final Widget call;
  final Widget Function(HeroApp app) app;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    // Made here, so a change of the app builds none of them again.
    final children = <Widget>[call, for (final each in heroApps) app(each)];
    return ValueListenableBuilder<int>(
      valueListenable: reel.front,
      builder: (context, front, _) =>
          OneOf(front: front, alignment: alignment, children: children),
    );
  }
}

/// The name of the app that is on the phone, as large as the headline. The letters of the name open
/// when its app comes onto the phone. For a screen reader the headline is still the title of the page
/// here, and the card with the icons says the name.
class _AppTitle extends StatelessWidget {
  const _AppTitle({required this.reel, required this.app, required this.size});

  final ReelMotion reel;
  final HeroApp app;
  final double size;

  @override
  Widget build(BuildContext context) => Heading(
    level: 1,
    label: HomeCopy.headline,
    child: OpensInTurn(
      front: reel.front,
      index: heroApps.indexOf(app) + 1,
      child: StretchTitle(
        lines: <String>[app.name],
        size: size,
        level: 2,
        lineHeight: 1,
      ),
    ),
  );
}

/// Who I am and the two ways on. With a [reel] they become what the app on the phone is and the way
/// to its story.
class _Intro extends StatelessWidget {
  const _Intro({this.reel});

  final ReelMotion? reel;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final type = context.type;
    final motion = reel;
    final who = Text(HomeCopy.lede, style: type.lede);
    const work = GhostButton(label: HomeCopy.secondaryCta, href: '/work/');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: motion == null
              ? who
              : _OnPhone(
                  reel: motion,
                  alignment: Alignment.topLeft,
                  call: who,
                  app: (app) => Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(app.about, style: type.lede),
                      // The card with the icons says it to a screen reader.
                      if (app.proof case final proof?)
                        ExcludeSemantics(
                          child: Text(
                            proof,
                            style: type.lede.copyWith(
                              color: context.colors.text,
                              fontVariations: const <FontVariation>[
                                FontVariation('wght', 650),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        SizedBox(height: layout.isShort ? 16 : (layout.isCompact ? 22 : 28)),
        Wrap(
          // Both on one line on a phone 360 wide too.
          spacing: layout.contentWidth < 330 ? 6 : 12,
          runSpacing: 12,
          children: <Widget>[
            const PrimaryButton(label: HomeCopy.primaryCta, href: contactPath),
            if (motion == null)
              work
            else
              _OnPhone(
                reel: motion,
                call: work,
                app: (app) => GhostButton(
                  label: HomeCopy.chapterLink,
                  semanticLabel: app.link,
                  href: app.href,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// How the parts stand.
enum _Order {
  /// A laptop: the title and the words left, the phone right.
  beside,

  /// A tablet held upright: the title over the whole width, then the words left and the phone right.
  across,

  /// A phone on its side: everything smaller, a whole phone right.
  lying,

  /// A phone: one column.
  stacked,
}

/// Every size of the hero for one window. The block is as high as the window, so nothing else is
/// seen while it is held there, and the title and the phone take their size from its height as well
/// as from its width. In one column it is higher: there the phone and its caption fill what is seen
/// between the two bars. In a very tall window it is lower, and then it is not held.
class _Plan {
  const _Plan._({
    required this.order,
    required this.lines,
    required this.titleSize,
    required this.titleGap,
    required this.margin,
    required this.top,
    required this.bottom,
    required this.phoneWidth,
    required this.side,
    this.nameSize = 0,
    this.least = 0,
    this.column = 0,
    this.shift = 1,
    this.phoneGap = 0,
  });

  factory _Plan.of(BuildContext context) {
    final layout = context.layout;
    final inset = blockInset(layout);
    final content = layout.contentWidth;
    final margin = (layout.width - content) / 2 - inset;
    final largeText = MediaQuery.textScalerOf(context).scale(16) / 16 > 1.3;
    if (layout.isShort && !largeText && content >= 460) {
      return _lying(layout, inset, margin);
    }
    if (content >= 640 && !largeText) {
      return layout.height > layout.width * 0.95
          ? _across(layout, inset, margin)
          : _beside(context, layout, inset, margin);
    }
    return _stacked(layout, inset, margin);
  }

  /// Enough for the tail of a "p" to stay clear of the tall letters of the next line.
  static const double lineHeight = 1.04;

  /// How far the caption lies over a phone that stands above it.
  static const double lap = 12;

  /// The widest phone that is no taller than [room].
  static double _phoneFor(double room) => room / AppReel.heightFor(100) * 100;

  static double _heightOf(List<String> lines, double size, double room) {
    var height = 0.0;
    for (final line in lines) {
      height +=
          lineHeight *
          math.max(size, fitLine(line, room: room, size: size).size);
    }
    return height;
  }

  /// The font size for the name of an app in the room of the headline, which is [room] wide. The name
  /// may grow by [kMostGrowth].
  static double _nameSize(List<String> lines, double size, double room) =>
      math.min(room * 0.21, _heightOf(lines, size, room) / kMostGrowth);

  static _Plan _beside(
    BuildContext context,
    SiteLayout layout,
    double inset,
    double margin,
  ) {
    final content = layout.contentWidth;
    final top = layout.topBarClearance + (layout.isWide ? 12 : 8) - inset;
    const bottom = 36.0;
    final room = layout.height - inset * 2 - top - bottom;
    final phone = math.min(_phoneFor(room), content * 0.35).clamp(200.0, 470.0);
    final side = layout.isWide ? ReelArrow.size + 18 : ReelArrow.size + 10;
    final column = math.min(
      content - phone - side - (layout.isWide ? 80 : 32),
      820.0,
    );

    // The title gets the height that the words and the caption leave.
    final height = AppReel.heightFor(phone);
    const titleGap = 26.0;
    final left =
        height -
        titleGap -
        _introHeight(context, column) -
        28 -
        _shortCaptionHeight;
    // Three lines when they can be large enough to reach the edge, or two in a low window.
    final three = left >= column / 8 * lineHeight * 3;
    final lines = three ? HomeCopy.heroLines : HomeCopy.heroWide;
    var size = column * (three ? 0.18 : 0.112);
    // A smaller size lets a short line grow, so it takes a few steps to find the one that fits.
    for (var i = 0; i < 8; i++) {
      final wanted = _heightOf(lines, size, column);
      if (wanted <= left || size <= 40) {
        break;
      }
      size = math.max(40, (size * left / wanted).floorToDouble());
    }
    return _Plan._(
      order: _Order.beside,
      lines: lines,
      titleSize: size,
      nameSize: _nameSize(lines, size, column),
      titleGap: titleGap,
      margin: margin,
      top: top,
      bottom: bottom,
      // The block fills the window. On a very tall one it ends before the air gets empty.
      least: math.min(room, height * 1.3),
      column: column,
      phoneWidth: phone,
      side: side,
      // On a very wide window the phone does not stand in the far corner.
      shift: 0.6,
    );
  }

  /// The card with the app icons, in the normal text size: with the name on it, and without.
  static const double _captionHeight = 136;
  static const double _shortCaptionHeight = 100;

  static double _introHeight(BuildContext context, double width) {
    final painter = TextPainter(
      text: TextSpan(text: HomeCopy.lede, style: context.type.lede),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: math.min(width, 560));
    final height = painter.height;
    painter.dispose();
    return height + 28 + 52;
  }

  static _Plan _across(SiteLayout layout, double inset, double margin) {
    final content = layout.contentWidth;
    final top = layout.topBarClearance + 14 - inset;
    const bottom = 40.0;
    const titleGap = 30.0;
    final titleSize = content * 0.1;
    final room =
        layout.height - inset * 2 - top - bottom - layout.bottomBarHeight;
    final title = _heightOf(HomeCopy.heroWide, titleSize, content) + titleGap;
    final phone = math
        .min(_phoneFor(room - title), content * 0.44)
        .clamp(230.0, 480.0);
    const side = ReelArrow.size + 10;
    return _Plan._(
      order: _Order.across,
      lines: HomeCopy.heroWide,
      titleSize: titleSize,
      nameSize: _nameSize(HomeCopy.heroWide, titleSize, content),
      titleGap: titleGap,
      margin: margin,
      top: top,
      bottom: bottom + layout.bottomBarHeight,
      least: math.min(room, (title + AppReel.heightFor(phone)) * 1.3),
      column: math.min(content - phone - side - 28, 460),
      phoneWidth: phone,
      side: side,
    );
  }

  static _Plan _lying(SiteLayout layout, double inset, double margin) {
    final content = layout.contentWidth;
    final side = content > 640 ? ReelArrow.size + 10 : ReelArrow.size / 2;
    final top = layout.topBarClearance - inset + 8;
    final phone = _phoneFor(layout.height - top - inset * 2 - 8)
        .clamp(128.0, 220.0);
    final column = math.min(content * 0.62, content - phone - side - 24);
    final titleSize = math.min(column * 0.105, layout.height * 0.16);
    return _Plan._(
      order: _Order.lying,
      lines: HomeCopy.heroWide,
      titleSize: titleSize,
      nameSize: _nameSize(HomeCopy.heroWide, titleSize, column),
      titleGap: 12,
      margin: margin,
      top: top,
      bottom: 24 + layout.bottomBarHeight,
      column: column,
      phoneWidth: phone,
      side: side,
    );
  }

  static _Plan _stacked(SiteLayout layout, double inset, double margin) {
    final content = layout.contentWidth;
    // Three lines and not four, so the apps are in the first screen of a phone too.
    final narrow = content < 480;
    // While it is held, the whole phone and the caption stand between the two bars. In a very low
    // window the top bar lies over its head.
    final top = layout.topBarClearance;
    final foot = (layout.isCompact ? 18.0 : 28.0) + layout.bottomBarHeight;
    final room = layout.height - top - inset - foot - _captionHeight + lap;
    final phone = _phoneFor(room).clamp(190.0, 330.0);
    return _Plan._(
      order: _Order.stacked,
      lines: narrow ? HomeCopy.heroLines : HomeCopy.heroWide,
      titleSize: content * (narrow ? 0.18 : 0.1),
      titleGap: layout.isCompact ? 16 : 24,
      margin: margin,
      top: top + 10 - inset,
      bottom: foot - lap,
      phoneWidth: math.min(phone, content * 0.84),
      side: 0,
      phoneGap: layout.isCompact ? 30 : 44,
    );
  }

  final _Order order;
  final List<String> lines;
  final double titleSize;
  final double titleGap;

  /// Font size of the name of an app in the place of the headline.
  final double nameSize;

  /// From the edge of the block to the words.
  final double margin;
  final double top;
  final double bottom;

  /// The least height between [top] and [bottom].
  final double least;

  /// Width of the words beside the phone.
  final double column;
  final double phoneWidth;

  /// Room for the arrows beside the phone. 0 is without arrows.
  final double side;

  /// Where the phone stands in the room that the words leave: 0 is the middle, 1 the right edge.
  final double shift;

  /// Between the buttons and a phone under them.
  final double phoneGap;
}
