import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/motion.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/heading.dart';
import '../../widgets/project_icon.dart';
import '../../widgets/section.dart';
import '../../widgets/site_link.dart';
import '../../widgets/text_link.dart';

/// The six services, all open at once: a large title, two or three plain sentences and the icons of
/// the apps where the work was done. The titles alone say what he offers.
class ServicesSection extends StatelessWidget {
  const ServicesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final layout = context.layout;
    final line = Divider(height: 1, thickness: 1, color: c.line);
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
          for (final service in services) ...<Widget>[
            line,
            _ServiceRow(service: service),
          ],
          line,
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

/// One service. Three columns on a wide window, two on a smaller one, one on a phone.
class _ServiceRow extends StatelessWidget {
  const _ServiceRow({required this.service});

  final Service service;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final layout = context.layout;
    final copy = HomeCopy.services[service.id]!;
    final scale = math.max<double>(
      1,
      MediaQuery.textScalerOf(context).scale(16) / 16,
    );
    final apps = <Project>[
      for (final slug in service.proof) ?projectBySlug(slug),
    ];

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
    final body = BalancedText(
      copy.body,
      style: context.type.body.copyWith(color: c.textMuted),
    );
    final beside = Wrap(
      spacing: layout.isCompact ? 20 : 28,
      runSpacing: 12,
      children: <Widget>[for (final app in apps) _AppLink(project: app)],
    );

    if (layout.isCompact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            title,
            const SizedBox(height: 10),
            body,
            const SizedBox(height: 16),
            beside,
          ],
        ),
      );
    }

    // Five parts and seven, the same columns as in the sections below.
    final three = layout.isWide && layout.contentWidth / scale >= 1080;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: three ? 36 : 32),
      child: Row(
        // The first line of the text stands on the line of the title.
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          Expanded(flex: 5, child: title),
          SizedBox(width: layout.isWide ? 40 : 32),
          Expanded(
            flex: 7,
            child: three
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: body),
                      const SizedBox(width: 48),
                      SizedBox(
                        width: _AppLink.cell * 2 * scale,
                        child: Wrap(
                          runSpacing: 12,
                          children: <Widget>[
                            for (final app in apps)
                              _AppLink(project: app, under: true),
                          ],
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      body,
                      const SizedBox(height: 16),
                      beside,
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// The icon of a real app with its name, a link to the case study. The name stands beside the icon,
/// or [under] it like on the home screen of a phone. An app that is not out yet says so.
class _AppLink extends StatelessWidget {
  const _AppLink({required this.project, this.under = false});

  final Project project;
  final bool under;

  /// Room for an icon with the longest name under it.
  static const double cell = 104;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final still = Motion.reduced(context);
    final size = under ? 64.0 : 48.0;
    final status = project.status;
    final scale = math.max<double>(
      1,
      MediaQuery.textScalerOf(context).scale(16) / 16,
    );
    return SiteLink(
      href: project.path,
      focusRadius: 14,
      alignment: under ? Alignment.topCenter : Alignment.centerLeft,
      builder: (context, states) {
        // A hover lifts the icon a little, a press lets it sink.
        final icon = AnimatedSlide(
          offset: Offset(
            0,
            states.active && !states.pressed && !still ? -0.06 : 0,
          ),
          duration: Motion.fast,
          curve: Motion.standard,
          child: AnimatedScale(
            scale: states.pressed && !still ? 0.95 : 1,
            duration: Motion.fast,
            curve: Motion.standard,
            child: AnimatedContainer(
              duration: Motion.fast,
              curve: Motion.standard,
              // White under the icon: the one of SmartSikshya has a clear background.
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(size * 0.24),
                boxShadow: states.active ? Shadows.lifted() : Shadows.soft(),
              ),
              child: ProjectIcon(project: project, size: size),
            ),
          ),
        );
        final words = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: under
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              HomeCopy.cards[project.slug]?.name ?? project.name,
              textAlign: under ? TextAlign.center : null,
              style: type.label.copyWith(
                color: states.active ? c.accent : c.text,
              ),
            ),
            if (status != null)
              Text(
                status,
                textAlign: under ? TextAlign.center : null,
                style: type.small.copyWith(fontSize: 13, height: 1.35),
              ),
          ],
        );
        if (under) {
          return SizedBox(
            width: cell * scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[icon, const SizedBox(height: 10), words],
            ),
          );
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            icon,
            const SizedBox(width: 10),
            Flexible(child: words),
          ],
        );
      },
    );
  }
}
