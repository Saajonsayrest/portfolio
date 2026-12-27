import 'package:flutter/material.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/site.dart';
import 'package:sajon_portfolio/design/breakpoints.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/project_colour.dart';
import 'package:sajon_portfolio/design/shape.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/design/typography.dart';
import 'package:sajon_portfolio/widgets/buttons.dart';
import 'package:sajon_portfolio/widgets/glass.dart';
import 'package:sajon_portfolio/widgets/stretch_title.dart';
import 'package:sajon_portfolio/widgets/text_link.dart';

/// One page that shows the whole design system at once: a stretched title, the colours, the type
/// scale, the ground of every project, a tile, glass, the buttons and the links. Only the golden
/// test uses it, so the design can be reviewed without any real page. The words in it are a type
/// sample, not site copy.
class DesignSpecimen extends StatelessWidget {
  const DesignSpecimen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final layout = context.layout;

    Widget group(String name, Widget child) => Padding(
      padding: EdgeInsets.fromLTRB(
        layout.sidePadding,
        0,
        layout.sidePadding,
        layout.isCompact ? 40 : 56,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(name, style: type.label.copyWith(color: c.accent)),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );

    final swatches = <(String, Color)>[
      ('bg', c.bg),
      ('surface', c.surface),
      ('surfaceHigh', c.surfaceHigh),
      ('line', c.line),
      ('text', c.text),
      ('textMuted', c.textMuted),
      ('textFaint', c.textFaint),
      ('accent', c.accent),
      ('onAccent', c.onAccent),
      ('button', c.button),
      ('onButton', c.onButton),
      ('pop', c.pop),
      ('onPop', c.onPop),
      ('band', c.band),
      ('onBand', c.onBand),
      ('love', c.love),
      ('danger', c.danger),
      ('success', c.success),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        GroundBlock(
          color: c.heroGround,
          child: Padding(
            padding: EdgeInsets.all(layout.sidePadding),
            child: StretchTitle(
              lines: const <String>['Every line', 'ends at', 'the same edge'],
              size: type.display.fontSize!,
            ),
          ),
        ),
        SizedBox(height: layout.isCompact ? 40 : 56),
        group(
          'Colour',
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              for (final (name, colour) in swatches)
                SizedBox(
                  width: 118,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        height: 56,
                        decoration: BoxDecoration(
                          color: colour,
                          borderRadius: BorderRadius.circular(Corners.small),
                          border: Border.all(color: c.line),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(name, style: type.small.copyWith(color: c.text)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        group(
          'Type scale',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Page title', style: type.pageTitle),
              const SizedBox(height: 16),
              Text('Section heading', style: type.h2),
              const SizedBox(height: 16),
              Text('Small heading', style: type.h3),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: kMeasure),
                child: Text(site.description, style: type.lede),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: kMeasure),
                child: Text(site.tagline, style: type.body),
              ),
              const SizedBox(height: 16),
              Text('Small text for notes and meta', style: type.small),
              const SizedBox(height: 16),
              Text('A label with 0123456789', style: type.label),
            ],
          ),
        ),
        group('Buttons and links', const _Controls()),
        group(
          'A tile and a pane of glass',
          Wrap(
            spacing: 24,
            runSpacing: 24,
            children: <Widget>[
              Container(
                width: 240,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(Corners.tile),
                  boxShadow: Shadows.soft(),
                ),
                child: Text('A tile that can be tapped', style: type.body),
              ),
              Glass(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 18,
                  ),
                  child: Text('Glass that floats', style: type.body),
                ),
              ),
            ],
          ),
        ),
        // Every ground with the words, the buttons and the links it gives to what stands on it.
        for (final (i, project) in projects.indexed)
          GroundBlock(
            color: projectGround(project),
            topGap: i == 0,
            child: Padding(
              padding: EdgeInsets.all(layout.sidePadding),
              child: Builder(
                builder: (context) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(project.name, style: context.type.h2),
                    const SizedBox(height: 8),
                    Text(project.headline, style: context.type.lede),
                    const SizedBox(height: 20),
                    const _Controls(),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        PrimaryButton(label: 'Start a project', onPressed: () {}),
        PrimaryButton(label: 'Small', small: true, onPressed: () {}),
        GhostButton(label: 'See my work', onPressed: () {}),
        const TextLink(label: 'All work', href: '/work/', arrow: true),
      ],
    );
  }
}
