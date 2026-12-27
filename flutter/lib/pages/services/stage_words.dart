import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../content/routes.dart';
import '../../design/motion.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/site_link.dart';
import '../../widgets/text_link.dart';
import 'stage_tabs.dart';

/// What belongs to one service: a sentence, the real apps where he did it, and the link that starts
/// a project of this kind. A screen reader gets the full text of the service with the sentence.
class StageWords extends StatelessWidget {
  const StageWords({required this.service, required this.style, super.key});

  final Service service;

  /// Of the sentence.
  final TextStyle style;

  static const double _afterText = 14;
  static const double _afterApps = 6;

  /// The height the longest of the six needs in [width]. Every one of them gets it, so nothing on
  /// the stage moves up or down when another service is picked.
  static double heightFor(
    double width, {
    required TextStyle style,
    required TextStyle small,
    required TextStyle button,
    required TextScaler scaler,
  }) {
    // The link as TextLink draws it: 12 around the words, and the arrow with its space behind them.
    // With very large text the words take two lines.
    final link = _heightOf(
      ServicesCopy.start,
      button,
      math.max(1, width - scaler.scale(18) - 11),
      scaler,
    );
    var words = 0.0;
    var apps = 0.0;
    for (final service in services) {
      words = math.max(
        words,
        _heightOf(ServicesCopy.short[service.id]!, style, width, scaler),
      );
      apps = math.max(apps, _Proof.heightFor(service, width, small, scaler));
    }
    return words + _afterText + apps + _afterApps + math.max(48, link + 12);
  }

  static double _heightOf(
    String text,
    TextStyle style,
    double width,
    TextScaler scaler,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.tabPanel,
      label: stageName(service),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            label:
                '${ServicesCopy.short[service.id]} ${service.body} '
                '${ServicesCopy.stack} ${service.stack.join(', ')}.',
            excludeSemantics: true,
            child: BalancedText(ServicesCopy.short[service.id]!, style: style),
          ),
          const SizedBox(height: _afterText),
          _Proof(service: service),
          const SizedBox(height: _afterApps),
          TextLink(
            label: ServicesCopy.start,
            semanticLabel: '${ServicesCopy.start}, ${stageName(service)}',
            href: '$contactPath?type=${service.briefType}',
            arrow: true,
            style: context.type.button,
          ),
        ],
      ),
    );
  }
}

/// The apps where he did this kind of work, as they look on a phone: the icon and the name.
class _Proof extends StatelessWidget {
  const _Proof({required this.service});

  final Service service;

  static const double _icon = 48;
  static const double _beside = 10;
  static const double _gap = 22;
  static const double _between = 10;

  static List<Project> _apps(Service service) => <Project>[
    for (final slug in service.proof) ?projectBySlug(slug),
  ];

  static String _name(Project app) =>
      HomeCopy.cards[app.slug]?.name ?? app.name;

  static TextStyle _nameStyle(TextStyle small) => small.copyWith(
    height: 1.2,
    fontVariations: const <FontVariation>[FontVariation('wght', 700)],
  );

  /// So tight that a name with a status of two lines is no taller than the icon.
  static TextStyle _statusStyle(TextStyle small) => small.copyWith(height: 1.1);

  /// In a narrow place a status ("In development, not released yet") breaks after its comma, so the
  /// next app still fits beside it.
  static String _status(Project app, double width) {
    final status = app.status!;
    return width < 460 ? status.replaceFirst(', ', ',\n') : status;
  }

  /// The same steps as the layout below, so the room is known before anything is drawn.
  static double heightFor(
    Service service,
    double width,
    TextStyle small,
    TextScaler scaler,
  ) {
    var height = 0.0;
    var line = 0.0;
    var used = 0.0;
    for (final app in _apps(service)) {
      final name = TextPainter(
        text: TextSpan(
          children: <InlineSpan>[
            TextSpan(text: _name(app), style: _nameStyle(small)),
            if (app.status != null)
              TextSpan(
                text: '\n${_status(app, width)}',
                style: _statusStyle(small),
              ),
          ],
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: math.max(1, width - _icon - _beside));
      final (wide, tall) = (
        _icon + _beside + name.width.ceilToDouble(),
        math.max(_icon, name.height),
      );
      name.dispose();
      if (used > 0 && used + _gap + wide > width) {
        height += line + _between;
        line = 0;
        used = 0;
      }
      used += (used > 0 ? _gap : 0) + wide;
      line = math.max(line, tall);
    }
    return height + line;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Wrap(
      spacing: _gap,
      runSpacing: _between,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        for (final app in _apps(service))
          _AppLink(
            app: app,
            status: app.status == null ? null : _status(app, box.maxWidth),
          ),
      ],
    ),
  );
}

class _AppLink extends StatelessWidget {
  const _AppLink({required this.app, required this.status});

  final Project app;

  /// As it is drawn, with its line break.
  final String? status;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final small = context.type.small;
    final still = Motion.reduced(context);
    final name = _Proof._name(app);
    final status = this.status;
    return SiteLink(
      href: app.path,
      semanticLabel: status == null ? name : '$name, ${app.status}',
      alignment: Alignment.centerLeft,
      focusRadius: 14,
      builder: (context, states) => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // A hover lifts the icon a little, a press lets it sink.
          AnimatedSlide(
            offset: Offset(
              0,
              states.active && !states.pressed && !still ? -0.06 : 0,
            ),
            duration: Motion.fast,
            curve: Motion.standard,
            child: AppIcon(app.icon!, size: _Proof._icon, ground: c.bg),
          ),
          const SizedBox(width: _Proof._beside),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  name,
                  style: _Proof._nameStyle(small).copyWith(
                    color: c.text,
                    decoration: states.active
                        ? TextDecoration.underline
                        : TextDecoration.none,
                    decorationColor: c.text,
                  ),
                ),
                if (status != null)
                  Text(status, style: _Proof._statusStyle(small)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
