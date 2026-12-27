import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/work_filter.dart';
import 'package:sajon_portfolio/design/breakpoints.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/pages/shared/page_header.dart';
import 'package:sajon_portfolio/pages/work/filter_track.dart';
import 'package:sajon_portfolio/pages/work/play_table.dart';
import 'package:sajon_portfolio/pages/work/work_page.dart';
import 'package:sajon_portfolio/widgets/fitted_title.dart';
import 'package:sajon_portfolio/widgets/heading.dart';
import 'package:sajon_portfolio/widgets/listing_card.dart';
import 'package:sajon_portfolio/widgets/project_icon.dart';
import 'package:sajon_portfolio/widgets/project_tile.dart';
import 'package:sajon_portfolio/widgets/reveal.dart';
import 'package:sajon_portfolio/widgets/screen_shot.dart';
import 'package:sajon_portfolio/widgets/stretch_title.dart';
import 'package:url_launcher/link.dart';

import 'support/pump_site.dart';

Set<String> _hrefs(WidgetTester tester) => tester
    .widgetList<Link>(find.byType(Link))
    .map((link) => link.uri.toString())
    .toSet();

List<Rect> _tiles(WidgetTester tester) => <Rect>[
  for (final element in find.byType(ProjectTile).evaluate())
    tester.getRect(find.byElementPredicate((e) => identical(e, element))),
];

