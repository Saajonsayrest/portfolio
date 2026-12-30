import 'package:flutter/widgets.dart';

import '../../content/profile.dart';
import '../../shell/page_scaffold.dart';
import '../../widgets/responsive.dart';
import '../../widgets/school_list.dart';
import '../apps/app_cards.dart';
import 'case_header.dart';
import 'case_next.dart';
import 'case_work.dart';

/// `/work/<slug>/`: one project in its own colour, with its screens, what I did on it, what it was
/// built with, a way to ask for something like it, and the projects after and before it.
class CaseStudyPage extends StatelessWidget {
  const CaseStudyPage({required this.project, super.key});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final shown = project.boards;
    return PageScaffold(
      children: <Widget>[
        CaseHeader(project: shown),
        // A project of several apps shows each of them first.
        if (listingsOf(project).length > 1) AppCards(project: project),
        if (project.slug == 'smartsikshya')
          const SiteContainer(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: SchoolList(),
            ),
          ),
        CaseWork(project: shown),
        CaseNeed(project: project),
        CaseNeighbours(project: project),
      ],
    );
  }
}
