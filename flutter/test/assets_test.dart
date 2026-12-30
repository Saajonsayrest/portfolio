import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/design/licenses.dart';
import 'package:sajon_portfolio/design/typography.dart';

// Guards the font budget in plan/03-architecture.md and the licence files the build ships.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const fonts = <String, String>{
    kDisplayFamily: 'assets/fonts/Anybody-Variable.ttf',
    kTextFamily: 'assets/fonts/Figtree-Variable.ttf',
  };

  /// Every file in [folder] with this [ending], in order of name.
  List<String> filesIn(String folder, String ending) => <String>[
    for (final entry in Directory(folder).listSync())
      if (entry.path.endsWith(ending)) entry.path,
  ]..sort();

  test('the two fonts of the site are the only ones, within 500 KB', () {
    expect(filesIn('assets/fonts', '.ttf'), fonts.values.toList());
    final total = fonts.values
        .map((path) => File(path).lengthSync())
        .reduce((a, b) => a + b);
    expect(total, lessThanOrEqualTo(500 * 1024));
  });

  test(
    'pubspec.yaml names each font once, under the family the code asks for',
    () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final named = <String, String>{
        for (final match in RegExp(
          r'- family: (\S+)\s+fonts:\s+- asset: (\S+)',
        ).allMatches(pubspec))
          match.group(1)!: match.group(2)!,
      };
      // Without a family called Roboto, Flutter would put its own Roboto file into the build.
      expect(named.remove('Roboto'), fonts[kTextFamily]);
      expect(named, fonts);
      expect(
        'asset: assets/fonts/'.allMatches(pubspec).length,
        fonts.length + 1,
      );
    },
  );

  test(
    'every font has its licence text next to it, and nothing else is there',
    () {
      final files = filesIn('assets/fonts/licenses', '.txt');
      expect(files, <String>[
        for (final family in fonts.keys)
          'assets/fonts/licenses/OFL-$family.txt',
      ]);
      for (final path in files) {
        expect(
          File(path).readAsStringSync(),
          contains('SIL OPEN FONT LICENSE'),
          reason: path,
        );
      }
    },
  );

  testWidgets('the licence page of the app shows both font licences', (
    tester,
  ) async {
    registerFontLicences();
    final found = <String>{};
    // Reading the files happens outside the test clock.
    await tester.runAsync(() async {
      await for (final entry in LicenseRegistry.licenses) {
        found.addAll(entry.packages);
      }
    });
    expect(found, containsAll(fonts.keys));
  });
}
