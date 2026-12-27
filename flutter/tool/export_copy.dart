// Writes the prose of every page to build/copy/<page>.md, so tool/check.sh can run the humanize
// meter on it. Prose only: sentences a visitor reads. Labels, button names and nav words are left out,
// because the meter scores sentences, not UI.
//
// Run from the flutter/ folder: dart run tool/export_copy.dart
import 'dart:io';

import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';

void main() {
  final pages = <String, List<String>>{
    // One paragraph per section of the page, in the order a visitor reads them.
    'home': <String>[
      '${HomeCopy.headline} ${HomeCopy.lede}',
      for (final card in HomeCopy.cards.values) card.line,
      for (final service in HomeCopy.services.values) service.body,
      ...HomeCopy.about,
      '${HomeCopy.ctaTitle} ${HomeCopy.ctaPlatformLine}',
    ],
    'work': <String>[
      WorkCopy.lede,
      WorkCopy.listingsLede,
      WorkCopy.emptyFilter,
    ],
    'services': <String>[
      ServicesCopy.lede,
      for (final service in services) '${service.title}. ${service.body}',
      // The words beside the live phone.
      ServicesCopy.demoLede,
      ...ServicesCopy.short.values,
    ],
    'about': <String>[
      ...summary,
      for (final role in experience) ...role.bullets,
      education.note,
      ...research.interests,
      research.english,
      ...research.project.bullets,
    ],
    'cv': <String>[CvCopy.lede, summary.first],
    'contact': <String>[
      ContactCopy.lede,
      ContactCopy.typeQuestion,
      ContactCopy.typeHelp,
      ContactCopy.platformQuestion,
      ContactCopy.timelineQuestion,
      ContactCopy.budgetQuestion,
      ContactCopy.budgetHelp,
      ContactCopy.messageHelp,
      ContactCopy.errorMessageShort,
      ContactCopy.errorMessageLong,
      ContactCopy.errorLink,
      ContactCopy.sentNote,
    ],
    'not-found': <String>[NotFoundCopy.line],
    for (final project in projects)
      'work-${project.slug}': <String>[
        '${project.headline}. ${project.context}.',
        ...project.bullets,
        CaseCopy.needTitle,
        CaseCopy.needLines[project.slug] ?? '',
      ],
    'meta': <String>[...routeDescriptions.values],
  };

  final folder = Directory('build/copy')..createSync(recursive: true);
  var count = 0;
  for (final entry in pages.entries) {
    final lines = entry.value
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty);
    File('${folder.path}/${entry.key}.md')
        .writeAsStringSync('${lines.join('\n\n')}\n');
    count++;
  }
  stdout.writeln('export_copy: wrote $count pages to ${folder.path}');
}
