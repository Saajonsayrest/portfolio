import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../shell/page_scaffold.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/glass.dart';
import '../../widgets/heading.dart';
import '../about/reading.dart';
import 'cv_header.dart';

export 'cv_header.dart' show cvUrl;

/// The skill areas the short CV lists, by name.
const List<String> _cvSkillAreas = <String>[
  'Cross-platform',
  'Languages',
  'Native and media',
  'Release and quality',
];

/// `/cv/`: the PDF to download, and the short version on the page so a reader need not open it.
class CvPage extends StatelessWidget {
  const CvPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      children: <Widget>[
        CvCover(
          sheet: (intro) => _Sheet(
            parts: <Widget>[
              if (intro != null)
                Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: context.layout.isCompact ? 24 : 32,
                  ),
                  child: intro,
                ),
              const _Roles(),
              const _CvEducation(),
              const _CvSkills(),
            ],
          ),
        ),
        SizedBox(height: context.layout.sectionPadding / 2),
      ],
    );
  }
}

/// The short CV on one large white sheet, like paper on a desk.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.parts});

  final List<Widget> parts;

  /// Space between the edge of the sheet and the words.
  static double padOf(SiteLayout layout) =>
      layout.isWide ? 56 : (layout.isCompact ? 20 : 40);

  /// Space between the sheet and the edge of the window.
  static double marginOf(SiteLayout layout) => layout.isWide
      ? (layout.width - layout.contentWidth) / 2
      : blockInset(layout);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final layout = context.layout;
    final pad = padOf(layout);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: marginOf(layout)),
      child: Glass.still(
        radius: Corners.block(layout),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: pad, vertical: pad / 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final (i, part) in parts.indexed) ...<Widget>[
                if (i > 0) Container(height: 1, color: c.line),
                part,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Roles extends StatelessWidget {
  const _Roles();

  @override
  Widget build(BuildContext context) {
    return _CvPart(
      xray: Xray.cvRoles,
      title: CvCopy.roles,
      rows: <Widget>[
        for (final role in experience)
          _CvRow(
            lead: role.period,
            title: role.role,
            line: '${role.company}, ${role.place}',
            // The first point says what the job was. The other ones are in the PDF and on About.
            text: role.bullets.first,
          ),
      ],
    );
  }
}

class _CvEducation extends StatelessWidget {
  const _CvEducation();

  @override
  Widget build(BuildContext context) {
    return _CvPart(
      xray: Xray.cvEducation,
      title: CvCopy.education,
      rows: <Widget>[
        _CvRow(
          lead: education.period,
          title: education.degree,
          line:
              '${education.school}, ${education.university}, ${education.place}',
          text: education.note,
        ),
      ],
    );
  }
}

class _CvSkills extends StatelessWidget {
  const _CvSkills();

  @override
  Widget build(BuildContext context) {
    return _CvPart(
      xray: Xray.cvSkills,
      title: CvCopy.topSkills,
      rows: <Widget>[
        for (final area in _cvSkillAreas)
          for (final skill in skills)
            if (skill.area == area) _CvRow(lead: skill.area, line: skill.items),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------

/// One part of the CV, set the way a printed CV is. Wide windows have three columns: the name of
/// the part, the period or the area, the text. All parts share them.
class _CvPart extends StatelessWidget {
  const _CvPart({required this.xray, required this.title, required this.rows});

  final XrayEntry xray;
  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final name = PartTitle(title, size: layout.isWide ? 40 : 36);
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final (i, row) in rows.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 20),
            child: row,
          ),
      ],
    );
    return XrayLabel(
      entry: xray,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: layout.isCompact ? 28 : 36),
        child: layout.isWide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // A little lower, so the tops of the large and the small letters meet.
                  Container(
                    width: layout.contentWidth * 0.2,
                    padding: const EdgeInsets.only(top: 5),
                    child: name,
                  ),
                  const SizedBox(width: 32),
                  Expanded(child: list),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[name, const SizedBox(height: 20), list],
              ),
      ),
    );
  }
}

/// A period or an area, and what belongs to it.
class _CvRow extends StatelessWidget {
  const _CvRow({required this.lead, required this.line, this.title, this.text});

  final String lead;

  /// The role or the degree.
  final String? title;
  final String line;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final title = this.title;
    final text = this.text;

    final when = Text(lead, style: type.label);
    final what = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (title != null)
          Heading(
            level: 3,
            child: Text(
              title,
              style: type.body.copyWith(
                height: 1.4,
                fontVariations: const <FontVariation>[
                  FontVariation('wght', 700),
                ],
              ),
            ),
          ),
        Text(heldTogether(line), style: type.small.copyWith(color: c.text)),
        if (text != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(heldTogether(text), style: type.small),
        ],
      ],
    );

    if (context.layout.isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[when, const SizedBox(height: 4), what],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        SizedBox(width: 176, child: when),
        const SizedBox(width: 32),
        Expanded(
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kMeasure),
              child: what,
            ),
          ),
        ),
      ],
    );
  }
}
