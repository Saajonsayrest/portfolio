import 'package:flutter/material.dart';

import '../content/app_stories.dart';
import '../content/copy.dart';
import '../content/profile.dart';
import '../design/project_colour.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import 'app_icon.dart';
import 'glass_drop.dart';
import 'pressable.dart';
import 'site_link.dart';

/// One app by its `id`: what it is called, its icon and where it leads. An app that is not in a
/// store yet leads to its project and says so.
typedef NamedApp = ({
  String name,
  String icon,
  String href,
  String? status,
  Color colour,
});

NamedApp namedApp(String id) {
  for (final app in playListings) {
    if (app.id == id) {
      return (
        name: app.name,
        icon: app.icon,
        href: app.path,
        status: null,
        colour: appGround(app.id, projectOf(app)),
      );
    }
  }
  final project = projectBySlug(id)!;
  return (
    name: HomeCopy.cards[id]?.name ?? project.name,
    icon: project.icon!,
    href: project.path,
    status: project.status,
    colour: projectGround(project),
  );
}

/// An app as its icon and its name, with the one glass drop of the site around both.
class AppChip extends StatelessWidget {
  const AppChip(this.id, {this.size = 40, super.key});

  final String id;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final app = namedApp(id);
    final status = app.status;
    const radius = 18.0;
    return SiteLink(
      href: app.href,
      focusRadius: radius,
      alignment: Alignment.centerLeft,
      builder: (context, states) => GlassHover(
        on: states.active || states.pressed,
        drop: GlassDrop.on(c, radius: radius),
        child: PressMotion(
          states: states,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AppIcon(app.icon, size: size, ground: app.colour),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(app.name, style: type.label.copyWith(color: c.text)),
                      if (status != null)
                        Text(
                          status,
                          style: type.small.copyWith(
                            fontSize: 13,
                            height: 1.35,
                          ),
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
  }
}

/// Shows the icon and the name over an icon that stands alone, under a pointer or a long press.
class AppTip extends StatelessWidget {
  const AppTip({
    required this.name,
    required this.icon,
    required this.child,
    super.key,
  });

  final String name;
  final String icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ground = c.bg;
    return Tooltip(
      // The link under it says the name already.
      excludeFromSemantics: true,
      preferBelow: false,
      verticalOffset: 38,
      padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
      decoration: BoxDecoration(
        color: Color.lerp(ground, Colors.white, 0.86),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x38000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      richMessage: WidgetSpan(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppIcon(icon, size: 28, ground: Colors.white),
            const SizedBox(width: 8),
            Text(
              name,
              style: context.type.label.copyWith(color: SiteColors.ink),
            ),
          ],
        ),
      ),
      child: child,
    );
  }
}
