import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/site_link.dart';
import '../../widgets/glass_drop.dart';
import '../../widgets/glass.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/heading.dart';
import '../../widgets/section.dart';
import '../../widgets/text_link.dart';

/// The six services, all open at once: a large title, two or three plain sentences and every app
/// where the work was done. The titles alone say what he offers.
class ServicesSection extends StatelessWidget {
  const ServicesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final layout = context.layout;
    return Section(
      xray: Xray.homeServices,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Heading(
            level: 2,
            child: BalancedText(HomeCopy.servicesTitle, style: type.h2),
          ),
          SizedBox(height: layout.isCompact ? 10 : 14),
          BalancedText(HomeCopy.servicesLede, style: type.lede),
          SizedBox(height: layout.isCompact ? 28 : 48),
          for (final service in services) _ServiceRow(service: service),
          SizedBox(height: layout.isCompact ? 12 : 20),
          TextLink(
            label: HomeCopy.servicesAll,
            href: '/services/',
            arrow: true,
            style: type.button,
          ),
        ],
      ),
    );
  }
}

/// One service: its title, what it means, and under that every app where the work was done. Two
/// columns, one on a phone.
class _ServiceRow extends StatelessWidget {
  const _ServiceRow({required this.service});

  final Service service;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final layout = context.layout;
    final copy = HomeCopy.services[service.id]!;

    final title = Heading(
      level: 3,
      child: BalancedText(
        copy.title,
        style: displayStyle(
          size: fluid(layout.width, 34, 40),
          stretch: 80,
          weight: 700,
          height: 1.04,
          color: c.text,
        ),
      ),
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        BalancedText(
          copy.body,
          style: context.type.body.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 14),
        // One code under several names is shown as what it is, not as a row of separate apps.
        if (service.id == 'white-label')
          const _Brands()
        else
          // The glass of a chip starts a little outside its icon, so the icons line up with the text.
          Transform.translate(
            offset: const Offset(-8, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 2,
              children: <Widget>[for (final id in service.apps) AppChip(id)],
            ),
          ),
      ],
    );

    if (layout.isCompact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[title, const SizedBox(height: 10), body],
        ),
      );
    }

    // Five parts and seven, the same columns as in the sections below.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(flex: 5, child: title),
          SizedBox(width: layout.isWide ? 40 : 32),
          Expanded(flex: 7, child: body),
        ],
      ),
    );
  }
}

/// Each codebase on a card of its own, with the brands that come out of it.
class _Brands extends StatelessWidget {
  const _Brands();

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 14,
    runSpacing: 14,
    children: <Widget>[
      _Family(
        title: 'School app',
        line: 'SmartSikshya and six school brands',
        brands: <_Brand>[
          for (final school in schoolApps)
            (name: school.name, icon: school.icon, href: '/apps/smartsikshya/'),
        ],
      ),
      _Family(
        title: 'Internet customer app',
        line: 'Classic Tech and NNET',
        brands: <_Brand>[
          for (final id in const <String>['classic-tech', 'nnet'])
            (
              name: namedApp(id).name,
              icon: namedApp(id).icon,
              href: namedApp(id).href,
            ),
        ],
      ),
    ],
  );
}

typedef _Brand = ({String name, String icon, String href});

class _Family extends StatelessWidget {
  const _Family({
    required this.title,
    required this.line,
    required this.brands,
  });

  final String title;
  final String line;
  final List<_Brand> brands;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return Glass.still(
      radius: 22,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: type.label.copyWith(color: c.text)),
            Text(line, style: type.small.copyWith(color: c.textMuted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 2,
              children: <Widget>[
                for (final brand in brands)
                  SiteLink(
                    href: brand.href,
                    semanticLabel: brand.name,
                    minSize: const Size(44, 48),
                    focusRadius: 14,
                    builder: (context, states) => GlassHover(
                      on: states.active || states.pressed,
                      drop: GlassDrop.on(c, radius: 14),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: AppTip(
                          name: brand.name,
                          icon: brand.icon,
                          child: AppIcon(
                            brand.icon,
                            size: 40,
                            ground: c.surfaceHigh,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