/// One widget on a page of its own, at [size].
Future<void> _pumpOne(
  WidgetTester tester,
  Widget child, {
  required Size size,
  double textScale = 1,
  bool reduced = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(SiteColors.light),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduced,
          ),
          child: RevealScope(
            showAll: true,
            child: Scaffold(body: SingleChildScrollView(child: child)),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// WiPray with [count] pictures, all of them real files of the site.
Project _withPictures(int count) {
  final all = <String>[for (final project in projects) ...project.screenshots];
  final real = projectBySlug('wipray')!;
  return Project(
    slug: real.slug,
    name: real.name,
    headline: real.headline,
    context: real.context,
    stack: real.stack,
    period: real.period,
    bullets: real.bullets,
    tags: real.tags,
    briefType: real.briefType,
    installs: real.installs,
    icon: real.icon,
    screenshots: all.take(count).toList(),
    shotSize: real.shotSize,
  );
}

void main() {
  group('the filter', () {
    test('every chip matches at least one project, and All matches all', () {
      for (final (label, term) in WorkCopy.filters) {
        final shown = filterProjects(term);
        expect(shown, isNotEmpty, reason: label);
        if (term.isEmpty) {
          expect(shown.length, projects.length);
        }
      }
    });

    test('filterTerm keeps a known chip and drops anything else', () {
      expect(filterTerm('media'), 'media');
      expect(filterTerm('React Native'), 'react-native');
      expect(filterTerm('REACT-NATIVE'), 'react-native');
      expect(filterTerm('nonsense'), '');
      expect(filterTerm(null), '');
      expect(filterTerm(''), '');
    });

    test('a project matches by its tags or by a word of its stack', () {
      final classic = projectBySlug('classic-tech')!;
      expect(projectMatches(classic, 'kotlin'), isTrue);
      expect(projectMatches(classic, 'payments'), isFalse);
      final ncash = projectBySlug('ncash')!;
      expect(projectMatches(ncash, 'payments'), isTrue);
    });

    test('the count is one project or many', () {
      expect(WorkCopy.count(1), '1 project');
      expect(WorkCopy.count(6), '6 projects');
    });
  });

  group('the rhythm of the tiles', () {
    test('rows of one and two hold every project', () {
      expect(tileRows(1), <int>[1]);
      expect(tileRows(2), <int>[2]);
      expect(tileRows(3), <int>[1, 2]);
      expect(tileRows(4), <int>[1, 2, 1]);
      expect(tileRows(5), <int>[2, 1, 2]);
      expect(tileRows(6), <int>[1, 2, 1, 2]);
      expect(tileRows(0), isEmpty);
      for (var count = 1; count <= 20; count++) {
        final rows = tileRows(count);
        expect(rows.reduce((a, b) => a + b), count);
        for (var i = 1; i < rows.length; i++) {
          expect(rows[i], isNot(rows[i - 1]), reason: '$count: $rows');
        }
      }
    });

    for (final size in <Size>[
      const Size(390, 844),
      const Size(844, 390),
      const Size(820, 1180),
      const Size(1440, 900),
    ]) {
      for (final (label, term) in WorkCopy.filters) {
        testWidgets('${size.width.toInt()} wide, $label: every row is full', (
          tester,
        ) async {
          await pumpFullPage(
            tester,
            width: size.width,
            location: workPathFor(term),
          );
          final tiles = _tiles(tester);
          expect(tiles.length, filterProjects(term).length);
          final layout = SiteLayout.fromWidth(size.width);
          final rows = <double, List<Rect>>{};
          for (final tile in tiles) {
            rows.putIfAbsent(tile.top, () => <Rect>[]).add(tile);
          }
          for (final row in rows.values) {
            expect(row.length, lessThanOrEqualTo(2));
            // From one edge of the content to the other, with no empty place.
            final left = (size.width - layout.contentWidth) / 2;
            expect(row.first.left, closeTo(left, 0.5));
            expect(row.last.right, closeTo(size.width - left, 0.5));
            expect(row.first.height, closeTo(row.last.height, 0.5));
          }
          if (layout.isCompact) {
            expect(rows.length, tiles.length);
          }
        });
      }
    }
  });

  group('the Work page', () {
    testWidgets('shows the count, every project and the seven Play rows', (
      tester,
    ) async {
      await pumpFullPage(tester, width: 1280, location: '/work/');
      expect(
        find.text('${projects.length} ${WorkCopy.countLabel}'),
        findsOneWidget,
      );
      expect(find.byType(ProjectTile), findsNWidgets(projects.length));
      final hrefs = _hrefs(tester);
      for (final listing in playListings) {
        expect(hrefs, contains(listing.url), reason: listing.name);
      }
      for (final project in projects) {
        expect(hrefs, contains(project.path), reason: project.slug);
      }
    });

    testWidgets('has one h1, the page title', (tester) async {
      await pumpFullPage(tester, width: 1280, location: '/work/');
      final titles = tester
          .widgetList<Heading>(find.byType(Heading))
          .where((heading) => heading.level == 1)
          .map((heading) => heading.label)
          .toList();
      expect(titles, <String>[WorkCopy.title]);
    });

    testWidgets('?f=media shows the four media projects and marks the chip', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpFullPage(tester, width: 1280, location: '/work/?f=media');
      expect(find.byType(ProjectTile), findsNWidgets(4));
      expect(find.text('4 projects'), findsOneWidget);
      for (final (label, term) in WorkCopy.filters) {
        expect(
          tester.getSemantics(
            find.descendant(
              of: find.byType(FilterTrack),
              matching: find.text(label),
            ),
          ),
          isSemantics(
            label: label,
            isButton: true,
            hasTapAction: true,
            isSelected: term == 'media',
          ),
        );
      }
      semantics.dispose();
    });

    testWidgets(
      'a chip changes the address and the tiles, All brings them back',
      (tester) async {
        final router = await pumpFullPage(
          tester,
          width: 1280,
          location: '/work/',
        );
        await tester.tap(find.text('Payments'));
        await tester.pumpAndSettle();
        expect(locationOf(router), '/work?f=payments');
        expect(find.byType(ProjectTile), findsNWidgets(2));

        await tester.tap(find.text('All'));
        await tester.pumpAndSettle();
        expect(locationOf(router), '/work');
        expect(find.byType(ProjectTile), findsNWidgets(projects.length));
      },
    );

    testWidgets('Tab and Enter work on a chip', (tester) async {
      final router = await pumpSite(
        tester,
        size: const Size(1280, 800),
        location: '/work/',
      );
      Focus.of(tester.element(find.text('Kotlin'))).requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(locationOf(router), '/work?f=kotlin');
    });

    testWidgets('an unknown filter value shows every project', (tester) async {
      await pumpFullPage(tester, width: 1280, location: '/work/?f=nonsense');
      expect(find.byType(ProjectTile), findsNWidgets(projects.length));
    });

    testWidgets('the old tiles are gone before the new ones show', (
      tester,
    ) async {
      await pumpSite(tester, size: const Size(1280, 800), location: '/work/');
      double fade(String term) => tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.byKey(ValueKey<String>('work-tiles-$term')),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;
      await tester.tap(find.text('Media'));
      await tester.pump();
      var sawBoth = false;
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        if (find
            .byKey(const ValueKey<String>('work-tiles-'))
            .evaluate()
            .isEmpty) {
          break;
        }
        sawBoth = sawBoth || (fade('') > 0.02 && fade('media') > 0.02);
      }
      expect(sawBoth, isFalse);
      await tester.pumpAndSettle();
      expect(fade('media'), 1);
    });
  });

  group('the filter track', () {
    Rect pill(WidgetTester tester) => tester.getRect(
      find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color == SiteColors.light.button,
      ),
    );
    Rect button(WidgetTester tester, String label) => tester.getRect(
      find
          .ancestor(of: find.text(label), matching: find.byType(Positioned))
          .first,
    );

    Widget track({required int selected, ValueChanged<int>? onSelect}) =>
        Padding(
          padding: const EdgeInsets.all(20),
          child: Align(
            alignment: Alignment.topLeft,
            child: FilterTrack(
              labels: <String>[
                for (final (label, _) in WorkCopy.filters) label,
              ],
              selected: selected,
              onSelect: onSelect ?? (_) {},
            ),
          ),
        );

    for (final width in <double>[320, 360, 390, 600, 1280]) {
      testWidgets('$width wide: every button is in sight and large enough', (
        tester,
      ) async {
        await _pumpOne(tester, track(selected: 0), size: Size(width, 800));
        final box = tester.getRect(find.byType(FilterTrack));
        expect(box.right, lessThanOrEqualTo(width - 20 + 0.5));
        for (final (label, _) in WorkCopy.filters) {
          final size = button(tester, label);
          expect(size.width, greaterThanOrEqualTo(48), reason: label);
          expect(size.height, greaterThanOrEqualTo(48), reason: label);
          expect(box.contains(size.center), isTrue, reason: label);
          // The words fit their button.
          final words = tester.getRect(find.text(label));
          expect(words.width, lessThanOrEqualTo(size.width - 12));
        }
      });
    }

    testWidgets('the pill slides to the next choice and stops there', (
      tester,
    ) async {
      const size = Size(1280, 800);
      await _pumpOne(tester, track(selected: 0), size: size);
      expect(pill(tester), button(tester, 'All'));
      final start = pill(tester).left;

      final goal = button(tester, 'Media');
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(SiteColors.light),
          home: Scaffold(body: track(selected: 4)),
        ),
      );
      await tester.pumpAndSettle();
      expect(pill(tester).left, closeTo(goal.left, 0.5));
      expect(pill(tester).width, closeTo(goal.width, 0.5));
      expect(goal.left, greaterThan(start + 100));
    });

    testWidgets('it is on its way for a moment, and jumps with less motion', (
      tester,
    ) async {
      for (final reduced in <bool>[false, true]) {
        final chosen = ValueNotifier<int>(0);
        addTearDown(chosen.dispose);
        await _pumpOne(
          tester,
          ValueListenableBuilder<int>(
            valueListenable: chosen,
            builder: (context, value, _) =>
                track(selected: value, onSelect: (i) => chosen.value = i),
          ),
          size: const Size(1280, 800),
          reduced: reduced,
        );
        final goal = button(tester, 'Payments').left;
        await tester.tap(find.text('Payments'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        if (reduced) {
          expect(pill(tester).left, closeTo(goal, 0.5));
        } else {
          expect(pill(tester).left, lessThan(goal - 20));
        }
        await tester.pumpAndSettle();
        expect(pill(tester).left, closeTo(goal, 0.5));
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('a project tile', () {
    testWidgets('is one link with one label that holds every fact', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpFullPage(tester, width: 1440, location: '/work/');
      for (final project in projects) {
        final label =
            '${project.name}, ${project.headline}. ${projectFact(project)}. ${WorkCopy.openCaseStudy}';
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isLink: true, isEnabled: true),
        );
      }
      semantics.dispose();
    });

    testWidgets('no text of a tile or a Play row ends in one lonely word', (
      tester,
    ) async {
      for (final width in <double>[320, 360, 390]) {
        await pumpFullPage(tester, width: width, location: '/work/');
        for (final (owner, words) in <(Type, String)>[
          for (final project in projects) ...<(Type, String)>[
            (ProjectTile, project.headline),
            (ProjectTile, projectFact(project)),
          ],
          for (final listing in playListings) (PlayTable, listing.note),
        ]) {
          final text = tester.renderObject<RenderParagraph>(
            find
                .descendant(
                  of: find.byType(owner),
                  matching: find.byWidgetPredicate(
                    (w) => w is RichText && w.text.toPlainText() == words,
                  ),
                )
                .first,
          );
          final line = text.getPositionForOffset(
            Offset(0, text.size.height - 2),
          );
          expect(
            words.substring(line.offset).trim().split(' ').length,
            greaterThan(1),
            reason: '"$words" at $width',
          );
        }
      }
    });

    test('shows only facts of the profile', () {
      String fact(String slug) => projectFact(projectBySlug(slug)!);
      expect(fact('wipray'), '1,000+ installs');
      expect(fact('we-preach'), 'In development, not released yet');
      expect(fact('classic-tech'), '110,000+ installs across four listings');
      expect(fact('smartsikshya'), 'Seven listings on Google Play');
      expect(fact('luminate'), '1,000+ installs');
      expect(fact('jeewit-bachan'), '1,000+ installs');
      expect(fact('ncash'), projectBySlug('ncash')!.context);
    });

    for (final (name, width, beside) in <(String, double, bool)>[
      ('a phone', 350, false),
      ('half a laptop', 648, false),
      ('a whole tablet', 756, true),
      ('a whole laptop', 1320, true),
    ]) {
      for (var count = 0; count <= 6; count++) {
        testWidgets('$name, $count pictures', (tester) async {
          await _pumpOne(
            tester,
            ProjectTile(
              project: _withPictures(count),
              width: width,
              beside: beside,
            ),
            size: Size(width, 1200),
          );
          expect(tester.takeException(), isNull);
          final phones = find.byType(PhoneShot);
          final most = beside && width < 1000 ? 2 : 3;
          expect(phones, findsNWidgets(count.clamp(0, most)));
          expect(find.byType(ProjectIcon), findsNWidgets(count == 0 ? 1 : 0));
          // Every phone is cut by the bottom edge of the tile and by nothing above it, and it is
          // never larger than its own pixels allow.
          final tile = tester.getRect(find.byType(ProjectTile));
          final words = tester.getRect(find.text(_withPictures(0).headline));
          for (final element in phones.evaluate()) {
            final box = tester.getRect(
              find.byElementPredicate((e) => identical(e, element)),
            );
            expect(box.bottom, greaterThan(tile.bottom));
            expect(box.top, greaterThan(tile.top));
            expect(
              box.width * 0.936 * 2,
              lessThanOrEqualTo(projectBySlug('wipray')!.shotSize.$1 + 1),
            );
            expect(box.overlaps(words), isFalse);
          }
        });
      }
    }

    testWidgets('the store posters get no second phone around them', (
      tester,
    ) async {
      await _pumpOne(
        tester,
        ProjectTile(
          project: projectBySlug('smartsikshya')!,
          width: 1320,
          beside: true,
        ),
        size: const Size(1320, 800),
      );
      final posters = projectBySlug('smartsikshya')!.posters;
      expect(find.byType(posters ? PosterShot : PhoneShot), findsNWidgets(3));
      expect(find.byType(posters ? PhoneShot : PosterShot), findsNothing);
    });

    testWidgets('lifts and its phones rise under a pointer', (tester) async {
      // Tests start as if on a touch screen, where nothing has a hover.
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      Widget tile() => Padding(
        padding: const EdgeInsets.all(40),
        child: ProjectTile(project: projects.first, width: 648),
      );
      // The top of every phone, from left to right.
      List<double> phones() => <double>[
        for (final element in find.byType(PhoneShot).evaluate())
          tester
              .getRect(find.byElementPredicate((e) => identical(e, element)))
              .top,
      ];
      Rect name() => tester.getRect(find.byType(StretchTitle));

      for (final reduced in <bool>[false, true]) {
        await _pumpOne(
          tester,
          tile(),
          size: const Size(900, 900),
          reduced: reduced,
        );
        final phonesAt = phones();
        expect(phonesAt, hasLength(greaterThan(1)));
        final nameAt = name().top;
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: const Offset(890, 890));
        await mouse.moveTo(const Offset(300, 300));
        await tester.pumpAndSettle();
        if (reduced) {
          expect(phones(), phonesAt);
          expect(name().top, nameAt);
        } else {
          expect(name().top, closeTo(nameAt - 6, 0.1));
          // Every phone rises by itself, on top of the lift of the whole tile, and the front one
          // rises the most.
          final now = phones();
          final risen = <double>[
            for (var i = 0; i < now.length; i++) phonesAt[i] - now[i] - 6,
          ];
          expect(risen, everyElement(greaterThan(4.9)));
          expect(risen.reduce(math.max), closeTo(14, 0.1));
        }
        await mouse.moveTo(const Offset(890, 890));
        await tester.pumpAndSettle();
        final back = phones();
        for (var i = 0; i < back.length; i++) {
          expect(back[i], closeTo(phonesAt[i], 0.1));
        }
        await mouse.removePointer();
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('sinks while pressed and shows the keyboard focus', (
      tester,
    ) async {
      await _pumpOne(
        tester,
        Padding(
          padding: const EdgeInsets.all(40),
          child: ProjectTile(project: projects.first, width: 648),
        ),
        size: const Size(900, 900),
      );
      final name = find.byType(StretchTitle);
      final phone = find.byType(PhoneShot).last;
      final wide = tester.getRect(name).width;
      final finger = await tester.startGesture(const Offset(300, 300));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(tester.getRect(name).width, lessThan(wide));
      await finger.cancel();
      await tester.pumpAndSettle();
      expect(tester.getRect(name).width, closeTo(wide, 0.1));

      final phoneAt = tester.getRect(phone).top;
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(tester.getRect(phone).top, lessThan(phoneAt - 5));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).border ==
                  Border.all(color: SiteColors.light.accent, width: 2),
        ),
        findsOneWidget,
      );
    });
  });

  group('the Play list', () {
    for (final size in <Size>[const Size(390, 844), const Size(1440, 900)]) {
      testWidgets('${size.width.toInt()} wide: the installs end on one line', (
        tester,
      ) async {
        await pumpFullPage(tester, width: size.width, location: '/work/');
        final ends = <double>{
          for (final listing in playListings)
            for (final element
                in find
                    .descendant(
                      of: find.byType(PlayTable),
                      matching: find.text(listingInstalls(listing)),
                    )
                    .evaluate())
              tester
                  .getRect(
                    find.byElementPredicate((e) => identical(e, element)),
                  )
                  .right
                  .roundToDouble(),
        };
        expect(ends.length, 1, reason: '$ends');
      });
    }

    testWidgets('on a phone the note stands under the name', (tester) async {
      await pumpFullPage(tester, width: 360, location: '/work/');
      final list = find.byType(PlayTable);
      final listing = playListings.first;
      final name = tester.getRect(
        find.descendant(of: list, matching: find.text(listing.name)),
      );
      final note = tester.getRect(
        find.descendant(of: list, matching: find.text(listing.note)),
      );
      expect(note.top, greaterThanOrEqualTo(name.bottom));
      expect(note.left, name.left);
    });

    testWidgets('each row is a link with one label', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpFullPage(tester, width: 1280, location: '/work/');
      for (final listing in playListings) {
        final label =
            '${listing.name}, ${listingInstalls(listing)}. ${listing.note}. Opens Google Play.';
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isLink: true, isEnabled: true),
        );
      }
      semantics.dispose();
    });
  });

  group('the page header', () {
    test('a long title breaks into two even lines, a short one does not', () {
      expect(
        fitTitle('Luminate and Jeewit Bachan', room: 560, size: 88).lines,
        <String>['Luminate and', 'Jeewit Bachan'],
      );
      expect(fitTitle('Start a project', room: 350, size: 92).lines, <String>[
        'Start a',
        'project',
      ]);
      expect(fitTitle('Work', room: 620, size: 148).lines, <String>['Work']);
    });

    test(
      'a title that fits keeps its size, one word too wide gets smaller',
      () {
        final fits = fitTitle('Services', room: 350, size: 92);
        expect(fits.lines, <String>['Services']);
        expect(fits.size, 92);
        final tight = fitTitle('Services', room: 240, size: 92);
        expect(tight.lines, <String>['Services']);
        expect(tight.size, lessThan(92));
      },
    );

    testWidgets('leaves room for the top bar and has the quiet line below', (
      tester,
    ) async {
      for (final size in kDevices.values) {
        await _pumpOne(
          tester,
          const PageHeader(
            title: AboutCopy.title,
            eyebrow: 'Kathmandu, Nepal',
            lede: CvCopy.lede,
          ),
          size: size,
        );
        expect(tester.takeException(), isNull);
        final layout = SiteLayout.fromWidth(size.width, height: size.height);
        final title = tester.getRect(find.byType(StretchTitle));
        expect(title.top, greaterThanOrEqualTo(layout.topBarClearance));
        expect(
          tester.getRect(find.text('Kathmandu, Nepal')).top,
          greaterThanOrEqualTo(title.bottom),
        );
        final words = tester.getRect(find.text(CvCopy.lede));
        expect(words.overlaps(title), isFalse);
        expect(words.width, lessThanOrEqualTo(680));
      }
    });

    testWidgets('with large text no word of the title is cut', (tester) async {
      for (final title in <String>[
        ServicesCopy.title,
        ContactCopy.title,
        'SmartSikshya',
      ]) {
        for (final width in <double>[320, 360]) {
          await _pumpOne(
            tester,
            PageHeader(title: title),
            size: Size(width, 800),
            textScale: 2,
          );
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(title),
              matching: find.byType(RichText),
            ),
          );
          for (final word in title.split(' ')) {
            final start = title.indexOf(word);
            final boxes = paragraph.getBoxesForSelection(
              TextSelection(
                baseOffset: start,
                extentOffset: start + word.length,
              ),
            );
            expect(
              boxes.map((box) => box.top.round()).toSet().length,
              1,
              reason: '"$word" at $width',
            );
          }
        }
      }
    });
  });

  group('no overflow and no error', () {
    for (final entry in kDevices.entries) {
      for (final light in <bool>[true, false]) {
        testWidgets('${entry.key}, ${light ? 'light' : 'dark'}', (
          tester,
        ) async {
          await pumpSite(
            tester,
            size: entry.value,
            location: '/work/',
            light: light,
          );
          expect(tester.takeException(), isNull);
          await scrollToBottom(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }

    for (final scale in <double>[1.25, 1.5, 2]) {
      for (final width in <double>[320, 360, 820, 1280]) {
        testWidgets('text x$scale, $width wide', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpFullPage(tester, width: width, location: '/work/');
          expect(tester.takeException(), isNull);
          expect(find.byType(ProjectTile), findsNWidgets(projects.length));
        });
      }
    }
  });
}
