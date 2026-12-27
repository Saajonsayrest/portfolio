import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../content/site.dart';
import '../../design/breakpoints.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../shell/page_scaffold.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/heading.dart';
import '../../widgets/reveal.dart';
import '../../widgets/text_link.dart';
import 'about_header.dart';
import 'reading.dart';

/// `/about/`: who I am, the four roles, the skills, the degree, the research questions and the
/// final year project, the languages, and where else to find me.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      children: <Widget>[
        const AboutHeader(),
        const _Summary(),
        const _Experience(),
        const _Skills(),
        const _EducationPart(),
        const _Research(),
        const _LanguagesAndLinks(),
        SizedBox(height: context.layout.sectionPadding),
      ],
    );
  }
}

/// Who I am, for reading. The first paragraph is large, like the opening of an article. The other two
/// stand under it on the two columns of the page. The longer one has the wider column, so both end at
/// about the same height.
class _Summary extends StatelessWidget {
  const _Summary();

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final c = context.colors;
    final calm = context.type.lede.copyWith(
      fontSize: fluid(layout.width, 17.5, 21),
      height: 1.58,
      color: c.textMuted,
    );
    Widget paragraph(String text) => BalancedText(text, style: calm);

    return ReadingPart(
      xray: Xray.aboutSummary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Reveal(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: BalancedText(
                summary.first,
                style: context.type.lede.copyWith(
                  fontSize: fluid(layout.width, 24, 42),
                  height: 1.26,
                  letterSpacing: fluid(layout.width, -0.1, -0.5),
                  color: c.text,
                  fontVariations: const <FontVariation>[
                    FontVariation('wght', 560),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: layout.isCompact ? 28 : (layout.isMedium ? 40 : 56)),
          ReadingRow(
            line: false,
            space: 0,
            stackedGap: 20,
            lead: paragraph(summary[1]),
            child: paragraph(summary[2]),
          ),
        ],
      ),
    );
  }
}

/// What the left column says: when, and where. As large as the title beside it, but lighter, so the
/// title still comes first.
class _Lead extends StatelessWidget {
  const _Lead(this.when, {this.where});

  final String when;
  final String? where;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final where = this.where;
    final compact = context.layout.isCompact;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          when,
          style: compact
              ? type.label.copyWith(color: context.colors.text)
              : type.h3.copyWith(
                  fontVariations: const <FontVariation>[
                    FontVariation('wght', 480),
                  ],
                ),
        ),
        if (where != null) ...<Widget>[
          SizedBox(height: compact ? 0 : 8),
          Text(heldTogether(where), style: type.small),
        ],
      ],
    );
  }
}

/// The link to an employer or a school.
TextStyle _linkStyle(BuildContext context) => context.type.body.copyWith(
  color: context.colors.accent,
  fontVariations: const <FontVariation>[FontVariation('wght', 600)],
);

// ---------------------------------------------------------------------------------------------

class _Experience extends StatelessWidget {
  const _Experience();

  @override
  Widget build(BuildContext context) {
    return ReadingPart(
      xray: Xray.aboutExperience,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Reveal(child: PartTitle(AboutCopy.experience)),
          SizedBox(height: context.layout.isCompact ? 20 : 32),
          for (final role in experience)
            ReadingRow(
              lead: _Lead(role.period, where: role.place),
              child: _Role(role: role),
            ),
        ],
      ),
    );
  }
}

class _Role extends StatelessWidget {
  const _Role({required this.role});

  final Experience role;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final url = role.companyUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Heading(level: 3, child: Text(role.role, style: type.h3)),
        if (url != null)
          TextLink(
            label: role.company,
            href: url,
            arrow: true,
            style: _linkStyle(context),
          )
        else
          // As tall as a link, so the points start at the same place in every role.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Text(
              role.company,
              style: _linkStyle(context).copyWith(color: context.colors.text),
            ),
          ),
        const SizedBox(height: 8),
        Points(role.bullets),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------

