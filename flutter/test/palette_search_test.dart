import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/fuzzy.dart';
import 'package:sajon_portfolio/content/palette.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/content/voice_rules.dart';

List<String> _ids(String query) =>
    searchPalette(query).map((entry) => entry.id).toList();

void main() {
  group('fuzzyScore', () {
    test('an empty query matches everything with no score', () {
      expect(fuzzyScore('', 'Anything'), 0);
      expect(fuzzyScore('   ', 'Anything'), 0);
    });

    test('no match gives null', () {
      expect(fuzzyScore('zzz', 'WiPray'), isNull);
      // The letters are there, but not in this order.
      expect(fuzzyScore('yw', 'WiPray'), isNull);
    });

    test('ignores case', () {
      expect(fuzzyScore('WIPRAY', 'wipray'), isNotNull);
      expect(fuzzyScore('wipray', 'WiPray'), fuzzyScore('WIPRAY', 'wipray'));
    });

    test('a run at the start beats a run inside a word, which beats gaps', () {
      final start = fuzzyScore('work', 'Work')!;
      final startOfWord = fuzzyScore('pro', 'Start a project')!;
      final inside = fuzzyScore('ork', 'Work')!;
      final gaps = fuzzyScore('wk', 'Work')!;
      expect(start, greaterThan(startOfWord));
      expect(startOfWord, greaterThan(inside));
      expect(inside, greaterThan(gaps));
    });

    test('letters in order with gaps still match', () {
      expect(fuzzyScore('wp', 'WiPray'), isNotNull);
      expect(fuzzyScore('flt', 'Flutter'), isNotNull);
    });

    test('every word of the query has to match', () {
      expect(fuzzyScore('start project', 'Start a project'), isNotNull);
      expect(fuzzyScore('start banana', 'Start a project'), isNull);
    });

    test('an earlier and tighter match scores higher', () {
      expect(
        fuzzyScore('pay', 'Pay')!,
        greaterThan(fuzzyScore('pay', 'Digital wallet and payments')!),
      );
      expect(
        fuzzyScore('abc', 'abcdef')!,
        greaterThan(fuzzyScore('abc', 'axbxcx')!),
      );
    });
  });

  group('the palette entries', () {
    final entries = buildPaletteEntries();

    test(
      'every page in the menu, every project and the five actions are in',
      () {
        final ids = entries.map((entry) => entry.id).toSet();
        expect(ids, contains('page:/'));
        for (final item in mainNav) {
          expect(ids, contains('page:${item.path}'));
        }
        for (final project in projects) {
          expect(ids, contains('project:${project.slug}'));
        }
        for (final id in PaletteActionId.all) {
          expect(ids, contains(id));
        }
        expect(
          entries.length,
          1 + mainNav.length + projects.length + PaletteActionId.all.length,
        );
      },
    );

    test(
      'ids are unique, and a page or project always has somewhere to go',
      () {
        expect(entries.map((e) => e.id).toSet().length, entries.length);
        for (final entry in entries) {
          if (entry.kind != PaletteKind.action) {
            expect(entry.path, isNotNull, reason: entry.id);
            expect(metaForPath(entry.path!), isNotNull, reason: entry.id);
          }
        }
      },
    );

    test('all the words the palette shows follow the voice rules', () {
      for (final entry in entries) {
        expect(voiceProblems(entry.label), isEmpty, reason: entry.label);
        expect(voiceProblems(entry.hint), isEmpty, reason: entry.hint);
      }
    });
  });

  group('searchPalette', () {
    test('an empty query gives every entry, in the listed order', () {
      expect(_ids(''), buildPaletteEntries().map((e) => e.id).toList());
    });

    test('a name finds its page first', () {
      expect(_ids('work').first, 'page:/work/');
      expect(_ids('abo').first, 'page:/about/');
    });

    test('a project is found by its name and by its letters', () {
      expect(_ids('wipray').first, 'project:wipray');
      // Letters in order: w, p, y. Only WiPray has all three.
      expect(_ids('wpy').first, 'project:wipray');
    });

    test('a keyword finds an action, but ranks under a name match', () {
      expect(_ids('dark').first, PaletteActionId.switchTheme);
      expect(_ids('resume'), contains(PaletteActionId.downloadCv));
      expect(_ids('resume'), contains('page:/cv/'));
      // The word "start" is a name for one action and only a keyword for Home.
      expect(_ids('start').first, PaletteActionId.startProject);
    });

    test('Download CV and the CV page both come up for cv', () {
      final ids = _ids('cv');
      expect(ids, contains('page:/cv/'));
      expect(ids, contains(PaletteActionId.downloadCv));
    });

    test('nothing matching gives an empty list', () {
      expect(_ids('qqqqzzzz'), isEmpty);
    });

    test('the palette words are part of the checked copy', () {
      final all = allCopyStrings().toSet();
      expect(all, contains(PaletteCopy.placeholder));
      expect(all, contains(PaletteCopy.empty));
      expect(all, contains(PaletteCopy.keysHint));
    });
  });
}
