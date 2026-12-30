import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../content/copy.dart';
import '../content/routes.dart';
import '../content/site.dart';
import '../design/breakpoints.dart';
import '../design/ground.dart';
import '../design/motion.dart';
import '../design/shape.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import '../showcase/xray.dart';
import '../showcase/xray_labels.dart';
import '../widgets/balanced_text.dart';
import '../widgets/pressable.dart';
import '../widgets/text_link.dart';

/// Tests replace this so the copyright year does not move their golden files.
@visibleForTesting
DateTime Function() footerNow = DateTime.now;

/// The end of every page, a round block on the dark Flutter blue: the name and one line, the pages,
/// the outside links, then "Made with a heart and Flutter", the x-ray switch and the year.
///
/// The last block of Home and Services has the same colour, so the two end the page together.
class Footer extends StatelessWidget {
  const Footer({super.key});

  static const Color ground = SiteColors.popInk;

  /// Width of the content on [layout].
  static double _room(SiteLayout layout) => math.min(
    layout.width - (blockInset(layout) + layout.sidePadding) * 2,
    SiteLayout.contentMaxWidth,
  );

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    // Plain padding and not a `SiteContainer`: the scrolling frame asks the footer for its height
    // before the layout, and a widget that caps the width answers that for the whole window.
    final side = (layout.width - blockInset(layout) * 2 - _room(layout)) / 2;
    return GroundBlock(
      color: ground,
      topGap: false,
      child: Padding(
        // On a phone the bar with the pages floats over the end of the page.
        padding: EdgeInsets.only(
          bottom:
              layout.bottomBarHeight + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: XrayLabel(
          entry: Xray.footer,
          // At the bottom, because the round block cuts off what stands above it.
          corner: Alignment.bottomLeft,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              side,
              layout.isCompact ? 36 : 44,
              side,
              layout.isCompact ? 28 : 36,
            ),
            child: const _Content(),
          ),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content();

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final type = context.type;
    final room = Footer._room(layout);

    final brand = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(site.name, style: type.h3),
        const SizedBox(height: 4),
        BalancedText(
          site.tagline,
          style: type.small,
          room: layout.isWide ? _TwoSides.leftOf(room) : room,
        ),
        _FooterLink(label: site.email, href: 'mailto:${site.email}'),
      ],
    );
    final pages = <Widget>[
      for (final item in mainNav)
        _FooterLink(label: item.label, href: item.path),
      const _FooterLink(label: ShellCopy.start, href: contactPath),
    ];
    final elsewhere = <Widget>[
      for (final link in profileLinks)
        _FooterLink(label: link.label, href: link.url),
    ];

    final xray = XrayScope.maybeOf(context);
    const made = _MadeWith();
    final signature = <Widget>[
      if (xray != null) _XraySwitch(controller: xray),
      Text('© ${footerNow().year} ${site.name}', style: type.small),
    ];

    final Widget top;
    final Widget bottom;
    if (layout.isWide) {
      top = _TwoSides(
        // The name stands level with the first row of links.
        left: Padding(padding: const EdgeInsets.only(top: 8), child: brand),
        right: _LinkTable(pages: pages, elsewhere: elsewhere),
      );
      bottom = _TwoSides(
        // As high as the switch, so all the words of the row stand on one line.
        left: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.centerLeft,
          child: made,
        ),
        right: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 24,
          children: signature,
        ),
      );
    } else {
      top = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          brand,
          const SizedBox(height: 12),
          if (layout.isMedium)
            _LinkTable(pages: pages, elsewhere: elsewhere)
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: _LinkColumn(title: FooterCopy.pages, links: pages),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _LinkColumn(
                    title: FooterCopy.elsewhere,
                    links: elsewhere,
                  ),
                ),
              ],
            ),
        ],
      );
      bottom = SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 24,
          children: <Widget>[made, ...signature],
        ),
      );
    }

    return Column(
      // Only as tall as its content, so on a short page the footer sits at the bottom edge instead
      // of stretching over all the space under the page.
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        top,
        SizedBox(height: layout.isCompact ? 24 : 32),
        bottom,
      ],
    );
  }
}

/// Five parts and seven, the same columns as in the blocks above.
class _TwoSides extends StatelessWidget {
  const _TwoSides({required this.left, required this.right});

  final Widget left;
  final Widget right;

  static const double _gap = 40;