class _Skills extends StatelessWidget {
  const _Skills();

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final compact = context.layout.isCompact;
    return ReadingPart(
      xray: Xray.aboutSkills,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Reveal(child: PartTitle(AboutCopy.skills)),
          SizedBox(height: compact ? 20 : 32),
          for (final skill in skills)
            ReadingRow(
              space: compact ? 18 : 22,
              stackedGap: 4,
              onOneLine: true,
              lead: Text(skill.area, style: type.h3),
              child: Text(heldTogether(skill.items), style: type.body),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------

class _EducationPart extends StatelessWidget {
  const _EducationPart();

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return ReadingPart(
      xray: Xray.aboutEducation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Reveal(child: PartTitle(AboutCopy.education)),
          SizedBox(height: context.layout.isCompact ? 20 : 32),
          ReadingRow(
            lead: _Lead(education.period, where: education.place),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Heading(
                  level: 3,
                  child: Text(education.degree, style: type.h3),
                ),
                Wrap(
                  spacing: 24,
                  children: <Widget>[
                    TextLink(
                      label: education.school,
                      href: education.schoolUrl,
                      arrow: true,
                      style: _linkStyle(context),
                    ),
                    TextLink(
                      label: education.university,
                      href: education.universityUrl,
                      arrow: true,
                      style: _linkStyle(context),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  heldTogether(education.note),
                  style: type.body.copyWith(color: context.colors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------

/// The questions, the first one larger because it is the one for graduate work, and the project
/// that came before them.
class _Research extends StatelessWidget {
  const _Research();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final compact = context.layout.isCompact;
    final project = research.project;
    final title = PartTitle(
      AboutCopy.research,
      lines: compact ? null : AboutCopy.research.split(' '),
    );
    return ReadingPart(
      xray: Xray.aboutResearch,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ReadingRow(
            line: false,
            space: 0,
            stackedGap: 20,
            lead: title,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  heldTogether(research.interests.first),
                  style: type.lede.copyWith(color: c.text),
                ),
                for (final interest in research.interests.skip(1))
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Text(heldTogether(interest), style: type.body),
                  ),
              ],
            ),
          ),
          SizedBox(height: compact ? 32 : 48),
          ReadingRow(
            lead: _Lead(AboutCopy.finalYear, where: project.context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Heading(level: 3, child: Text(project.name, style: type.h3)),
                const SizedBox(height: 14),
                Points(project.bullets),
                const SizedBox(height: 20),
                Text(
                  project.stack.join(', '),
                  style: _linkStyle(context).copyWith(color: c.text),
                ),
                const SizedBox(height: 4),
                Text(
                  '${AboutCopy.supervisor}. ${project.supervisor}',
                  style: type.small,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------

/// Two short lists, each beside its title, on the same two columns as the rows above.
class _LanguagesAndLinks extends StatelessWidget {
  const _LanguagesAndLinks();

  static const List<String> _shown = <String>['LinkedIn', 'GitHub'];

  /// The address without `https://`, the way it is written on paper.
  static String _address(String url) {
    final uri = Uri.parse(url);
    return '${uri.host}${uri.path}';
  }

  @override
  Widget build(BuildContext context) {
    final compact = context.layout.isCompact;
    return ReadingPart(
      xray: Xray.aboutLinks,
      child: Column(
        children: <Widget>[
          _ShortList(
            title: AboutCopy.languages,
            rows: <Widget>[
              for (final language in languages)
                _NameAndValue(
                  name: language.name,
                  child: Text(language.level, style: context.type.body),
                ),
            ],
          ),
          SizedBox(height: compact ? 56 : 72),
          _ShortList(
            title: AboutCopy.elsewhere,
            rows: <Widget>[
              for (final link in profileLinks)
                if (_shown.contains(link.label))
                  // A phone has no room for the address on one line, so the name is the link.
                  if (compact)
                    TextLink(
                      label: link.label,
                      href: link.url,
                      arrow: true,
                      style: _linkStyle(context),
                    )
                  else
                    _NameAndValue(
                      name: link.label,
                      child: TextLink(
                        label: _address(link.url),
                        semanticLabel: '${link.label}, ${_address(link.url)}',
                        href: link.url,
                        arrow: true,
                        style: _linkStyle(context),
                      ),
                    ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A title and a few short rows, with a thin line between two rows.
class _ShortList extends StatelessWidget {
  const _ShortList({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return ReadingRow(
      line: false,
      space: 0,
      stackedGap: 8,
      lead: PartTitle(title),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final (i, row) in rows.indexed)
            Container(
              constraints: const BoxConstraints(minHeight: 60),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : Border(top: BorderSide(color: context.colors.line)),
              ),
              child: row,
            ),
        ],
      ),
    );
  }
}

class _NameAndValue extends StatelessWidget {
  const _NameAndValue({required this.name, required this.child});

  final String name;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return Row(
      children: <Widget>[
        SizedBox(
          width: 104 * scale,
          child: Text(
            name,
            style: _linkStyle(context).copyWith(color: context.colors.text),
          ),
        ),
        Expanded(
          child: Align(alignment: Alignment.centerLeft, child: child),
        ),
      ],
    );
  }
}
