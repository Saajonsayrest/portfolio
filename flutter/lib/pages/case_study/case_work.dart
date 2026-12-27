import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/motion.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/heading.dart';
import '../../widgets/responsive.dart';
import '../../widgets/stack_chip.dart';
import '../../widgets/sticky_box.dart';
import 'case_screens.dart';

/// What I did on the project, one idea at a time, and what it was built with.
///
/// On a wide and tall window one phone stays beside the words while they scroll, and its screen
/// follows the idea in the middle of the window. Elsewhere the words stand alone, because the
/// header already has every screen whole.
class CaseWork extends StatelessWidget {
  const CaseWork({required this.project, super.key});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: blockInset(layout),
        vertical: layout.sectionPadding * 0.8,
      ),
      child: SiteContainer(
        child: showsScreensBeside(layout, project)
            ? _BesidePhone(project: project)
            : _WordsAlone(project: project),
      ),
    );
  }
}

/// Splits a bullet after its first sentence. That sentence says what was done, and the rest, when
/// there is any, says how.
(String, String?) splitIdea(String bullet) {
  final end = bullet.indexOf('. ');
  return end < 0
      ? (bullet, null)
      : (bullet.substring(0, end + 1), bullet.substring(end + 2));
}

/// Keeps the last two words of a large line together, so no word stands alone on the last line.
/// Long words are left as they are, because a pair of them may not fit on a small phone.
String withoutLoneWord(String text) {
  final last = text.lastIndexOf(' ');
  final before = last < 1 ? -1 : text.lastIndexOf(' ', last - 1);
  return before < 0 || text.length - before > 19
      ? text
      : text.replaceRange(last, last + 1, '\u00A0');
}

/// One idea: its first sentence large, so the page can be read by these lines alone, and the rest
/// under it. A [quiet] idea is not the one being read, and its words step back.
class _Idea extends StatelessWidget {
  const _Idea({required this.bullet, this.quiet = false});

  final String bullet;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final width = MediaQuery.sizeOf(context).width;
    final (statement, rest) = splitIdea(bullet);
    final large = MediaQuery.textScalerOf(context).scale(16) / 16 > 1.3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AnimatedDefaultTextStyle(
          duration: Motion.base,
          style: type.h3.copyWith(
            fontSize: fluid(width, 22, 31),
            height: 1.26,
            letterSpacing: -0.2,
            color: quiet ? c.textFaint : c.text,
            fontVariations: const <FontVariation>[FontVariation('wght', 650)],
          ),
          child: Text(large ? statement : withoutLoneWord(statement)),
        ),
        if (rest != null) ...<Widget>[
          SizedBox(height: fluid(width, 10, 14)),
          Text(
            rest,
            style: type.body.copyWith(
              fontSize: fluid(width, 17, 19),
              height: 1.55,
              color: c.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) =>
      Heading(level: 2, child: Text(CaseCopy.did, style: context.type.h2));
}

/// The widest a column of ideas gets.
const double _wordsWidth = 740;

/// No phone beside the words. On a wide window the title stands in the left column.
class _WordsAlone extends StatelessWidget {
  const _WordsAlone({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final words = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _wordsWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          XrayLabel(
            entry: Xray.caseDid,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final (i, bullet) in project.bullets.indexed)
                  Padding(
                    padding: EdgeInsets.only(
                      top: i == 0 ? 0 : (layout.isCompact ? 36 : 52),
                    ),
                    child: _Idea(bullet: bullet),
                  ),
              ],
            ),
          ),
          SizedBox(height: layout.isCompact ? 48 : 64),
          _BuiltWith(project: project),
        ],
      ),
    );
    if (!layout.isWide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const _Title(),
          SizedBox(height: layout.isCompact ? 28 : 40),
          words,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Expanded(flex: 5, child: _Title()),
        const SizedBox(width: 48),
        Expanded(
          flex: 7,
          child: Padding(
            // The first line of the words stands level with the title.
            padding: const EdgeInsets.only(top: 14),
            child: Align(alignment: Alignment.topLeft, child: words),
          ),
        ),
      ],
    );
  }
}

/// The words on the right and one phone on the left, which stays in the window.
class _BesidePhone extends StatefulWidget {
  const _BesidePhone({required this.project});

