import 'package:flutter/material.dart';

import '../content/profile.dart';
import '../design/breakpoints.dart';
import '../design/shape.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import 'app_icon.dart';
import 'glass.dart';
import 'glass_drop.dart';
import 'heading.dart';
import 'pressable.dart';
import 'site_link.dart';

/// Every school listing of SmartSikshya, by name, on one pane of glass. A tile leads to the app's
/// page here, and on that page ([toStore]) to the school's own listing on Google Play.
class SchoolList extends StatelessWidget {
  const SchoolList({this.toStore = false, super.key});

  final bool toStore;

  static const String title = 'SmartSikshya, school by school';
  static const String line =
      'One multi-tenant app. Many schools use the SmartSikshya app itself, and six schools also have their own app, built from the same code.';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final compact = context.layout.isCompact;
    return Glass.still(
      radius: Corners.tile + 8,
      child: Padding(
        padding: EdgeInsets.all(compact ? 16 : 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Heading(level: 3, child: Text(title, style: type.h3)),
            const SizedBox(height: 8),
            Text(line, style: type.body.copyWith(color: c.textMuted)),
            SizedBox(height: compact ? 12 : 18),
            LayoutBuilder(
              builder: (context, box) {
                final columns = box.maxWidth >= 900
                    ? 3
                    : (box.maxWidth >= 560 ? 2 : 1);
                final width = (box.maxWidth / columns).floorToDouble();
                return Wrap(
                  children: <Widget>[
                    for (final school in schoolApps)
                      SizedBox(
                        width: width,
                        child: _School(school: school, toStore: toStore),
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

class _School extends StatelessWidget {
  const _School({required this.school, required this.toStore});

  final SchoolApp school;
  final bool toStore;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    const radius = 20.0;
    return SiteLink(
      href: toStore ? school.url : '/apps/smartsikshya/',
      semanticLabel: toStore
          ? '${school.name}. Get it on Google Play.'
          : '${school.name}. Opens the list of school apps.',
      minSize: Size.zero,
      focusRadius: radius,
      alignment: Alignment.centerLeft,
      builder: (context, PressStates states) => GlassHover(
        on: states.active || states.pressed,
        drop: GlassDrop.on(c, radius: radius),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: <Widget>[
              AppIcon(school.icon, size: 48, ground: c.surfaceHigh),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      school.name,
                      style: type.label.copyWith(color: c.text),
                    ),
                    if (toStore)
                      Text(
                        'Get it on Google Play',
                        style: type.small.copyWith(
                          fontSize: 13,
                          color: c.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
