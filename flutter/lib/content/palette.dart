// What the command palette can find, and how it ranks it. PURE DART.
//
// Pages come from `mainNav`, projects from `projects`, so a new page or project shows up here
// with no edit. Only the five actions are listed by hand.
import 'copy.dart';
import 'fuzzy.dart';
import 'profile.dart';
import 'routes.dart';

enum PaletteKind { page, project, action }

/// The ids of the actions, so the palette widget and the tests name them the same way.
abstract final class PaletteActionId {
  static const String startProject = 'action:start-project';
  static const String copyEmail = 'action:copy-email';
  static const String switchTheme = 'action:switch-theme';
  static const String xray = 'action:xray';
  static const String downloadCv = 'action:download-cv';

  static const List<String> all = <String>[
    startProject,
    copyEmail,
    switchTheme,
    xray,
    downloadCv,
  ];
}

class PaletteEntry {
  const PaletteEntry({
    required this.id,
    required this.kind,
    required this.label,
    required this.hint,
    this.path,
    this.keywords = const <String>[],
  });

  /// `page:/work/`, `project:wipray` or one of [PaletteActionId].
  final String id;
  final PaletteKind kind;
  final String label;

  /// The small grey word on the right of the row.
  final String hint;

  /// Where a page or a project goes. Null for an action.
  final String? path;

  /// Other words that find this entry, such as `dark` for the theme switch.
  final List<String> keywords;
}

/// Every entry, pages first, then projects, then actions.
List<PaletteEntry> buildPaletteEntries() => <PaletteEntry>[
  const PaletteEntry(
    id: 'page:/',
    kind: PaletteKind.page,
    label: PaletteCopy.home,
    hint: PaletteCopy.kindPage,
    path: '/',
    keywords: <String>['start', 'front'],
  ),
  for (final item in mainNav)
    PaletteEntry(
      id: 'page:${item.path}',
      kind: PaletteKind.page,
      label: item.label,
      hint: PaletteCopy.kindPage,
      path: item.path,
      keywords: item.path == '/cv/'
          ? const <String>['resume', 'curriculum vitae']
          : const <String>[],
    ),
  for (final project in projects)
    PaletteEntry(
      id: 'project:${project.slug}',
      kind: PaletteKind.project,
      label: project.name,
      hint: PaletteCopy.kindProject,
      path: project.path,
      keywords: <String>[project.headline, ...project.tags, ...project.stack],
    ),
  const PaletteEntry(
    id: PaletteActionId.startProject,
    kind: PaletteKind.action,
    label: PaletteCopy.startProject,
    hint: PaletteCopy.startProjectHint,
    path: contactPath,
    keywords: <String>['contact', 'hire', 'brief', 'email', 'quote'],
  ),
  const PaletteEntry(
    id: PaletteActionId.copyEmail,
    kind: PaletteKind.action,
    label: PaletteCopy.copyEmail,
    hint: PaletteCopy.copyEmailHint,
    keywords: <String>['mail', 'address', 'clipboard'],
  ),
  const PaletteEntry(
    id: PaletteActionId.switchTheme,
    kind: PaletteKind.action,
    label: PaletteCopy.switchTheme,
    hint: PaletteCopy.switchThemeHint,
    keywords: <String>['dark', 'light', 'mode', 'colour', 'color'],
  ),
  const PaletteEntry(
    id: PaletteActionId.xray,
    kind: PaletteKind.action,
    label: PaletteCopy.xray,
    hint: PaletteCopy.xrayHint,
    keywords: <String>['built', 'widgets', 'debug', 'inspect', 'frame'],
  ),
  const PaletteEntry(
    id: PaletteActionId.downloadCv,
    kind: PaletteKind.action,
    label: PaletteCopy.downloadCv,
    hint: PaletteCopy.downloadCvHint,
    keywords: <String>['resume', 'pdf', 'curriculum vitae'],
  ),
];

/// Entries that match [query], best first. Equal scores keep the order of [entries]. An empty
/// query gives all of them. A match on the label counts for more than one on a keyword.
List<PaletteEntry> searchPalette(String query, {List<PaletteEntry>? entries}) {
  final all = entries ?? buildPaletteEntries();
  final scored = <(int, int, PaletteEntry)>[];
  for (var i = 0; i < all.length; i++) {
    final entry = all[i];
    final score = _bestScore(query, entry);
    if (score != null) {
      scored.add((score, i, entry));
    }
  }
  scored.sort((a, b) {
    final byScore = b.$1.compareTo(a.$1);
    return byScore != 0 ? byScore : a.$2.compareTo(b.$2);
  });
  return <PaletteEntry>[for (final (_, _, entry) in scored) entry];
}

int? _bestScore(String query, PaletteEntry entry) {
  int? best = fuzzyScore(query, entry.label);
  for (final keyword in entry.keywords) {
    final score = fuzzyScore(query, keyword);
    if (score != null) {
      // A keyword is a weaker hit than the name itself.
      final weaker = score - 250;
      if (best == null || weaker > best) {
        best = weaker;
      }
    }
  }
  return best;
}
