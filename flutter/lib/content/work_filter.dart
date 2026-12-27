// Which projects the filter chips of /work/ show. PURE DART.
import 'copy.dart';
import 'profile.dart';

String _norm(String text) => text.toLowerCase().trim().replaceAll(' ', '-');

/// The term behind a `?f=` value of `/work/`, or an empty string (all projects) for a value
/// that is missing or is not one of the chips.
String filterTerm(String? param) {
  if (param == null) {
    return '';
  }
  final value = _norm(param);
  for (final (_, term) in WorkCopy.filters) {
    if (term.isNotEmpty && term == value) {
      return term;
    }
  }
  return '';
}

/// True when [project] belongs under [term]: its stack or its tags hold the term.
/// An empty term matches every project.
bool projectMatches(Project project, String term) {
  if (term.isEmpty) {
    return true;
  }
  final wanted = _norm(term);
  return project.tags.map(_norm).contains(wanted) ||
      project.stack.map(_norm).contains(wanted);
}

/// The projects to show for a `?f=` value, in the order of `projects`.
List<Project> filterProjects(String? param) {
  final term = filterTerm(param);
  return <Project>[
    for (final project in projects)
      if (projectMatches(project, term)) project,
  ];
}

/// The address of `/work/` with the chip for [term] chosen. No `?f=` for "All".
String workPathFor(String term) => term.isEmpty ? '/work/' : '/work/?f=$term';