  final Project project;

  @override
  State<_BesidePhone> createState() => _BesidePhoneState();
}

class _BesidePhoneState extends State<_BesidePhone> {
  late final List<GlobalKey> _keys = <GlobalKey>[
    for (final _ in widget.project.bullets) GlobalKey(),
  ];

  /// The idea being read.
  final ValueNotifier<int> _reading = ValueNotifier<int>(0);

  /// The screen on the phone. It follows [_reading], and a click on the phone moves it on.
  final ValueNotifier<int> _shown = ValueNotifier<int>(0);
  ScrollPosition? _position;
  bool _waiting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context)?.position;
    if (next != _position) {
      _position?.removeListener(_onScroll);
      _position = next;
      _position?.addListener(_onScroll);
    }
    _onScroll();
  }

  @override
  void dispose() {
    _position?.removeListener(_onScroll);
    _reading.dispose();
    _shown.dispose();
    super.dispose();
  }

  /// A scroll listener runs before the page is laid out again, so the ideas are measured after
  /// this frame, where they really are.
  void _onScroll() {
    if (_waiting) {
      return;
    }
    _waiting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _waiting = false;
      _update();
    });
  }

  /// The idea whose middle is nearest the middle of the window is the one being read.
  void _update() {
    if (!mounted) {
      return;
    }
    final anchor = MediaQuery.sizeOf(context).height / 2;
    var best = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < _keys.length; i++) {
      final box = _keys[i].currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) {
        continue;
      }
      final middle = box.localToGlobal(Offset(0, box.size.height / 2)).dy;
      final distance = (middle - anchor).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    if (best != _reading.value) {
      _reading.value = best;
      _shown.value = screenBeside(
        best,
        screens: widget.project.screenshots.length,
        ideas: widget.project.bullets.length,
      );
    }
  }

  void _nextScreen() =>
      _shown.value = (_shown.value + 1) % widget.project.screenshots.length;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final project = widget.project;
    final room = caseRoom(layout);

    const noteHeight = 56.0;
    final top = layout.topBarClearance + 16;
    final phoneWidth = math.min(
      math.min(project.widestShot, room * 0.29),
      project.shotWidth(layout.height - top - noteHeight - 16),
    );
    final between = (room * 0.1).clamp(72.0, 132.0).toDouble();
    // One idea is read at a time, and its screen has time to be seen.
    final gap = math.max(88.0, layout.height * 0.15);

    return Stack(
      children: <Widget>[
        Padding(
          padding: EdgeInsets.only(left: phoneWidth + between),
          // Never shorter than the phone, or it would not fit beside them. A single short idea
          // stands in the middle of that height.
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: project.shotHeight(phoneWidth) + noteHeight,
              maxWidth: _wordsWidth,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                XrayLabel(
                  entry: Xray.caseDid,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _Title(),
                      const SizedBox(height: 56),
                      for (final (i, bullet) in project.bullets.indexed)
                        Padding(
                          padding: EdgeInsets.only(top: i == 0 ? 0 : gap),
                          child: ValueListenableBuilder<int>(
                            key: _keys[i],
                            valueListenable: _reading,
                            builder: (context, reading, _) =>
                                _Idea(bullet: bullet, quiet: reading != i),
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: gap),
                _BuiltWith(project: project),
              ],
            ),
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: phoneWidth + between - 24,
          // The phone moves over the page on every scroll step. With a layer of its own neither the
          // words nor the phone are drawn again for that.
          child: RepaintBoundary(
            child: StickyBox(
              top: top,
              child: RepaintBoundary(
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ValueListenableBuilder<int>(
                        valueListenable: _shown,
                        builder: (context, shown, _) => SwipingScreen(
                          project: project,
                          shown: shown,
                          width: phoneWidth,
                          onNext: _nextScreen,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ScreenNote(project: project),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The words of the stack, quiet, under what was built with them.
class _BuiltWith extends StatelessWidget {
  const _BuiltWith({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    return XrayLabel(
      entry: Xray.caseBuilt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Heading(
            level: 2,
            child: Text(CaseCopy.builtWith, style: context.type.h3),
          ),
          const SizedBox(height: 14),
          StackChips(project.stack),
        ],
      ),
    );
  }
}
