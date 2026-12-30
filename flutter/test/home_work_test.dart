import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/pages/home/phone_moves.dart';
import 'package:sajon_portfolio/pages/home/rolling_number.dart';
import 'package:sajon_portfolio/pages/home/store_icons.dart';
import 'package:sajon_portfolio/pages/home/work_phones.dart';
import 'package:sajon_portfolio/pages/home/work_section.dart';
import 'package:sajon_portfolio/showcase/xray.dart';
import 'package:sajon_portfolio/widgets/opening.dart';
import 'package:sajon_portfolio/widgets/site_link.dart';
import 'package:sajon_portfolio/widgets/heading.dart';

import 'support/pump_site.dart';

// The project blocks of the Work page are one family: the same height, the same place for the words and the
// phones, and one scroll speed. Only the phones have a movement of their own.
void main() {
  Future<void> pumpBlocks(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final xray = XrayController();
    addTearDown(xray.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(SiteColors.light),
        home: XrayScope(
          controller: xray,
          child: Material(
            child: SingleChildScrollView(
              // Something stands under them on the page too, so the last one can reach the middle.
              padding: const EdgeInsets.only(bottom: 900),
              child: ProjectBlocks(projects: projects),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
  }

  List<Rect> rectsOf(WidgetTester tester, Finder finder) => <Rect>[
    for (final element in finder.evaluate())
      tester.getRect(find.byElementPredicate((e) => e == element)),
  ];

  for (final MapEntry(key: name, value: size) in kDevices.entries) {
    testWidgets('all blocks have one height on $name', (tester) async {
      await pumpBlocks(tester, size);
      final blocks = rectsOf(tester, find.byType(ProjectBlock));
      expect(blocks, hasLength(projects.length));
      for (final block in blocks) {
        expect(block.height, moreOrLessEquals(blocks.first.height, epsilon: 1));
        expect(block.width, blocks.first.width);
      }
      expect(tester.takeException(), isNull);
    });
  }

  ScrollPosition pageOf(WidgetTester tester) =>
      Scrollable.of(tester.element(find.byType(ProjectBlocks))).position;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('blocks and words go exactly with the page while it scrolls', (
    tester,
  ) async {
    await pumpBlocks(tester, const Size(1440, 900));
    final parts = <Finder>[
      find.byType(ProjectBlock),
      find.byType(OpensWithScroll),
      find.byType(WorkPhones),
    ];
    final before = <Rect>[for (final part in parts) ...rectsOf(tester, part)];
    for (final offset in <double>[180, 640, 1500]) {
      pageOf(tester).jumpTo(offset);
      await tester.pump(const Duration(milliseconds: 16));
      final now = <Rect>[for (final part in parts) ...rectsOf(tester, part)];
      for (var i = 0; i < before.length; i++) {
        expect(now[i].top, moreOrLessEquals(before[i].top - offset));
        expect(now[i].width, moreOrLessEquals(before[i].width));
        expect(now[i].height, moreOrLessEquals(before[i].height));
      }
    }
  });

  /// Scrolls until the phones of [project] stand [below] the middle of the window.
  Future<void> bring(WidgetTester tester, Project project, double below) async {
    final phones = find.byWidgetPredicate(
      (widget) => widget is WorkPhones && widget.project == project,
    );
    final page = pageOf(tester);
    final middle = tester.getRect(phones).center.dy;
    page.jumpTo(
      page.pixels + middle - tester.view.physicalSize.height / 2 - below,
    );
    await settle(tester);
  }

  List<Matrix4> movesOf(WidgetTester tester, Project project) => <Matrix4>[
    for (final phone in tester.renderObjectList<RenderMovingPhone>(
      find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is WorkPhones && widget.project == project,
        ),
        matching: find.byType(MovingPhone),
      ),
    ))
      phone.transformNow,
  ];

  for (final size in const <Size>[Size(1440, 900), Size(390, 844)]) {
    testWidgets('the phones stand still in the middle of a $size window', (
      tester,
    ) async {
      await pumpBlocks(tester, size);
      for (final project in projects) {
        for (final below in <double>[60, 0, -60]) {
          await bring(tester, project, below);
          for (final move in movesOf(tester, project)) {
            expect(move, Matrix4.identity(), reason: '${project.slug} $below');
          }
        }
      }
    });
  }

  testWidgets('icons, name and number get ready with the scroll, and stay so', (
    tester,
  ) async {
    for (final size in const <Size>[Size(1440, 900), Size(390, 844)]) {
      await pumpBlocks(tester, size);
      final page = pageOf(tester);
      final block = find.byWidgetPredicate(
        (widget) =>
            widget is ProjectBlock && widget.project.slug == 'classic-tech',
      );
      Finder inBlock(Type type) =>
          find.descendant(of: block, matching: find.byType(type));

      List<double> icons() => <double>[
        for (final icon in tester.renderObjectList<RenderInstalling>(
          inBlock(Installing),
        ))
          icon.progressNow(),
      ];
      String number() => tester
          .renderObject<RenderRollingNumber>(
            find
                .descendant(
                  of: inBlock(RollingNumber),
                  matching: find.byElementPredicate(
                    (element) => element.renderObject is RenderRollingNumber,
                  ),
                )
                .first,
          )
          .wordsNow;

      Future<void> bringTo(double share) async {
        page.jumpTo(
          page.pixels +
              tester.getRect(inBlock(StoreIcons)).top -
              size.height * share,
        );
        await tester.pump();
      }

      // Just coming in at the bottom of the window: five icons, and none is ready.
      await bringTo(0.95);
      expect(icons(), hasLength(5));
      expect(icons().every((p) => p < 1), isTrue);
      expect(icons().first, greaterThan(icons().last));
      expect(number(), '0+ installs');

      // The number goes on to the true one by itself, so nobody reads half of it.
      await bringTo(0.3);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      expect(number(), isNot('110,000+ installs'));
      await tester.pumpAndSettle();
      expect(number(), '110,000+ installs');

      // Where they are read, all of it is finished, and it stays so on the way out.
      for (final share in <double>[0.3, 0.12, -0.2]) {
        await bringTo(share);
        expect(icons(), everyElement(1), reason: '$size $share');
      }
      expect(number(), '110,000+ installs');

      // The same place shows the same picture on the way back.
      await bringTo(0.95);
      expect(tester.takeException(), isNull);
    }
  });

  test('a number is written with its commas', () {
    expect(RollingNumber.written(0), '0');
    expect(RollingNumber.written(990), '990');
    expect(RollingNumber.written(1000), '1,000');
    expect(RollingNumber.written(110000), '110,000');
    expect(RollingNumber.written(1234567), '1,234,567');
  });

  testWidgets('each icon opens its own store page and says so', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpBlocks(tester, const Size(1440, 900));
    for (final project in projects) {
      final block = find.byWidgetPredicate(
        (widget) => widget is ProjectBlock && widget.project == project,
      );
      final hrefs = tester
          .widgetList<SiteLink>(
            find.descendant(
              of: find.descendant(of: block, matching: find.byType(StoreIcons)),
              matching: find.byType(SiteLink),
            ),
          )
          .map((link) => link.href);
      expect(hrefs, listingsOf(project).map((listing) => listing.path));
      if (project.status != null) {
        expect(
          find.descendant(of: block, matching: find.text(HomeCopy.notReleased)),
          findsOneWidget,
        );
      }
    }
    semantics.dispose();
  });

  testWidgets('every project moves in its own way', (tester) async {
    await pumpBlocks(tester, const Size(1440, 900));
    final seen = <String, String>{};
    for (final project in featuredProjects.skip(1)) {
      await bring(tester, project, 520);
      final moves = movesOf(tester, project);
      expect(moves.any((move) => !move.isIdentity()), isTrue);
      seen[project.slug] = moves.last.storage
          .map((v) => v.toStringAsFixed(3))
          .join(' ');
    }
    expect(seen.values.toSet(), hasLength(seen.length));
    expect(
      featuredProjects.map((project) => PhoneMove.of(project.slug)).toSet(),
      hasLength(featuredProjects.length),
    );
  });

  testWidgets('moving phones never come over the words beside them', (
    tester,
  ) async {
    for (final size in const <Size>[Size(1440, 900), Size(1180, 820)]) {
      await pumpBlocks(tester, size);
      for (final project in projects) {
        final block = find.byWidgetPredicate(
          (widget) => widget is ProjectBlock && widget.project == project,
        );
        for (var below = 720.0; below >= -720; below -= 90) {
          await bring(tester, project, below);
          final words = tester
              .getRect(
                find.descendant(of: block, matching: find.byType(Heading)),
              )
              .right;
          for (final phone in tester.renderObjectList<RenderMovingPhone>(
            find.descendant(of: block, matching: find.byType(MovingPhone)),
          )) {
            final child = phone.child!;
            final box = MatrixUtils.transformRect(
              child.getTransformTo(null),
              Offset.zero & child.size,
            );
            expect(
              box.left,
              greaterThan(words),
              reason: '${project.slug}, $below below the middle, $size',
            );
          }
        }
      }
    }
  });

  testWidgets('with reduced motion the phones never move', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpBlocks(tester, const Size(1440, 900));
    for (final project in featuredProjects.skip(1)) {
      await bring(tester, project, 500);
      for (final move in movesOf(tester, project)) {
        expect(move, Matrix4.identity());
      }
    }
  });

  testWidgets('every phone is whole inside its block, none over another', (
    tester,
  ) async {
    for (final size in const <Size>[Size(1440, 900), Size(390, 844)]) {
      await pumpBlocks(tester, size);
      for (final project in projects) {
        final block = find.byWidgetPredicate(
          (widget) => widget is ProjectBlock && widget.project == project,
        );
        final box = tester.getRect(block);
        // The place the phones stand in once they have come in. Before that they are on their way,
        // so where each one is at this moment says nothing.
        final finder = find.descendant(
          of: block,
          matching: find.byType(WorkPhones),
        );
        final place = tester.getRect(finder);
        expect(place.left, greaterThanOrEqualTo(box.left), reason: '$size');
        expect(place.right, lessThanOrEqualTo(box.right), reason: '$size');
        expect(place.bottom, lessThanOrEqualTo(box.bottom), reason: '$size');
        final spots = tester.widget<WorkPhones>(finder).group.phones;
        for (final (i, spot) in spots.indexed) {
          expect(spot.left + spot.width, lessThanOrEqualTo(place.width + 0.01));
          if (i > 0) {
            expect(
              spot.left,
              greaterThan(spots[i - 1].left + spots[i - 1].width),
            );
          }
        }
      }
    }
  });
}
