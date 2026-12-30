import 'package:flutter/material.dart';

import '../../content/app_stories.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/project_colour.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/glass.dart';
import '../../widgets/glass_drop.dart';
import '../../widgets/heading.dart';
import '../../widgets/pressable.dart';
import '../../widgets/responsive.dart';
import '../../widgets/screen_shot.dart';
import '../../widgets/site_link.dart';

/// All apps of one project at a glance: for each its screen, its installs and what I did on it. A
/// tap opens the screen of the app.
class AppCards extends StatelessWidget {
  const AppCards({required this.project, super.key});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    // An app with no screens of its own comes last.
    final all = listingsOf(project);
    final apps = <PlayListing>[
      ...all.where((app) => screensOf(app).isNotEmpty),
      ...all.where((app) => screensOf(app).isEmpty),
    ];
    return SiteContainer(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: layout.sectionPadding / 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Heading(level: 2, child: Text('Every app', style: context.type.h2)),
            const SizedBox(height: 8),
            Text(
              'Tap one to see its screens and get it from the store.',
              style: context.type.lede,
            ),
            const SizedBox(height: 28),
            LayoutBuilder(
              builder: (context, box) {
                const gap = 16.0;
                final columns = box.maxWidth >= 760 ? 2 : 1;
                final width = (box.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: <Widget>[
                    for (final (i, app) in apps.indexed)
                      SizedBox(
                        // A last card without a neighbour takes the whole line.
                        width: i == apps.length - 1 && i % columns == 0
                            ? box.maxWidth
                            : width,
                        child: _AppCard(app: app),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AppCard extends StatelessWidget {
  const _AppCard({required this.app});

  final PlayListing app;

  @override
  Widget build(BuildContext context) {
    final colour = appGround(app.id, projectOf(app));
    const radius = Corners.tile;
    return SiteLink(
      href: app.path,
      semanticLabel:
          '${app.name}, ${app.installs} installs. Opens the page of the app.',
      focusRadius: radius,
      builder: (context, states) => PressMotion(
        states: states,
        child: Theme(
          data: Theme.of(context).copyWith(
            extensions: <ThemeExtension<dynamic>>[SiteColors.on(colour)],
          ),
          child: Builder(
            builder: (context) {
              final c = context.colors;
              final type = context.type;
              final narrow = context.layout.isCompact;
              return DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      Color.lerp(colour, Colors.white, 0.08)!,
                      Color.lerp(colour, Colors.black, 0.2)!,
                    ],
                  ),
                ),
                child: DecoratedBox(
                  decoration: GlassLight(
                    radius: radius,
                    shine: GlassLight.of(c),
                  ),
                  child: GlassHover(
                    on: states.active,
                    drop: GlassDrop.on(c, radius: radius),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // An app with the screens of another one has only its icon.
                          if (screensOf(app).isNotEmpty) ...<Widget>[
                            PosterShot(
                              screensOf(app).first,
                              width: narrow ? 104 : 150,
                            ),
                            const SizedBox(width: 18),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                AppIcon(app.icon, size: 52, ground: colour),
                                const SizedBox(height: 12),
                                Text(app.name, style: type.h3),
                                Text(
                                  '${app.installs} installs',
                                  style: type.small,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  didOf(app).first,
                                  style: narrow ? type.small : type.body,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