  /// Width of the left side in a footer that is [room] wide.
  static double leftOf(double room) => (room - _gap) * 5 / 12;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(flex: 5, child: left),
        const SizedBox(width: _gap),
        Expanded(flex: 7, child: right),
      ],
    );
  }
}

/// A heading with its links one under the other, for a phone.
class _LinkColumn extends StatelessWidget {
  const _LinkColumn({required this.title, required this.links});

  final String title;
  final List<Widget> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: context.type.label),
        const SizedBox(height: 4),
        ...links,
      ],
    );
  }
}

/// Two rows, each a heading with its links beside it. The links of both rows start at the same
/// places, and wrap when they have no room.
class _LinkTable extends StatelessWidget {
  const _LinkTable({required this.pages, required this.elsewhere});

  final List<Widget> pages;
  final List<Widget> elsewhere;

  @override
  Widget build(BuildContext context) {
    final scale = math.max<double>(
      1,
      MediaQuery.textScalerOf(context).scale(16) / 16,
    );
    Widget row(String title, List<Widget> links) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: SizedBox(
            width: 96 * scale,
            child: Align(
              alignment: Alignment.centerLeft,
              heightFactor: 1,
              child: Text(title, style: context.type.label),
            ),
          ),
        ),
        Expanded(
          child: Wrap(
            children: <Widget>[
              for (final link in links)
                ConstrainedBox(
                  constraints: BoxConstraints(minWidth: 80 * scale),
                  child: link,
                ),
            ],
          ),
        ),
      ],
    );
    return Column(
      children: <Widget>[
        row(FooterCopy.pages, pages),
        row(FooterCopy.elsewhere, elsewhere),
      ],
    );
  }
}

/// The switch for x-ray mode. Nothing changes on the page until it is turned on.
class _XraySwitch extends StatelessWidget {
  const _XraySwitch({required this.controller});

  final XrayController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final on = controller.value;
    return Pressable(
      onPressed: controller.toggle,
      toggled: on,
      semanticLabel: FooterCopy.xray,
      focusRadius: 14,
      // A Wrap, not a Row: with the text at 200 per cent the label and the switch do not fit
      // side by side on a phone, and the switch moves to the next line.
      builder: (context, states) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 4,
        children: <Widget>[
          Text(
            FooterCopy.xray,
            style: context.type.small.copyWith(color: c.text),
          ),
          AnimatedContainer(
            duration: Motion.reduced(context) ? Duration.zero : Motion.fast,
            curve: Motion.standard,
            width: 44,
            height: 26,
            padding: const EdgeInsets.all(4),
            alignment: on ? Alignment.centerRight : Alignment.centerLeft,
            decoration: BoxDecoration(
              color: on
                  ? c.accent
                  : (states.active ? c.surfaceHigh : c.surface),
              borderRadius: BorderRadius.circular(13),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? c.bg : c.accent,
              ),
              child: const SizedBox(width: 18, height: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.label, required this.href});

  final String label;
  final String href;

  @override
  Widget build(BuildContext context) {
    return TextLink(
      label: label,
      href: href,
      style: context.type.small.copyWith(color: context.colors.text),
    );
  }
}

/// The heart. Drawn on a square of 24.
class _HeartPainter extends CustomPainter {
  const _HeartPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 24)
      ..drawPath(
        Path()
          ..moveTo(12, 21.35)
          ..lineTo(10.55, 20.03)
          ..cubicTo(5.4, 15.36, 2, 12.28, 2, 8.5)
          ..cubicTo(2, 5.42, 4.42, 3, 7.5, 3)
          ..cubicTo(9.24, 3, 10.91, 3.81, 12, 5.09)
          ..cubicTo(13.09, 3.81, 14.76, 3, 16.5, 3)
          ..cubicTo(19.58, 3, 22, 5.42, 22, 8.5)
          ..cubicTo(22, 12.28, 18.6, 15.36, 13.45, 20.04)
          ..close(),
        Paint()..color = color,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_HeartPainter oldDelegate) => oldDelegate.color != color;
}

class _MadeWith extends StatelessWidget {
  const _MadeWith();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = context.type.small.copyWith(color: c.text);

    return Semantics(
      label: 'Made with love and Flutter',
      excludeSemantics: true,
      // Wraps for the same reason as the x-ray switch: large text needs a second line.
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Text(FooterCopy.madeWith, style: style),
          CustomPaint(
            size: const Size.square(14),
            painter: _HeartPainter(c.love),
          ),
          Text(FooterCopy.andFlutter, style: style),
        ],
      ),
    );
  }
}
