import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/design/breakpoints.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/project_colour.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/pages/case_study/case_header.dart';
import 'package:sajon_portfolio/pages/case_study/case_next.dart';
import 'package:sajon_portfolio/pages/case_study/case_screens.dart';
import 'package:sajon_portfolio/pages/case_study/case_study_page.dart';
import 'package:sajon_portfolio/pages/case_study/case_title.dart';
import 'package:sajon_portfolio/pages/case_study/case_work.dart';
import 'package:sajon_portfolio/widgets/heading.dart';
import 'package:sajon_portfolio/widgets/reveal.dart';
import 'package:sajon_portfolio/widgets/screen_shot.dart' show ScreenPicture;
import 'package:sajon_portfolio/widgets/sticky_box.dart'
    show RenderStickyBox, StickyBox;
import 'package:url_launcher/link.dart';

import 'support/pump_site.dart';

Set<String> _hrefs(WidgetTester tester) => tester
    .widgetList<Link>(find.byType(Link))
    .map((link) => link.uri.toString())
    .toSet();

/// Every picture of [project] that is drawn from its `screenshots`.
Finder _shotsOf(Project project) => find.byWidgetPredicate(
  (w) =>
      w is Image &&
      w.image is AssetImage &&
      project.boards.screenshots.contains((w.image as AssetImage).assetName),
  description: 'screens of ${project.name}',
);

