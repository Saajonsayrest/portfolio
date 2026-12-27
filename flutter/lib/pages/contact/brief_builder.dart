import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../content/brief.dart';
import '../../content/copy.dart';
import '../../content/site.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/motion.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/buttons.dart';
import '../../widgets/copy_button.dart';
import '../../widgets/glass.dart';
import '../../widgets/heading.dart';
import '../../widgets/site_text_field.dart';
import '../../widgets/smooth_size.dart';
import '../../widgets/stretch_title.dart';
import '../../widgets/text_link.dart';
import 'answer_grid.dart';
import 'brief_plan.dart';
import 'brief_summary.dart';
import 'step_slide.dart';
import 'sticky_foot.dart';

/// Opens a link outside the app. [sameTab] is for `mailto:`, which should not open a blank tab.
typedef UriLauncher = Future<bool> Function(Uri uri, {required bool sameTab});

Future<bool> _launchWithPlugin(Uri uri, {required bool sameTab}) {
  return launchUrl(uri, webOnlyWindowName: sameTab ? '_self' : '_blank');
}

/// The four step brief of `/contact/`, then a review with the three ways to send it.
///
/// Nothing is sent from here and nothing is stored. The last step builds a link or copies the
/// text, and the visitor presses send in their own mail or WhatsApp app.
class BriefBuilder extends StatefulWidget {
  const BriefBuilder({
    this.initial = const Brief(),
    this.launcher = _launchWithPlugin,
    super.key,
  });

  /// Where the brief starts, for example with the need chosen by `?type=`.
  final Brief initial;
  final UriLauncher launcher;

  @override
  State<BriefBuilder> createState() => BriefBuilderState();
}

