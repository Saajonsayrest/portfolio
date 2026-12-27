import 'dart:math' as math;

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
import '../../widgets/pinned_steps.dart';
import '../../widgets/stretch_title.dart';
import 'app_reel.dart';
import 'reel_motion.dart';

/// The first screen, as high as the window: the headline, who I am and the two buttons on the left,
/// one large phone on the right. It stays on the window while the page scrolls through the apps on
/// the phone, and the whole block takes the colour of the app that is on it. While the page rests,
/// the phone goes on by itself.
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reel.reduced = Motion.reduced(context);
  }

  @override
  void dispose() {
    _reel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final call = context.colors.heroGround;
    return PinnedSteps(
      // A phone on its side cannot show the words and the phone at once, so there the page just
      // scrolls.
      steps: context.layout.isShort ? 0 : kReelScreens - 1,
      onStart: _reel.startAt,
      onStep: _reel.scrolled,
      child: ValueListenableBuilder<int>(
        valueListenable: _reel.front,
        child: _HeroContent(
          reel: _reel,
          titleKey: _titleKey,
          phoneKey: _phoneKey,
        ),
        builder: (context, front, child) {
          final app = reelApp(front);
          return GroundBlock(
            color: app == null ? call : projectGroundOf(app.slug),
            // As long as the screen needs to slide in.
            duration: const Duration(milliseconds: 640),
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
    required this.titleKey,
    required this.phoneKey,
  });

  final ReelMotion reel;
  final GlobalKey titleKey;
  final GlobalKey phoneKey;

  @override
  Widget build(BuildContext context) {
    final plan = _Plan.of(context);
    final title = StretchTitle(
      key: titleKey,
      lines: plan.lines,
      size: plan.titleSize,
      lineHeight: _Plan.lineHeight,
      opens: true,
    );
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
    final caption = ReelCaption(motion: reel);

    final Widget body;
    if (plan.order == _Order.stacked) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: plan.margin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                title,
                SizedBox(height: plan.titleGap),
                const _Intro(),
              ],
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
                      constraints: const BoxConstraints(maxWidth: 440),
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
                const _Intro(),
              ],
            ),
            Padding(
              padding: EdgeInsets.only(
                top: plan.order == _Order.across ? 44 : 28,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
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

/// Who I am and the two ways on.
class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(HomeCopy.lede, style: context.type.lede),
        ),
        SizedBox(height: layout.isShort ? 16 : (layout.isCompact ? 22 : 28)),
        Wrap(
          // Both on one line on a phone 360 wide too.
          spacing: layout.contentWidth < 330 ? 6 : 12,
          runSpacing: 12,
          children: const <Widget>[
            PrimaryButton(label: HomeCopy.primaryCta, href: contactPath),
            GhostButton(label: HomeCopy.secondaryCta, href: '/work/'),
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
        height - titleGap - _introHeight(context, column) - 28 - _captionHeight;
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

  /// The caption with its two rows, in the normal text size.
  static const double _captionHeight = 126;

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
    return _Plan._(
      order: _Order.lying,
      lines: HomeCopy.heroWide,
      titleSize: math.min(column * 0.105, layout.height * 0.16),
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
