// Runs after `flutter build web`. Writes one real HTML page per route into build/web, plus
// 404.html, sitemap.xml and robots.txt. Each page is web/index.html with its head tags and its
// readable shell filled in from lib/content/ (see lib/content/static_pages.dart).
//
// Safe to run twice. The first run saves the template to build/index.template.html, because it
// overwrites build/web/index.html with the Home page. A later run without a rebuild reads that copy.
//
// Run from the flutter/ folder: dart run tool/prerender.dart
import 'dart:io';

import 'package:sajon_portfolio/content/static_pages.dart';

const String _out = 'build/web';
const String _savedTemplate = 'build/index.template.html';

Never _fail(String message) {
  stderr.writeln('prerender: $message');
  exit(1);
}

void main() {
  final built = File('$_out/index.html');
  if (!built.existsSync()) {
    _fail('$_out/index.html is missing. Run `flutter build web` first.');
  }

  final current = built.readAsStringSync();
  final saved = File(_savedTemplate);
  final String template;
  if (current.contains(headMarker) && current.contains(shellMarker)) {
    // A fresh build. Remember the template for a second run.
    saved.parent.createSync(recursive: true);
    saved.writeAsStringSync(current);
    template = current;
  } else if (current.contains('<div id="shell">') && saved.existsSync()) {
    // Already prerendered. Start again from the template saved earlier.
    template = saved.readAsStringSync();
  } else {
    _fail(
      '$_out/index.html has neither the $headMarker and $shellMarker markers nor a saved '
      'template. Check web/index.html.',
    );
  }

  final files = buildStaticFiles(template);
  var bytes = 0;
  for (final entry in files.entries) {
    final file = File('$_out/${entry.key}');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(entry.value);
    bytes += file.lengthSync();
  }

  stdout.writeln('prerender: wrote ${files.length} files, $bytes bytes.');
  for (final name in files.keys) {
    stdout.writeln('  $name');
  }
}
