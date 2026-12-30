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

/// The order of the blocks of `/work/`: what catches the eye first, so the best looking screens and
/// the biggest numbers lead and the plain staff apps close (Sajon, 2026-12-30). Two neighbours never
/// share a colour.
const List<String> _showOrder = <String>[
  'wipray',
  'we-preach',
  'luminate',
  'smartsikshya',
  'classic-tech',
  'jeewit-bachan',
  'caro-tv-nepal',
  'ncash',
  'dealer-partner',
  'family-home',
  'classic-engine',
];

int _placeOf(Project project) {
  final at = _showOrder.indexOf(project.slug);
  return at < 0 ? _showOrder.length : at;
}

/// The blocks of `/work/`: [filterProjects], with Classic Tech's apps each on its own block and
/// Family Home among them, in [_showOrder].
List<Project> workBlocks(String? param) {
  final term = filterTerm(param);
  final shown = <Project>[
    for (final project in projects)
      for (final block
          in project.slug == 'classic-tech'
              ? classicBlocks
              : <Project>[project])
        if (projectMatches(block, term)) block,
  ];
  if (projectMatches(familyHome, term)) {
    shown.add(familyHome);
  }
  return shown..sort((a, b) => _placeOf(a).compareTo(_placeOf(b)));
}

/// The address of `/work/` with the chip for [term] chosen. No `?f=` for "All".
String workPathFor(String term) => term.isEmpty ? '/work/' : '/work/?f=$term';
