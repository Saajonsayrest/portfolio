import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/breakpoints.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/heading.dart';
import '../../widgets/responsive.dart';
import '../../widgets/stack_chip.dart';

/// What I did on the project, one card for each thing, and what it was built with. The screens
/// stand over it in the header, each with its own words, so no screen is set beside words about
/// something else.
class CaseWork extends StatelessWidget {
  const CaseWork({required this.project, super.key});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final c = context.colors;
    const gap = 16.0;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: blockInset(layout),
        vertical: layout.sectionPadding * 0.6,
      ),
      child: SiteContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Heading(
              level: 2,
              child: Text(CaseCopy.did, style: context.type.h2),
            ),
            SizedBox(height: layout.isCompact ? 20 : 32),
            XrayLabel(
              entry: Xray.caseDid,
              child: LayoutBuilder(
                builder: (context, box) {
                  final count = project.bullets.length;
                  final most = box.maxWidth >= 960
                      ? 3
                      : (box.maxWidth >= 620 ? 2 : 1);
                  final columns = count < most ? count : most;
                  final width = columns == 0
                      ? box.maxWidth
                      : (box.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: <Widget>[
                      for (final bullet in project.bullets)
                        SizedBox(
                          width: width,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: c.text.withValues(alpha: 0.045),
                              borderRadius: BorderRadius.circular(Corners.tile),
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(
                                layout.isCompact ? 20 : 28,
                              ),
                              child: _Idea(bullet: bullet),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            SizedBox(height: layout.isCompact ? 40 : 56),
            _BuiltWith(project: project),
          ],
        ),
      ),
    );
  }
}

/// Splits a bullet after its first sentence. That sentence says what was done, and the rest, when
/// there is any, says how.
(String, String?) splitIdea(String bullet) {
  final end = bullet.indexOf('. ');
  return end < 0
      ? (bullet, null)
      : (bullet.substring(0, end + 1), bullet.substring(end + 2));
}

/// Keeps the last two words of a large line together, so no word stands alone on the last line.
/// Long words are left as they are, because a pair of them may not fit on a small phone.
String withoutLoneWord(String text) {
  final last = text.lastIndexOf(' ');
  final before = last < 1 ? -1 : text.lastIndexOf(' ', last - 1);
  return before < 0 || text.length - before > 19
      ? text
      : text.replaceRange(last, last + 1, '\u00A0');
}

/// One thing: its first sentence large, so the page can be read by these lines alone, and the rest
/// under it.
class _Idea extends StatelessWidget {
  const _Idea({required this.bullet});

  final String bullet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final (statement, rest) = splitIdea(bullet);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          withoutLoneWord(statement),
          style: type.h3.copyWith(fontSize: 21, height: 1.3),
        ),
        if (rest != null) ...<Widget>[
          const SizedBox(height: 10),
          Text(rest, style: type.body.copyWith(color: c.textMuted)),
        ],
      ],
    );
  }
}

/// The words of the stack, quiet, under what was built with them.
class _BuiltWith extends StatelessWidget {
  const _BuiltWith({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    return XrayLabel(
      entry: Xray.caseBuilt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Heading(
            level: 2,
            child: Text(CaseCopy.builtWith, style: context.type.h3),
          ),
          const SizedBox(height: 14),
          StackChips(project.stack),
        ],
      ),
    );
  }
}
