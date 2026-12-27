import 'package:flutter/widgets.dart';

import '../../content/profile.dart';
import '../../shell/page_scaffold.dart';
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
    return PageScaffold(
      children: <Widget>[
        CaseHeader(project: project),
        CaseWork(project: project),
        CaseNeed(project: project),
        CaseNeighbours(project: project),
      ],
    );
  }
}