class BriefBuilderState extends State<BriefBuilder>
    with AutomaticKeepAliveClientMixin {
  /// The step the page is on. 0 to 3 are the questions, 4 is the review.
  static const int reviewStep = 4;

  /// The page drops a section that is far out of sight. The answers have to survive a look at the
  /// footer.
  @override
  bool get wantKeepAlive => true;

  late Brief _brief = widget.initial;
  int _step = 0;
  bool _forward = true;
  bool _showErrors = false;
  bool _longNote = false;

  /// The visitor came back from the review to change one answer. The next press goes straight to
  /// the review again.
  bool _changing = false;

  late final TextEditingController _name = TextEditingController(
    text: widget.initial.name,
  );
  late final TextEditingController _message = TextEditingController(
    text: widget.initial.message,
  );
  late final TextEditingController _link = TextEditingController(
    text: widget.initial.link,
  );
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _messageFocus = FocusNode();
  final FocusNode _linkFocus = FocusNode();
  final FocusNode _stepFocus = FocusNode(skipTraversal: true);

  /// Around the answers. It knows when the keyboard is on something that scrolls behind the bar.
  final FocusNode _answersFocus = FocusNode(
    canRequestFocus: false,
    skipTraversal: true,
  );
  final GlobalKey _footKey = GlobalKey();

  /// The brief as it stands. Read by tests.
  @visibleForTesting
  Brief get brief => _brief;

  @visibleForTesting
  int get step => _step;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_keepFocusClear);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_keepFocusClear);
    _name.dispose();
    _message.dispose();
    _link.dispose();
    _nameFocus.dispose();
    _messageFocus.dispose();
    _linkFocus.dispose();
    _stepFocus.dispose();
    _answersFocus.dispose();
    super.dispose();
  }

  // Answers.

  /// Changes the brief and redraws. The widgets below call this and never `setState` themselves.
  void _change(Brief Function(Brief brief) change) {
    setState(() => _brief = change(_brief));
  }

  void _toggleType(String id) {
    final next = Set<String>.of(_brief.types);
    if (!next.add(id)) {
      next.remove(id);
    }
    setState(() => _brief = _brief.copyWith(types: next));
  }

  void _goTo(int step, {bool changing = false}) {
    setState(() {
      _forward = step > _step;
      _step = step;
      _changing = changing;
      _showErrors = false;
    });
    // The new step's title takes keyboard focus, so a screen reader reads it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _stepFocus.requestFocus();
        _showTop();
      }
    });
  }

  void _next() {
    if (!_brief.stepValid(_step)) {
      setState(() => _showErrors = true);
      _focusFirstError();
      return;
    }
    _goTo(_changing && _brief.isComplete ? reviewStep : _step + 1);
  }

  /// Moves the keyboard to the first text field that has an error. The error of a step of tiles
  /// stands right under the question, so there the page goes back to its top.
  void _focusFirstError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (_step == 3 && _brief.nameError != null) {
        _nameFocus.requestFocus();
      } else if (_step == 3 && _brief.messageError != null) {
        _messageFocus.requestFocus();
      } else if (_step == 3 && _brief.linkError != null) {
        _linkFocus.requestFocus();
      } else {
        _showTop();
      }
    });
  }

  void _startOver() {
    _name.clear();
    _message.clear();
    _link.clear();
    setState(() {
      _brief = const Brief();
      _longNote = false;
    });
    _goTo(0);
  }

  // Scrolling.

  /// Brings the question into view after a long step.
  void _showTop() {
    final position = Scrollable.maybeOf(context)?.position;
    final box = context.findRenderObject();
    if (position == null || box == null) {
      return;
    }
    unawaited(
      position.ensureVisible(
        box,
        duration: Motion.reduced(context) ? Duration.zero : Motion.base,
        curve: Motion.standard,
      ),
    );
  }

  /// Tab brings the next control to the edge of the window, where Back and Next float over it, or the
  /// top bar on the way back. This scrolls a little further, so the control with the keyboard focus
  /// is always in sight.
  void _keepFocusClear() {
    final keyboardUsed =
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    if (!keyboardUsed || !_answersFocus.hasFocus) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final node = FocusManager.instance.primaryFocus;
      final foot = _footKey.currentContext?.findRenderObject();
      if (!mounted ||
          node == null ||
          node.context == null ||
          !_answersFocus.hasFocus ||
          foot is! RenderBox) {
        return;
      }
      final plan = BriefPlan.of(context);
      final position = Scrollable.maybeOf(context)?.position;
      final under = plan.pinned
          ? node.rect.bottom + 12 - foot.localToGlobal(Offset.zero).dy
          : 0.0;
      final over = plan.layout.topBarClearance - node.rect.top;
      final move = under > 0 ? under : (over > 0 ? -over : 0.0);
      if (position != null && move != 0) {
        position.jumpTo(
          (position.pixels + move).clamp(
            position.minScrollExtent,
            position.maxScrollExtent,
          ),
        );
      }
    });
  }

  // Sending.

  Future<void> _sendEmail() async {
    final brief = _brief;
    if (brief.mailtoTooLong) {
      // The link would be cut by some mail apps. The whole brief goes to the clipboard, and the
      // link carries a short line that tells the reader to paste it.
      await Clipboard.setData(ClipboardData(text: brief.plainText));
      if (mounted) {
        setState(() => _longNote = true);
      }
      await widget.launcher(brief.mailtoShort, sameTab: true);
      return;
    }
    await widget.launcher(brief.mailto, sameTab: true);
  }

  Future<void> _sendWhatsapp() async {
    final brief = _brief;
    if (brief.whatsappTooLong) {
      await Clipboard.setData(ClipboardData(text: brief.plainText));
      if (mounted) {
        setState(() => _longNote = true);
      }
      await widget.launcher(brief.whatsappShort, sameTab: false);
      return;
    }
    await widget.launcher(brief.whatsapp, sameTab: false);
  }

  // Layout.

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final plan = BriefPlan.of(context);
    final layout = plan.layout;
    final wide = layout.isWide;
    final onReview = _step == reviewStep;

    final foot = FocusTraversalOrder(
      order: const NumericFocusOrder(2),
      child: FocusTraversalGroup(
        child: KeyedSubtree(
          key: _footKey,
          child: _Foot(state: this, plan: plan),
        ),
      ),
    );

    final answers = FocusTraversalOrder(
      order: const NumericFocusOrder(1),
      child: FocusTraversalGroup(
        child: Focus(
          focusNode: _answersFocus,
          child: XrayLabel(
            entry: Xray.contactForm,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                StepSlide(
                  step: _step,
                  forward: _forward,
                  child: _Answers(state: this, plan: plan, step: _step),
                ),
                if (plan.largeText) ...<Widget>[
                  const SizedBox(height: 28),
                  foot,
                ] else
                  // The bar floats here, so nothing of the form ends up behind it for good.
                  SizedBox(
                    height: BriefPlan.footHeight + (plan.tight ? 6 : 20),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    final Widget paper = wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: answers),
              SizedBox(width: plan.sideGap),
              SizedBox(
                width: plan.sideWidth,
                child: FocusTraversalOrder(
                  order: const NumericFocusOrder(3),
                  child: FocusTraversalGroup(
                    child: XrayLabel(
                      entry: Xray.contactSide,
                      child: StepSlide(
                        step: onReview ? 1 : 0,
                        forward: _forward,
                        child: onReview
                            ? _SendWays(state: this, minHeight: plan.sideHeight)
                            : BriefSummary(
                                brief: _brief,
                                minHeight: plan.sideHeight,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        : answers;

    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: plan.resting),
        child: Stack(
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                FocusTraversalOrder(
                  order: const NumericFocusOrder(0),
                  child: FocusTraversalGroup(
                    child: XrayLabel(
                      entry: Xray.contactHeader,
                      // The block starts at the window's edge, so there is no room above it.
                      corner: Alignment.bottomLeft,
                      child: _Question(state: this, plan: plan),
                    ),
                  ),
                ),
                SizedBox(
                  height:
                      BriefPlan.paperGap(layout, tight: plan.tight) -
                      blockInset(layout),
                ),
                _Paper(plan: plan, child: paper),
              ],
            ),
            if (!plan.largeText)
              Positioned.fill(
                child: _Paper(
                  plan: plan,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(
                        child: StickyFoot(
                          gap: plan.footGap,
                          pinned: plan.pinned,
                          child: foot,
                        ),
                      ),
                      if (wide) SizedBox(width: plan.sideGap + plan.sideWidth),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The side padding of what stands on the paper, capped like every page.
class _Paper extends StatelessWidget {
  const _Paper({required this.plan, required this.child});

  final BriefPlan plan;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final side = BriefPlan.paperSide(plan.layout);
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: SiteLayout.contentMaxWidth + side * 2,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
          child: child,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------

/// The blue block at the top: the page title, small, and the question as large as the window lets
/// it be. The block stays, the question in it changes.
class _Question extends StatelessWidget {
  const _Question({required this.state, required this.plan});

  final BriefBuilderState state;
  final BriefPlan plan;

  static const List<(String, String?)> _titles = <(String, String?)>[
    (ContactCopy.typeQuestion, ContactCopy.typeHelp),
    (ContactCopy.platformQuestion, null),
    (ContactCopy.timelineQuestion, null),
    (ContactCopy.budgetQuestion, ContactCopy.budgetHelp),
    (ContactCopy.reviewTitle, ContactCopy.allDone),
  ];

  @override
  Widget build(BuildContext context) {
    final layout = plan.layout;
    final inset = blockInset(layout);
    final side = BriefPlan.headSide(layout) - inset;
    final (title, help) = _titles[state._step];

    return GroundBlock(
      color: context.colors.heroGround,
      child: Builder(
        builder: (context) {
          final type = context.type;
          final helpText = help == null
              ? null
              : Text(help, style: type.small.copyWith(fontSize: 16));
          return Align(
            alignment: Alignment.topCenter,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: SiteLayout.contentMaxWidth + side * 2,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  side,
                  layout.topBarClearance - inset,
                  side,
                  BriefPlan.headFoot(layout, tight: plan.tight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: BriefPlan.rowHeight(layout),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Heading(
                              level: 1,
                              child: Text(ContactCopy.title, style: type.h3),
                            ),
                          ),
                          // A phone on its side has no room for a line of help under the title.
                          if (layout.isShort)
                            ?helpText
                          else if (!layout.isCompact)
                            const _Email(),
                        ],
                      ),
                    ),
                    SizedBox(height: BriefPlan.gapOf(plan.tight)),
                    StepSlide(
                      step: state._step,
                      forward: state._forward,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Focus(
                            focusNode: state._stepFocus,
                            child: _TitleBox(
                              height: plan.titleHeight,
                              child: StretchTitle(
                                lines: plan.twoLines
                                    ? balancedLines(title)
                                    : <String>[title],
                                size: plan.titleSize,
                                lineHeight: BriefPlan.titleLine,
                                level: 2,
                              ),
                            ),
                          ),
                          if (!layout.isShort) ...<Widget>[
                            SizedBox(height: BriefPlan.gapOf(plan.tight)),
                            // Always as high as one line, so the answers start at the same
                            // place in every step.
                            ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: BriefPlan.helpHeight,
                              ),
                              child: helpText,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Gives every title the same height. A line of wide letters is a few pixels higher than one of
/// narrow letters, and the answers would move by that much from step to step.
class _TitleBox extends StatelessWidget {
  const _TitleBox({required this.height, required this.child});

  /// Null with a large text setting, when a title takes as many lines as it needs.
  final double? height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (height == null) {
      return child;
    }
    return SizedBox(
      height: height,
      width: double.infinity,
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minHeight: 0,
        maxHeight: double.infinity,
        child: child,
      ),
    );
  }
}

/// The short way out, for a visitor who would rather write an email at once.
class _Email extends StatelessWidget {
  const _Email();

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (context.layout.isWide) ...<Widget>[
          Text(ContactCopy.sideTitle, style: type.small),
          const SizedBox(width: 10),
        ],
        TextLink(
          label: site.email,
          href: 'mailto:${site.email}',
          style: type.button,
        ),
      ],
    );
  }
}

/// Splits a title in two lines that are as equal as its words allow.
List<String> balancedLines(String title) {
  final words = title.split(' ');
  if (words.length < 2) {
    return <String>[title];
  }
  var best = <String>[title];
  var least = title.length;
  for (var i = 1; i < words.length; i++) {
    final first = words.take(i).join(' ');
    final second = words.skip(i).join(' ');
    final difference = (first.length - second.length).abs();
    if (difference < least) {
      least = difference;
      best = <String>[first, second];
    }
  }
  return best;
}

// ---------------------------------------------------------------------------------------------

/// What stands on the paper under the question.
class _Answers extends StatelessWidget {
  const _Answers({required this.state, required this.plan, required this.step});

  final BriefBuilderState state;
  final BriefPlan plan;
  final int step;

  static List<(String, String)> _same(List<String> words) => <(String, String)>[
    for (final word in words) (word, word),
  ];

  @override
  Widget build(BuildContext context) {
    final brief = state._brief;
    final show = state._showErrors;

    Widget single(
      String question,
      List<String> options,
      String? chosen,
      String? error,
      ValueChanged<String> onTap,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _ErrorSlot(show ? error : null),
        AnswerGrid(
          question: question,
          answers: _same(options),
          chosen: <String>{?chosen},
          onTap: onTap,
        ),
      ],
    );

    return switch (step) {
      0 => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _ErrorSlot(show ? brief.typeError : null),
          AnswerGrid(
            question: ContactCopy.typeQuestion,
            answers: ContactCopy.types,
            chosen: brief.types,
            many: true,
            onTap: state._toggleType,
          ),
          if (plan.note)
            Padding(
              padding: const EdgeInsets.only(top: 24, left: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Text(ContactCopy.lede, style: context.type.small),
                ),
              ),
            ),
        ],
      ),
      1 => single(
        ContactCopy.platformQuestion,
        ContactCopy.platforms,
        brief.platform,
        brief.platformError,
        (value) => state._change((b) => b.copyWith(platform: value)),
      ),
      2 => single(
        ContactCopy.timelineQuestion,
        ContactCopy.timelines,
        brief.timeline,
        brief.timelineError,
        (value) => state._change((b) => b.copyWith(timeline: value)),
      ),
      3 => _Details(state: state, plan: plan),
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BriefReview(
            brief: brief,
            onChange: (step) => state._goTo(step, changing: true),
          ),
          // A wide window has these beside the brief.
          if (!plan.layout.isWide) ...<Widget>[
            const SizedBox(height: 16),
            _SendWays(state: state),
          ],
        ],
      ),
    };
  }
}

/// The error of a question that is answered with tiles, between the question and the tiles.
class _ErrorSlot extends StatelessWidget {
  const _ErrorSlot(this.error);

  final String? error;

  @override
  Widget build(BuildContext context) {
    final words = error;
    return SmoothSize(
      child: words == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(left: 4, top: 2, bottom: 12),
              child: ErrorWords(words),
            ),
    );
  }
}

/// Budget, then who you are and what you need.
class _Details extends StatelessWidget {
  const _Details({required this.state, required this.plan});

  final BriefBuilderState state;
  final BriefPlan plan;

  static Widget _tabStop(double order, Widget field) =>
      FocusTraversalOrder(order: NumericFocusOrder(order), child: field);

  @override
  Widget build(BuildContext context) {
    final layout = plan.layout;
    final brief = state._brief;
    final show = state._showErrors;
    final length = brief.message.trim().length;
    final beside = !layout.isCompact;
    // The cursor stays clear of both floating bars, and of the on-screen keyboard.
    final clear = EdgeInsets.only(
      top: layout.topBarClearance + 48,
      bottom: plan.footGap + (plan.pinned ? BriefPlan.footHeight : 0) + 28,
    );

    final name = SiteTextField(
      label: ContactCopy.nameLabel,
      controller: state._name,
      focusNode: state._nameFocus,
      error: show ? brief.nameError : null,
      required: true,
      keyboardType: TextInputType.name,
      textCapitalization: TextCapitalization.words,
      autocorrect: false,
      textInputAction: TextInputAction.next,
      autofillHints: const <String>[AutofillHints.name],
      scrollPadding: clear,
      onChanged: (value) => state._change((b) => b.copyWith(name: value)),
      onSubmitted: (_) => state._messageFocus.requestFocus(),
    );
    final message = SiteTextField(
      label: ContactCopy.messageLabel,
      controller: state._message,
      focusNode: state._messageFocus,
      help: ContactCopy.messageHelp,
      error: show ? brief.messageError : null,
      required: true,
      counter: '$length of ${Brief.messageMax}',
      minLines: 5,
      maxLines: 9,
      keyboardType: TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      scrollPadding: clear,
      onChanged: (value) => state._change((b) => b.copyWith(message: value)),
    );
    final link = SiteTextField(
      label: ContactCopy.linkLabel,
      controller: state._link,
      focusNode: state._linkFocus,
      error: show ? brief.linkError : null,
      keyboardType: TextInputType.url,
      autocorrect: false,
      textInputAction: TextInputAction.done,
      autofillHints: const <String>[AutofillHints.url],
      scrollPadding: clear,
      onChanged: (value) => state._change((b) => b.copyWith(link: value)),
      onSubmitted: (_) => state._next(),
    );
    final privacy = Padding(
      padding: EdgeInsets.only(top: beside ? 14 : 20, left: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(ContactCopy.privacyNote, style: context.type.small),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _ErrorSlot(show ? brief.budgetError : null),
        AnswerGrid(
          question: ContactCopy.budgetQuestion,
          answers: _Answers._same(ContactCopy.budgets),
          chosen: <String>{?brief.budget},
          // A tablet held upright has the room for higher tiles over the fields.
          rowHeight: plan.gridHeight >= 480 ? 84 : 56,
          onTap: (value) => state._change((b) => b.copyWith(budget: value)),
        ),
        const SizedBox(height: 28),
        // Tab goes name, message, link in every window, the same way as the errors do.
        FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: AutofillGroup(
            child: beside
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        flex: 5,
                        child: Column(
                          children: <Widget>[
                            _tabStop(0, name),
                            const SizedBox(height: 22),
                            _tabStop(2, link),
                            privacy,
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(flex: 6, child: _tabStop(1, message)),
                    ],
                  )
                : Column(
                    children: <Widget>[
                      _tabStop(0, name),
                      const SizedBox(height: 22),
                      _tabStop(1, message),
                      const SizedBox(height: 22),
                      _tabStop(2, link),
                      privacy,
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

/// The other two ways to send the brief, and what happens then. "Send by email" stands where Next
/// was, because it is the main one.
class _SendWays extends StatelessWidget {
  const _SendWays({required this.state, this.minHeight = 0});

  final BriefBuilderState state;

  /// The height of the live brief that stood here before.
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    // The same pane as the brief itself. The quiet buttons stand out on it.
    return Glass.still(
      child: Container(
        constraints: BoxConstraints(minHeight: minHeight),
        padding: const EdgeInsets.fromLTRB(26, 26, 26, 22),
        child: Builder(
          builder: (context) {
            final type = context.type;
            // On a tablet the tile is as wide as the page and has room for all three in one line.
            final layout = context.layout;
            final oneLine = !layout.isCompact && !layout.isWide;
            final whatsapp = GhostButton(
              label: ContactCopy.sendWhatsapp,
              expand: !oneLine,
              onPressed: state._sendWhatsapp,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  // One sentence per line, so "You press send." stands out.
                  ContactCopy.sentNote.replaceAll('. ', '.\n'),
                  style: type.h3.copyWith(height: 1.32),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const SizedBox(height: 22),
                    if (!oneLine) ...<Widget>[
                      whatsapp,
                      const SizedBox(height: 6),
                    ],
                    Wrap(
                      spacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        if (oneLine) whatsapp,
                        CopyButton(
                          text: state._brief.plainText,
                          label: ContactCopy.copyBrief,
                          doneLabel: ContactCopy.copied,
                        ),
                        GhostButton(
                          label: ContactCopy.startOver,
                          small: true,
                          onPressed: state._startOver,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(ContactCopy.privacyNote, style: type.small),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------

/// Back, how far you are, and Next, on a bar of glass that floats at the bottom of the window. The
/// main button is always in the same place, also when it says "Review" or "Send by email".
class _Foot extends StatelessWidget {
  const _Foot({required this.state, required this.plan});

  final BriefBuilderState state;
  final BriefPlan plan;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final step = state._step;
    final onReview = step == BriefBuilderState.reviewStep;
    final canGoBack = step > 0 && !state._changing;

    final back = GhostButton(
      label: ContactCopy.back,
      onPressed: () => state._goTo(step - 1),
    );
    final forward = onReview
        ? PrimaryButton(
            label: ContactCopy.sendEmail,
            onPressed: state._sendEmail,
          )
        : PrimaryButton(
            label: step == 3 || state._changing
                ? ContactCopy.review
                : ContactCopy.next,
            onPressed: state._next,
          );
    final longNote = state._longNote && onReview
        ? Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              ContactCopy.longNote,
              style: type.small.copyWith(color: context.colors.text),
            ),
          )
        : null;

    if (plan.largeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (longNote != null) ...<Widget>[
            longNote,
            const SizedBox(height: 16),
          ],
          if (!onReview) ...<Widget>[
            _Progress(step: step),
            const SizedBox(height: 20),
          ],
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[if (canGoBack) back, forward],
          ),
        ],
      );
    }

    return Glass(
      radius: BriefPlan.footHeight / 2,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (longNote != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                child: longNote,
              ),
            Row(
              children: <Widget>[
                // Its place stays free while there is nothing to go back to.
                Visibility(
                  visible: canGoBack,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: back,
                ),
                Expanded(
                  child: onReview
                      ? const SizedBox.shrink()
                      : Center(child: _Progress(step: step)),
                ),
                forward,
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "Step 2 of 4" over four short lines.
class _Progress extends StatelessWidget {
  const _Progress({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduced = Motion.reduced(context);
    final width = context.layout.isCompact ? 17.0 : 34.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Semantics(
          container: true,
          liveRegion: true,
          child: Text(
            '${ContactCopy.stepOf} ${step + 1} of 4',
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: context.type.label.copyWith(color: c.text),
          ),
        ),
        const SizedBox(height: 7),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < 4; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 4),
              // Shorter where the two buttons leave less room.
              Flexible(
                child: AnimatedContainer(
                  duration: reduced ? Duration.zero : Motion.base,
                  curve: Motion.standard,
                  width: width,
                  height: 4,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: i <= step ? c.accent : c.text.withValues(alpha: 0.2),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
