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
import 'package:sajon_portfolio/pages/case_study/case_rail.dart';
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
      project.screenshots.contains((w.image as AssetImage).assetName),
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

/// A made up project with [count] pictures, to see that any number works. The pictures are real
/// ones used again.
Project _withScreens(int count, {int ideas = 3, bool posters = false}) {
  final wipray = projectBySlug('wipray')!;
  final smart = projectBySlug('smartsikshya')!;
  final source = posters ? smart : wipray;
  return Project(
    slug: 'wipray',
    name: 'WiPray',
    headline: wipray.headline,
    context: wipray.context,
    stack: wipray.stack,
    period: wipray.period,
    installs: wipray.installs,
    icon: wipray.icon,
    link: wipray.link,
    bullets: wipray.bullets.take(ideas).toList(),
    tags: wipray.tags,
    briefType: wipray.briefType,
    screenshots: <String>[
      for (var i = 0; i < count; i++)
        source.screenshots[i % source.screenshots.length],
    ],
    shotSize: source.shotSize,
    posters: posters,
  );
}

Future<void> _pumpProject(
  WidgetTester tester,
  Project project,
  Size size, {
  bool still = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    RevealScope(
      showAll: true,
      child: MaterialApp(
        // A new page each time, so nothing is left from the size or the project before.
        key: UniqueKey(),
        theme: buildTheme(SiteColors.light),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: child!,
        ),
        home: Material(child: CaseStudyPage(project: project)),
      ),
    ),
  );
  await tester.pumpAndSettle();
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
        final h1 = tester
            .widgetList<Heading>(find.byType(Heading))
            .where((heading) => heading.level == 1)
            .toList();
        expect(h1.length, 1);
        expect(h1.single.label, project.name);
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
        lessThan(tester.getTopLeft(find.byType(ScreenRail)).dy),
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

  group('the phone beside the words', () {
    testWidgets('only on a wide and tall window', (tester) async {
      Future<void> check(Size size, {required bool beside}) async {
        await tester.pumpWidget(const SizedBox());
        await pumpSite(tester, size: size, location: '/work/wipray/');
        // Without that phone the header has to show every screen whole.
        final header = find.byType(CaseHeader);
        expect(
          find.descendant(of: header, matching: find.byType(CutScreens)),
          beside ? findsOneWidget : findsNothing,
          reason: '$size',
        );
        if (!beside) {
          expect(
            find.descendant(of: header, matching: find.byType(CaseShot)),
            findsNWidgets(projectBySlug('wipray')!.screenshots.length),
            reason: '$size',
          );
        }
        expect(await _walkDown(tester), isEmpty, reason: '$size');
        // The page takes away what is far off, so look for the phone where it stands.
        _page(tester).jumpTo(tester.view.physicalSize.height * 0.9);
        await tester.pump();
        expect(
          find.byType(StickyBox),
          beside ? findsOneWidget : findsNothing,
          reason: '$size',
        );
      }

      await check(const Size(1280, 720), beside: true);
      await check(const Size(1180, 820), beside: true);
      await check(const Size(1280, 560), beside: false);
      await check(const Size(844, 390), beside: false);
      await check(const Size(820, 1180), beside: false);
      await check(const Size(390, 844), beside: false);
    });

    testWidgets('stays while the words scroll, and shows the screen of the '
        'idea being read', (tester) async {
      // One screen for each of its three ideas.
      final project = _withScreens(3);
      await _pumpProject(tester, project, const Size(1280, 800));
      final position = _page(tester);
      while (find.byType(StickyBox).evaluate().isEmpty) {
        position.jumpTo(position.pixels + 200);
        await tester.pump();
      }

      double shift() =>
          tester.renderObject<RenderStickyBox>(find.byType(StickyBox)).shift;
      int shown() =>
          tester.widget<SwipingScreen>(find.byType(SwipingScreen)).shown;

      final pin = tester.widget<StickyBox>(find.byType(StickyBox)).top;
      final top =
          position.pixels + tester.getTopLeft(find.byType(StickyBox)).dy;

      // Before the phone reaches its place it moves with the page.
      position.jumpTo(top - pin - 60);
      await tester.pumpAndSettle();
      expect(shift(), 0);
      expect(shown(), 0);

      // Then it stays.
      position.jumpTo(top - pin + 150);
      await tester.pumpAndSettle();
      expect(shift(), closeTo(150, 1));

      // Each idea in the middle of the window brings its own screen.
      for (final (i, bullet) in project.bullets.indexed) {
        final idea = find.text(withoutLoneWord(splitIdea(bullet).$1));
        position.jumpTo(position.pixels + tester.getCenter(idea).dy - 400);
        await tester.pumpAndSettle();
        expect(shown(), i, reason: bullet);
      }

      // And back up.
      position.jumpTo(top - pin - 60);
      await tester.pumpAndSettle();
      expect(shift(), 0);
      expect(shown(), 0);
    });

    testWidgets('on a tablet two screens stand on the right of the words', (
      tester,
    ) async {
      for (final size in const <Size>[Size(820, 1180), Size(844, 390)]) {
        await _pumpProject(tester, _withScreens(2), size);
        final shots = find.descendant(
          of: find.byType(CaseHeader),
          matching: find.byType(CaseShot),
        );
        final room = caseRoom(tester.element(shots.first).layout);
        expect(
          tester.getTopLeft(shots.first).dx,
          greaterThan(tester.getTopRight(find.text('Context')).dx + 100),
          reason: '$size',
        );
        expect(
          tester.getTopRight(shots.last).dx,
          closeTo((size.width + room) / 2, 1),
          reason: '$size',
        );
      }
    });

    testWidgets('nothing moves against the page while it scrolls', (
      tester,
    ) async {
      final project = projectBySlug('wipray')!;
      // Without `showAll`, the way a visitor gets it.
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(SiteColors.light),
          home: Material(child: CaseStudyPage(project: project)),
        ),
      );
      await tester.pumpAndSettle();
      final position = _page(tester);

      Map<String, Offset> places() => <String, Offset>{
        for (final element in find.byType(Text).evaluate())
          if (element.findAncestorWidgetOfExactType<StickyBox>() == null)
            '${(element.widget as Text).data} ${element.hashCode}':
                (element.renderObject! as RenderBox).localToGlobal(Offset.zero),
        for (final element in find.byType(CaseShot).evaluate())
          'shot ${element.hashCode}': (element.renderObject! as RenderBox)
              .localToGlobal(Offset.zero),
      };

      var pinned = 0;
      var before = places();
      // One frame for each step, as while a finger is on the page.
      while (position.pixels < position.maxScrollExtent) {
        final from = position.pixels;
        position.jumpTo(
          (from + 37).clamp(0, position.maxScrollExtent).toDouble(),
        );
        await tester.pump(const Duration(milliseconds: 16));
        final moved = position.pixels - from;
        final now = places();
        for (final entry in now.entries) {
          final old = before[entry.key];
          if (old != null) {
            expect(entry.value.dx, closeTo(old.dx, 0.01), reason: entry.key);
            expect(
              old.dy - entry.value.dy,
              closeTo(moved, 0.01),
              reason: '${entry.key} at ${position.pixels}',
            );
          }
        }
        before = now;

        // The phone either moves with the page, or stands exactly on its line.
        final sticky = find.byType(StickyBox);
        if (sticky.evaluate().isNotEmpty) {
          final box = tester.renderObject<RenderStickyBox>(sticky);
          final phone = tester.getTopLeft(find.byType(SwipingScreen)).dy;
          final line = tester.widget<StickyBox>(sticky).top;
          final atEnd =
              box.shift >= box.size.height - box.child!.size.height - 0.01;
          if (box.shift > 0 && !atEnd) {
            pinned++;
            expect(phone, closeTo(line, 0.01), reason: '${position.pixels}');
          }
        }
      }
      expect(pinned, greaterThan(5));
    });

    testWidgets('a click, or Enter, shows the next screen, round and round', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final project = projectBySlug('wipray')!;
      await pumpFullPage(tester, width: 1280, location: project.path);
      final phone = find.byType(SwipingScreen);
      int shown() => tester.widget<SwipingScreen>(phone).shown;

      final first = shown();
      expect(
        find.bySemanticsLabel(
          '${project.shotLabel(first)}. ${CaseCopy.nextScreen}',
        ),
        findsOneWidget,
      );
      final seen = <int>{first};
      for (var i = 1; i < project.screenshots.length; i++) {
        await tester.tap(phone);
        await tester.pumpAndSettle();
        seen.add(shown());
      }
      expect(seen.length, project.screenshots.length);

      Focus.of(
        tester.element(
          find.descendant(of: phone, matching: find.byType(Image)).first,
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(shown(), first);
      handle.dispose();
    });

    testWidgets('swipes to a new screen, and only fades with less motion', (
      tester,
    ) async {
      final project = _withScreens(3);
      Finder inPhone(Type type) => find.descendant(
        of: find.byType(SwipingScreen),
        matching: find.byType(type),
      );
      await _pumpProject(tester, project, const Size(1280, 4000));
      // A picture fades in by itself once it has arrived, so only the fades around a whole picture
      // count here.
      int fades() => tester
          .widgetList<AnimatedOpacity>(inPhone(AnimatedOpacity))
          .where((fade) => fade.child is ScreenPicture)
          .length;
      expect(inPhone(AnimatedSlide), findsNWidgets(3));
      expect(fades(), 0);

      await _pumpProject(tester, project, const Size(1280, 4000), still: true);
      expect(inPhone(AnimatedSlide), findsNothing);
      expect(fades(), 3);
    });
  });

  group('the row of screens to swipe', () {
    Future<ScrollPosition> open(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      bool still = false,
    }) async {
      await _pumpProject(tester, _withScreens(4), size, still: still);
      return tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(ScreenRail),
              matching: find.byType(Scrollable),
            ),
          )
          .position;
    }

    double left(WidgetTester tester, int i) =>
        tester.getTopLeft(find.byType(CaseShot).at(i)).dx;

    testWidgets('the next screen looks in from the edge', (tester) async {
      await open(tester);
      expect(left(tester, 0), 28);
      // More than a sliver, less than half of it.
      expect(390 - left(tester, 1), inInclusiveRange(50, 130));
    });

    testWidgets('a short swipe ends with the next phone at the margin', (
      tester,
    ) async {
      await open(tester);
      final row = find.byType(ScreenRail);
      await tester.fling(row, const Offset(-90, 0), 800);
      await tester.pumpAndSettle();
      expect(left(tester, 1), closeTo(28, 1));
      await tester.fling(row, const Offset(90, 0), 800);
      await tester.pumpAndSettle();
      expect(left(tester, 0), closeTo(28, 1));
    });

    testWidgets('a mouse can drag it', (tester) async {
      final position = await open(tester);
      final mouse = await tester.startGesture(
        tester.getCenter(find.byType(CaseShot).first),
        kind: PointerDeviceKind.mouse,
      );
      for (var i = 0; i < 10; i++) {
        await mouse.moveBy(const Offset(-20, 0));
        await tester.pump();
      }
      expect(position.pixels, greaterThan(100));
      await mouse.up();
      await tester.pumpAndSettle();
      expect(left(tester, 1), closeTo(28, 1));
    });

    testWidgets('a tap on the screen at the edge brings it to the front', (
      tester,
    ) async {
      final position = await open(tester);
      await tester.tapAt(const Offset(370, 700));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(position.isScrollingNotifier.value, isTrue);
      await tester.pumpAndSettle();
      expect(left(tester, 1), closeTo(28, 1));
    });

    testWidgets('with less motion the tap changes it at once', (tester) async {
      final position = await open(tester, still: true);
      await tester.tapAt(const Offset(370, 700));
      await tester.pump();
      expect(position.isScrollingNotifier.value, isFalse);
      expect(left(tester, 1), closeTo(28, 1));
    });

    testWidgets('each screen has a name for a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      expect(find.bySemanticsLabel('WiPray, screen 1 of 4'), findsOneWidget);
      expect(find.bySemanticsLabel('WiPray, screen 2 of 4'), findsOneWidget);
      handle.dispose();
    });
  });

  group('any number of screens', () {
    test('the first screens stand beside the ideas in the same order', () {
      int beside(int idea, int screens, int ideas) =>
          screenBeside(idea, screens: screens, ideas: ideas);
      for (var screens = 3; screens <= 6; screens++) {
        expect(
          <int>[for (var i = 0; i < 3; i++) beside(i, screens, 3)],
          [0, 1, 2],
        );
      }
      expect(<int>[for (var i = 0; i < 3; i++) beside(i, 2, 3)], [0, 0, 1]);
      expect(<int>[for (var i = 0; i < 3; i++) beside(i, 1, 3)], [0, 0, 0]);
      expect(beside(0, 6, 1), 0);
    });

    test('the header shows first what does not stand beside the words', () {
      List<int> header(int screens, int ideas, int room) =>
          screensInHeader(screens: screens, ideas: ideas, room: room);
      expect(header(0, 3, 3), isEmpty);
      expect(header(2, 3, 3), [0, 1]);
      expect(header(3, 3, 3), [0, 1, 2]);
      expect(header(4, 3, 3), [3, 0, 1]);
      expect(header(6, 3, 3), [3, 4, 5]);
      expect(header(3, 3, 2), [0, 1]);
      expect(header(5, 1, 3), [1, 2, 3]);
      expect(header(2, 3, 1), [0]);
    });

    for (final posters in <bool>[false, true]) {
      for (final ideas in <int>[1, 3]) {
        testWidgets(
          '0 to 6 ${posters ? 'posters' : 'phones'} beside $ideas '
          '${ideas == 1 ? 'idea' : 'ideas'}: all can be seen, none too large',
          (tester) async {
            for (final size in const <Size>[
              Size(320, 568),
              Size(390, 844),
              Size(820, 1180),
              Size(1024, 1366),
              Size(1280, 720),
              Size(1440, 900),
              Size(1280, 600),
            ]) {
              for (var count = 0; count <= 6; count++) {
                final reason = '$count at $size';
                final project = _withScreens(
                  count,
                  ideas: ideas,
                  posters: posters,
                );
                await _pumpProject(tester, project, size);
                expect(tester.takeException(), isNull, reason: reason);

                final header = find.byType(CaseHeader);
                final inHeader = find.descendant(
                  of: header,
                  matching: find.byType(CaseShot),
                );
                final whole = find
                    .descendant(of: header, matching: find.byType(CutScreens))
                    .evaluate()
                    .isEmpty;
                if (count == 0) {
                  expect(inHeader, findsNothing, reason: reason);
                  expect(find.text(CaseCopy.noScreens), findsOneWidget);
                } else if (whole) {
                  expect(inHeader, findsNWidgets(count), reason: reason);
                } else {
                  expect(inHeader, findsAtLeastNWidgets(1), reason: reason);
                  // The block cuts them: they end under its edge.
                  final edge = tester.getRect(
                    find.descendant(of: header, matching: find.byType(Ground)),
                  );
                  for (final shot in inHeader.evaluate()) {
                    final box = shot.renderObject! as RenderBox;
                    final bottom = box
                        .localToGlobal(box.size.bottomLeft(Offset.zero))
                        .dy;
                    expect(bottom, greaterThan(edge.bottom), reason: reason);
                  }
                }

                for (final element in _shotsOf(project).evaluate()) {
                  final drawn = element.size!;
                  expect(
                    drawn.width * 2,
                    lessThanOrEqualTo(project.shotSize.$1 + 0.5),
                    reason: reason,
                  );
                  expect(
                    drawn.width / drawn.height,
                    closeTo(project.shotSize.$1 / project.shotSize.$2, 0.005),
                    reason: reason,
                  );
                }
                expect(await _walkDown(tester), isEmpty, reason: reason);
              }
            }
          },
        );
      }
    }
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
