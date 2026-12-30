import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/app_stories.dart';
import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/project_colour.dart';
import '../../design/project_name.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../shell/page_scaffold.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/buttons.dart';
import '../../widgets/heading.dart';
import '../../widgets/responsive.dart';
import '../../widgets/school_list.dart';
import '../../widgets/screen_shot.dart';

/// `/apps/<id>/`: one app, with its screens, what I did on it and the ways to its stores. Every app
/// icon of the site leads here, and not straight to a store.
class AppPage extends StatelessWidget {
  const AppPage({required this.app, super.key});

  final PlayListing app;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final project = projectOf(app);
    return PageScaffold(
      children: <Widget>[
        GroundBlock(
          color: appGround(app.id, project),
          child: SiteContainer(
            child: Padding(
              padding: EdgeInsets.only(
                top: layout.topBarClearance + (layout.isCompact ? 8 : 24),
                bottom: layout.isCompact ? 40 : 72,
              ),
              child: Builder(builder: _content),
            ),
          ),
        ),
        if (app.id == 'smartsikshya')
          const SiteContainer(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              // Here each school opens its own page on Google Play.
              child: SchoolList(toStore: true),
            ),
          ),
      ],
    );
  }

  Widget _content(BuildContext context) {
    final type = context.type;
    final layout = context.layout;
    final project = projectOf(app);
    final appStore = app.appStore;
    final several = app.installs.startsWith('seven');
    final head = <Widget>[
      AppIcon(
        app.icon,
        size: layout.isCompact ? 72 : 96,
        ground: appGround(app.id, project),
      ),
      const SizedBox(height: 20),
      Heading(
        level: 1,
        child: ProjectName(
          app.name,
          style: projectNameStyle(layout, context.colors.text, page: true),
        ),
      ),
      const SizedBox(height: 14),
    ];
    final facts = <Widget>[
      Text(app.note, style: type.lede),
      const SizedBox(height: 6),
      Text(
        several
            ? 'Seven listings on Google Play'
            : (app.installs.endsWith('+')
                  ? '${app.installs} installs'
                  : 'New on Google Play'),
        style: type.h3,
      ),
      const SizedBox(height: 24),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: <Widget>[
          PrimaryButton(
            label: several
                ? 'See them on Google Play'
                : 'Get it on Google Play',
            href: app.url,
          ),
          if (appStore != null)
            PrimaryButton(label: 'Get it on the App Store', href: appStore),
          if (project.slug != familyHome.slug)
            GhostButton(label: HomeCopy.chapterLink, href: project.path),
        ],
      ),
    ];
    final story = <Widget>[
      Heading(
        level: 2,
        child: Text(
          app.id == 'fhcb-affiliate-pos' ? 'What it does' : 'What I did',
          style: type.h2,
        ),
      ),
      for (final line in didOf(app))
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMeasure),
            child: Text(line, style: type.lede),
          ),
        ),
      const SizedBox(height: 32),
      const GhostButton(label: 'All my work', href: '/work/'),
    ];
    final gap = SizedBox(height: layout.isCompact ? 36 : 56);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...head,
        // A wide window has the words and the pictures side by side, so no half of it is empty.
        if (layout.isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[...facts, gap, ...story],
                ),
              ),
              const SizedBox(width: 56),
              Expanded(
                flex: 6,
                // With no screens of its own, the icon fills that side.
                child: screensOf(app).isNotEmpty
                    ? _Screens(app: app)
                    : Center(
                        child: AppIcon(
                          app.icon,
                          size: 240,
                          ground: appGround(app.id, project),
                        ),
                      ),
              ),
            ],
          )
        else ...<Widget>[...facts, gap, _Screens(app: app), gap, ...story],
      ],
    );
  }
}

/// The poster cards of the app, two beside each other on a phone and up to four on a wide window.
class _Screens extends StatelessWidget {
  const _Screens({required this.app});

  final PlayListing app;

  @override
  Widget build(BuildContext context) {
    final screens = screensOf(app);
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 16.0;
        final layout = context.layout;
        final columns = layout.isCompact
            ? 2
            : (layout.isWide ? screens.length.clamp(1, 3) : 4);
        final width = math.min(
          300.0,
          (box.maxWidth - gap * (columns - 1)) /
              math.max(math.min(columns, screens.length), 1),
        );
        return SizedBox(
          width: box.maxWidth,
          child: Wrap(
            alignment: layout.isWide ? WrapAlignment.end : WrapAlignment.start,
            spacing: gap,
            runSpacing: gap,
            children: <Widget>[
              for (final screen in screens) PosterShot(screen, width: width),
            ],
          ),
        );
      },
    );
  }
}
