import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/pages/home/phone_moves.dart';
import 'package:sajon_portfolio/pages/home/work_phones.dart';
import 'package:sajon_portfolio/pages/home/work_section.dart';
import 'package:sajon_portfolio/showcase/xray.dart';
import 'package:sajon_portfolio/widgets/stretch_title.dart';

import 'support/pump_site.dart';

// The project blocks on Home are one family: the same height, the same place for the words and the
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
          child: const Material(
            child: SingleChildScrollView(child: WorkSection()),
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
      expect(blocks, hasLength(featuredProjects.length));
      for (final block in blocks) {
        expect(block.height, moreOrLessEquals(blocks.first.height, epsilon: 1));
        expect(block.width, blocks.first.width);
      }
      expect(tester.takeException(), isNull);
    });
  }

  ScrollPosition pageOf(WidgetTester tester) =>
      Scrollable.of(tester.element(find.byType(WorkSection))).position;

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
      find.byType(StretchTitle),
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
      for (final project in featuredProjects) {
        for (final below in <double>[60, 0, -60]) {
          await bring(tester, project, below);
          for (final move in movesOf(tester, project)) {
            expect(move, Matrix4.identity(), reason: '${project.slug} $below');
          }
        }
      }
    });
  }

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
      for (final project in featuredProjects) {
        final block = find.byWidgetPredicate(
          (widget) => widget is ProjectBlock && widget.project == project,
        );
        for (var below = 720.0; below >= -720; below -= 90) {
          await bring(tester, project, below);
          final words = tester
              .getRect(
                find.descendant(of: block, matching: find.byType(StretchTitle)),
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

  testWidgets('every phone reaches past the lower edge of its block', (
    tester,
  ) async {
    for (final size in const <Size>[Size(1440, 900), Size(390, 844)]) {
      await pumpBlocks(tester, size);
      for (final group in tester.widgetList<WorkPhones>(
        find.byType(WorkPhones),
      )) {
        final box = tester.getRect(find.byWidget(group));
        final front = tester.getRect(
          find
              .descendant(
                of: find.byWidget(group),
                matching: find.byType(WorkPhone),
              )
              .last,
        );
        expect(
          front.bottom,
          greaterThan(box.bottom),
          reason: group.project.slug,
        );
      }
    }
  });
}
