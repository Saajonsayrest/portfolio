import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/routes.dart';
import '../../content/site.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/typography.dart';
import '../../shell/footer.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/buttons.dart';
import '../../widgets/copy_button.dart';
import '../../widgets/responsive.dart';
import '../../widgets/stretch_title.dart';
import '../../widgets/text_link.dart';
import 'ringing.dart';

/// The last block of Home and Services, on the same dark blue as the footer under it, so the two
/// read as one: a phone that rings, the largest line of the page, the main button, the platform side
/// door and the email with a copy button.
class CtaBand extends StatelessWidget {
  const CtaBand({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    return Padding(
      padding: EdgeInsets.only(top: layout.sectionPadding / 2),
      child: XrayLabel(
        entry: Xray.cta,
        child: GroundBlock(
          color: Footer.ground,
          child: SiteContainer(
            child: Padding(
              padding: EdgeInsets.only(
                top: layout.isCompact || layout.isShort ? 40 : 72,
                bottom: layout.isCompact || layout.isShort ? 36 : 56,
              ),
              child: const _Words(),
            ),
          ),
        ),
      ),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words();

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final large = MediaQuery.textScalerOf(context).scale(16) / 16 > 1.3;
    if (layout.isCompact || layout.isShort) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: const CallCard(),
          ),
          SizedBox(height: layout.isShort ? 24 : 34),
          _Text(room: layout.contentWidth),
        ],
      );
    }
    if (large) {
      // Large words need the whole width.
      return _Text(room: layout.contentWidth);
    }
    // It ends as it began: with a call.
    final phone = (layout.contentWidth * 0.2).clamp(156.0, 236.0);
    final gap = layout.isWide ? 88.0 : 48.0;
    return Row(
      children: <Widget>[
        Expanded(child: _Text(room: layout.contentWidth - phone - gap)),
        SizedBox(width: gap),
        RingingPhone(width: phone),
      ],
    );
  }
}

/// The title and the ways to reach him, in a column that is [room] wide.
class _Text extends StatelessWidget {
  const _Text({required this.room});

  final double room;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;

    // One line on a flat window, three on a phone, two everywhere else.
    final (lines, size) = layout.isShort
        ? (const <String>[HomeCopy.ctaTitle], room * 0.1)
        : layout.isCompact
        ? (HomeCopy.ctaNarrow, room * 0.25)
        : (HomeCopy.ctaWide, math.min(room * 0.15, layout.height * 0.24));

    const start = _Start();
    const doors = _SideDoors();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        StretchTitle(level: 2, lines: lines, size: size, lineHeight: 0.92),
        SizedBox(height: layout.isCompact || layout.isShort ? 28 : 48),
        if (layout.isWide)
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(flex: 5, child: start),
              SizedBox(width: 40),
              Expanded(
                flex: 7,
                // The first line stands level with the words in the button.
                child: Padding(padding: EdgeInsets.only(top: 3), child: doors),
              ),
            ],
          )
        else ...const <Widget>[start, SizedBox(height: 28), doors],
      ],
    );
  }
}

/// The main button and what happens after it.
class _Start extends StatelessWidget {
  const _Start();

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final words = Text(HomeCopy.ctaLede, style: context.type.body);
    if (layout.isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const PrimaryButton(
            label: HomeCopy.primaryCta,
            href: contactPath,
            expand: true,
          ),
          const SizedBox(height: 14),
          words,
        ],
      );
    }
    return Wrap(
      spacing: 20,
      runSpacing: 14,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        const PrimaryButton(label: HomeCopy.primaryCta, href: contactPath),
        words,
      ],
    );
  }
}

/// The other two ways to reach him: a platform with payment protection, or a plain email.
class _SideDoors extends StatelessWidget {
  const _SideDoors();

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final platforms = profileLinks.where(
      (link) => link.label == 'Upwork' || link.label == 'Fiverr',
    );
    final link = type.body.copyWith(
      fontVariations: const <FontVariation>[FontVariation('wght', 650)],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(HomeCopy.ctaPlatformLine, style: type.body),
            for (final platform in platforms)
              TextLink(
                label: platform.label,
                href: platform.url,
                arrow: true,
                style: link,
              ),
          ],
        ),
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(HomeCopy.ctaEmailLine, style: type.body),
            TextLink(
              label: site.email,
              href: 'mailto:${site.email}',
              style: link,
            ),
            CopyButton(
              text: site.email,
              label: HomeCopy.copyEmail,
              doneLabel: HomeCopy.emailCopied,
            ),
          ],
        ),
      ],
    );
  }
}