ScrollPosition _page(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

/// Goes down the whole page, one step after the other, so every section is built and measured.
/// Gives back everything that went wrong, so one fault does not hide the next.
Future<List<String>> _walkDown(WidgetTester tester) async {
  final faults = <String>[];
  void look() {
    final Object? fault = tester.takeException();
    if (fault != null) {
      faults.add('$fault at ${_page(tester).pixels.round()} px down');
    }
    // A label that runs out of its one line loses words without any error.
    for (final element in find.byType(RichText).evaluate()) {
      final words = element.renderObject! as RenderParagraph;
      if (words.didExceedMaxLines) {
        faults.add('cut off: ${words.text.toPlainText()}');
      }
    }
  }

  look();
  final position = _page(tester);
  while (position.pixels < position.maxScrollExtent) {
    position.jumpTo(
      (position.pixels + 400).clamp(0, position.maxScrollExtent).toDouble(),
    );
    await tester.pump();
    look();
  }
  return faults;
}

void main() {
  group('what is on the page', () {
    for (final project in projects) {
      for (final width in <double>[390, 1280]) {
        testWidgets(
          '${project.slug} at ${width.toInt()}: facts, ideas, links',
          (tester) async {
            await pumpFullPage(tester, width: width, location: project.path);
            final header = find.byType(CaseHeader);
            Finder inHeader(String text) =>
                find.descendant(of: header, matching: find.text(text));

            expect(inHeader(project.headline), findsOneWidget);
            expect(inHeader(project.context), findsOneWidget);
            expect(inHeader(project.period), findsOneWidget);
            for (final fact in <String?>[project.installs, project.status]) {
              if (fact != null) {
                expect(inHeader(fact), findsOneWidget, reason: fact);
              }
            }

            // Every word of every bullet, its first sentence and the rest.
            final work = find.byType(CaseWork);
            for (final bullet in project.bullets) {
              final (statement, rest) = splitIdea(bullet);
              expect('$statement${rest == null ? '' : ' $rest'}', bullet);
              for (final part in <String?>[withoutLoneWord(statement), rest]) {
                if (part != null) {
                  expect(
                    find.descendant(of: work, matching: find.text(part)),
                    findsOneWidget,
                    reason: part,
                  );
                }
              }
            }
            for (final word in project.stack) {
              expect(
                find.descendant(of: work, matching: find.text(word)),
                findsOneWidget,
                reason: word,
              );
            }

            final hrefs = _hrefs(tester);
            final link = project.link;
            if (link != null) {
              expect(inHeader(link.label), findsOneWidget);
              expect(hrefs, contains(link.url));
            }
            expect(hrefs, contains('/work/'));
            expect(hrefs, contains('/contact/?type=${project.briefType}'));
            expect(
              find.text(CaseCopy.needLines[project.slug]!),
              findsOneWidget,
            );
            final index = projects.indexOf(project);
            final count = projects.length;
            expect(hrefs, contains(projects[(index + 1) % count].path));
            expect(hrefs, contains(projects[(index - 1 + count) % count].path));
          },
        );
      }

      testWidgets('${project.slug}: one h1 with the whole name', (
        tester,
      ) async {
        await pumpFullPage(tester, width: 1280, location: project.path);
        final h1 = find.byWidgetPredicate((w) => w is Heading && w.level == 1);
        expect(h1, findsOneWidget);
        expect(
          find.descendant(of: h1, matching: find.text(project.name)),
          findsOneWidget,
        );
      });

      testWidgets('${project.slug}: the line about its screens is true', (
        tester,
      ) async {
        for (final width in <double>[390, 820, 1280]) {
          await pumpFullPage(tester, width: width, location: project.path);
          final wanted = project.screenshots.isEmpty
              ? CaseCopy.noScreens
              : CaseCopy.screenNoteFor(project);
          for (final note in <String>[
            CaseCopy.noScreens,
            CaseCopy.screenNote,
            CaseCopy.screenNoteUnreleased,
          ]) {
            expect(
              find.text(note),
              note == wanted ? findsOneWidget : findsNothing,
              reason: '$note at $width',
            );
          }
          // No picture of another shape or size is invented for a project without screens.
          final own = find.descendant(
            of: find.byType(CaseHeader),
            matching: _shotsOf(project),
          );
          expect(
            own,
            project.screenshots.isEmpty ? findsNothing : findsWidgets,
          );
        }
      });

      testWidgets('${project.slug}: the blocks stand on the right colours', (
        tester,
      ) async {
        await pumpFullPage(tester, width: 1280, location: project.path);
        final index = projects.indexOf(project);
        final count = projects.length;
        final colours = tester
            .widgetList<GroundBlock>(
              find.descendant(
                of: find.byType(CaseStudyPage),
                matching: find.byType(GroundBlock),
              ),
            )
            .map((block) => block.color)
            .take(4)
            .toList();
        expect(colours, <Color>[
          projectGround(project),
          projectGround(project),
          projectGround(projects[(index + 1) % count]),
          projectGround(projects[(index - 1 + count) % count]),
        ]);
      });
    }

    testWidgets('We Preach says it is not released on every page it is on', (
      tester,
    ) async {
      final project = projectBySlug('we-preach')!;
      final index = projects.indexOf(project);
      final count = projects.length;
      for (final width in <double>[360, 820, 1280]) {
        for (final page in <Project>[
          project,
          projects[(index + 1) % count],
          projects[(index - 1 + count) % count],
        ]) {
          await pumpFullPage(tester, width: width, location: page.path);
          expect(
            find.text(project.status!),
            findsOneWidget,
            reason: '${page.slug} at $width',
          );
        }
      }
    });

    testWidgets('on a phone "not released yet" stands above the screens', (
      tester,
    ) async {
      final project = projectBySlug('we-preach')!;
      await pumpSite(
        tester,
        size: const Size(390, 844),
        location: project.path,
      );
      expect(
        tester.getBottomLeft(find.text(project.status!)).dy,
        lessThan(tester.getTopLeft(find.byType(CaseShot).first).dy),
      );
    });

    testWidgets('the next and the previous project have a clear label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpFullPage(tester, width: 1280, location: '/work/wipray/');
      expect(
        find.bySemanticsLabel(
          'Next project, We Preach. Media streaming platform. '
          'In development, not released yet.',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Previous project, NCash. Digital wallet and payments.',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(CaseCopy.back), findsOneWidget);
      handle.dispose();
    });

    testWidgets('a click on the next project opens it', (tester) async {
      final router = await pumpFullPage(
        tester,
        width: 1280,
        location: '/work/wipray/',
      );
      final next = find.descendant(
        of: find.byType(CaseNeighbours),
        matching: find.text('Media streaming platform'),
      );
      await tester.tap(next);
      await settleAfterLink(tester);
      expect(locationOf(router), '/work/we-preach');
    });
  });

  group('names and words', () {
    test('a long name breaks near its middle, a short one never', () {
      expect(nameLines('NCash'), ['NCash']);
      expect(nameLines('SmartSikshya'), ['SmartSikshya']);
      expect(nameLines('We Preach'), ['We Preach']);
      expect(nameLines('Classic Tech app portfolio'), [
        'Classic Tech',
        'app portfolio',
      ]);
      expect(nameLines('Luminate and Jeewit Bachan'), [
        'Luminate and',
        'Jeewit Bachan',
      ]);
      expect(nameLines('Abcdefghijklmnopqrst'), ['Abcdefghijklmnopqrst']);
    });

    test('an idea splits after its first sentence and loses no word', () {
      expect(splitIdea('One. Two. Three.'), ('One.', 'Two. Three.'));
      expect(splitIdea('Only one.'), ('Only one.', null));
    });

    test('the last two words stay together when they are short', () {
      expect(
        withoutLoneWord('Before it reaches the feed.'),
        'Before it reaches the\u00A0feed.',
      );
      expect(
        withoutLoneWord('Held behind device authentication.'),
        'Held behind device authentication.',
      );
      expect(withoutLoneWord('Two words.'), 'Two words.');
      expect(withoutLoneWord('One.'), 'One.');
      expect(withoutLoneWord(''), '');
    });
  });

  group('every window', () {
    for (final project in projects) {
      for (final light in <bool>[true, false]) {
        testWidgets(
          '${project.slug}, ${light ? 'light' : 'dark'}: fits all devices',
          (tester) async {
            final faults = <String, List<String>>{};
            for (final device in kDevices.entries) {
              // A new page each time, so it starts at the top.
              await tester.pumpWidget(const SizedBox());
              await pumpSite(
                tester,
                size: device.value,
                location: project.path,
                light: light,
              );
              final found = await _walkDown(tester);
              if (found.isNotEmpty) {
                faults[device.key] = found;
              }
              // Nothing keeps drawing while nobody moves the page.
              await tester.pumpAndSettle();
              expect(tester.binding.hasScheduledFrame, isFalse);
            }
            expect(faults, isEmpty);
          },
        );
      }

      testWidgets('${project.slug}: text at 200 per cent', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        for (final size in const <Size>[Size(360, 800), Size(1280, 800)]) {
          await tester.pumpWidget(const SizedBox());
          await pumpSite(tester, size: size, location: project.path);
          // The name wraps between its words and never inside one.
          final name = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byWidgetPredicate((w) => w is Heading && w.level == 1),
              matching: find.byType(RichText),
            ),
          );
          final text = name.text.toPlainText();
          var start = 0;
          for (final word in text.split(' ')) {
            final lines = name.getBoxesForSelection(
              TextSelection(
                baseOffset: start,
                extentOffset: start + word.length,
              ),
            );
            expect(lines.length, 1, reason: '"$word" at $size');
            start += word.length + 1;
          }
          expect(await _walkDown(tester), isEmpty, reason: '$size');
        }
      });
    }
  });
}
