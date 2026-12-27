import 'dart:io';
import 'dart:ui' show FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/pages/home/hero_section.dart';
import 'package:sajon_portfolio/pages/services/services_stage.dart';
import 'package:sajon_portfolio/shell/footer.dart';
import 'package:sajon_portfolio/showcase/studio_phone.dart';
import 'package:sajon_portfolio/showcase/xray.dart';
import 'package:sajon_portfolio/showcase/xray_labels.dart';

import 'support/pump_site.dart';

/// Every `static const XrayEntry name` declared in the labels file.
List<String> _declaredLabelNames() {
  final source = File('lib/showcase/xray_labels.dart').readAsStringSync();
  return RegExp(r'static const XrayEntry (\w+)')
      .allMatches(source)
      .map((m) => m[1]!)
      .toList();
}

bool _hasWord(String source, String word) =>
    RegExp('\\b$word\\b').hasMatch(source);

FrameTiming _timing({
  required int startMicros,
  int buildMicros = 2000,
  int rasterMicros = 4000,
}) {
  final buildFinish = startMicros + buildMicros;
  final rasterFinish = buildFinish + rasterMicros;
  return FrameTiming(
    vsyncStart: startMicros,
    buildStart: startMicros,
    buildFinish: buildFinish,
    rasterStart: buildFinish,
    rasterFinish: rasterFinish,
    rasterFinishWallTime: rasterFinish,
    layerCacheCount: 0,
    layerCacheBytes: 0,
    pictureCacheCount: 0,
    pictureCacheBytes: 0,
    frameNumber: 1,
  );
}

void _report(WidgetTester tester, List<FrameTiming> timings) {
  tester.binding.platformDispatcher.onReportTimings!(timings);
}

Future<void> _turnOn(WidgetTester tester) async {
  await tester.tap(find.text(FooterCopy.xray));
  await tester.pumpAndSettle();
}

void main() {
  group('the labels are true', () {
    test('every label names two to four widgets, outside in', () {
      for (final entry in Xray.all) {
        expect(entry.names.length, inInclusiveRange(2, 4), reason: entry.label);
        // Names joined by the arrow and nothing else.
        expect(
          entry.label,
          matches(RegExp(r'^_?[A-Z]\w*( › _?[A-Z]\w*)+$')),
          reason: entry.label,
        );
      }
    });

    test('every name in a label is used in the file it points to', () {
      for (final entry in Xray.all) {
        final file = File('lib/${entry.file}');
        expect(file.existsSync(), isTrue, reason: entry.file);
        final source = file.readAsStringSync();
        for (final name in entry.names) {
          expect(
            _hasWord(source, name),
            isTrue,
            reason: '"$name" in "${entry.label}" is not in ${entry.file}',
          );
        }
      }
    });

    test('every label is in the list, and every one is put on a section', () {
      final declared = _declaredLabelNames();
      expect(Xray.all.length, declared.length);
      // Each name is used as Xray.name somewhere in lib/ outside the labels file.
      final libFiles = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => !f.path.endsWith('xray_labels.dart'))
          .map((f) => f.readAsStringSync())
          .join('\n');
      for (final name in declared) {
        expect(
          RegExp('Xray\\.$name\\b').hasMatch(libFiles),
          isTrue,
          reason: 'Xray.$name is written but never put on a section',
        );
      }
    });

    test('no two labels are the same words', () {
      final labels = Xray.all.map((e) => e.label).toList();
      expect(labels.toSet().length, labels.length);
    });
  });

  group('x-ray mode', () {
    testWidgets('is off at first: no outline, no label, no frame time', (
      tester,
    ) async {
      await pumpFullPage(tester, width: 1280);
      expect(find.text(Xray.hero.label), findsNothing);
      expect(find.text(Xray.topBar.label), findsNothing);
      expect(find.byType(XrayFrameTime), findsNothing);
    });

    testWidgets('the footer switch shows every label of the home page', (
      tester,
    ) async {
      await pumpFullPage(tester, width: 1280);
      await _turnOn(tester);
      for (final entry in <XrayEntry>[
        Xray.topBar,
        Xray.footer,
        Xray.hero,
        Xray.proof,
        Xray.homeWork,
        Xray.homeServices,
        Xray.homeAbout,
        Xray.cta,
      ]) {
        expect(find.text(entry.label), findsOneWidget, reason: entry.label);
      }
      expect(find.byType(XrayFrameTime), findsOneWidget);
    });

    testWidgets('turning it off takes them all away again', (tester) async {
      await pumpFullPage(tester, width: 1280);
      await _turnOn(tester);
      expect(find.text(Xray.hero.label), findsOneWidget);
      await _turnOn(tester);
      expect(find.text(Xray.hero.label), findsNothing);
      expect(find.byType(XrayFrameTime), findsNothing);
    });

    testWidgets('it changes no size and moves nothing', (tester) async {
      await pumpFullPage(tester, width: 1280);
      final hero = find.byType(HeroSection);
      final footer = find.byType(Footer);
      final heroBefore = tester.getRect(hero);
      final footerBefore = tester.getRect(footer);
      final windowBefore = tester.view.physicalSize;

      await _turnOn(tester);
      expect(tester.getRect(hero), heroBefore);
      expect(tester.getRect(footer), footerBefore);
      expect(tester.view.physicalSize, windowBefore);
    });

    testWidgets('a label never takes a tap from the page', (tester) async {
      await pumpFullPage(tester, width: 1280);
      await _turnOn(tester);
      // The switch is under no label of its own, and a link in the hero still works.
      expect(find.text(Xray.hero.label), findsOneWidget);
      final labelBox = tester.getRect(find.text(Xray.hero.label));
      expect(labelBox.isEmpty, isFalse);
      final ignore = find.ancestor(
        of: find.text(Xray.hero.label),
        matching: find.byType(IgnorePointer),
      );
      expect(ignore, findsWidgets);
    });

    testWidgets('the labels are not read out by a screen reader', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpFullPage(tester, width: 1280);
      await _turnOn(tester);
      expect(find.bySemanticsLabel(Xray.hero.label), findsNothing);
      semantics.dispose();
    });

    testWidgets('the switch tells a screen reader whether it is on', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpFullPage(tester, width: 1280);
      final node = find.bySemanticsLabel(FooterCopy.xray);
      expect(
        tester.getSemantics(node),
        isSemantics(hasToggledState: true, isToggled: false),
      );
      await _turnOn(tester);
      expect(
        tester.getSemantics(node),
        isSemantics(hasToggledState: true, isToggled: true),
      );
      semantics.dispose();
    });

    for (final light in <bool>[true, false]) {
      testWidgets('the stage of the Services page shows its two labels, in its '
          'block, ${light ? 'light' : 'dark'}', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpFullPage(
          tester,
          width: 1280,
          location: '/services/',
          light: light,
        );
        final stage = tester.getRect(find.byType(ServicesStage));
        final phone = tester.getRect(find.byType(StudioPhone));
        for (final entry in <XrayEntry>[Xray.servicesList, Xray.servicesDemo]) {
          expect(find.text(entry.label), findsNothing);
        }

        await _turnOn(tester);
        final tags = <Rect>[
          for (final entry in <XrayEntry>[Xray.servicesList, Xray.servicesDemo])
            tester.getRect(find.text(entry.label)),
        ];
        for (final tag in tags) {
          expect(stage.contains(tag.topLeft), isTrue, reason: '$tag');
          expect(stage.contains(tag.bottomRight), isTrue, reason: '$tag');
        }
        expect(tags.first.overlaps(tags.last), isFalse);
        expect(tester.getRect(find.byType(ServicesStage)), stage);
        expect(tester.getRect(find.byType(StudioPhone)), phone);
        expect(
          find.semantics.byLabel(
            RegExp(RegExp.escape(Xray.servicesDemo.label)),
          ),
          findsNothing,
        );
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }

    testWidgets('a footer on its own has no switch', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: Footer())),
        ),
      );
      expect(find.text(FooterCopy.xray), findsNothing);
    });
  });

  group('frame time', () {
    testWidgets('shows what the engine reports, and waits for the first', (
      tester,
    ) async {
      await pumpFullPage(tester, width: 1280);
      await _turnOn(tester);
      expect(find.textContaining('waiting for a frame'), findsOneWidget);

      _report(tester, <FrameTiming>[_timing(startMicros: 0)]);
      await tester.pump();
      // Vsync to raster end is 6 ms here: 2 ms to build and 4 ms to draw.
      expect(
        find.text('Frame 6.0 ms   build 2.0   raster 4.0'),
        findsOneWidget,
      );
    });

    testWidgets('changes at most twice a second, and averages the frames', (
      tester,
    ) async {
      await pumpFullPage(tester, width: 1280);
      await _turnOn(tester);
      _report(tester, <FrameTiming>[_timing(startMicros: 0)]);
      await tester.pump();

      // 100 ms later: too soon, so the number stays.
      _report(tester, <FrameTiming>[
        _timing(startMicros: 100000, buildMicros: 6000, rasterMicros: 8000),
      ]);
      await tester.pump();
      expect(find.textContaining('Frame 6.0 ms'), findsOneWidget);

      // 600 ms later: it updates, and it is the mean of the three frames so far.
      _report(tester, <FrameTiming>[
        _timing(startMicros: 600000, buildMicros: 1000, rasterMicros: 2000),
      ]);
      await tester.pump();
      // Totals 6, 14 and 3 ms. Build 2, 6 and 1. Raster 4, 8 and 2.
      expect(
        find.text('Frame 7.7 ms   build 3.0   raster 4.7'),
        findsOneWidget,
      );
    });

    testWidgets('stops listening when x-ray mode goes off', (tester) async {
      await pumpFullPage(tester, width: 1280);
      await _turnOn(tester);
      await _turnOn(tester);
      // A callback left behind would write to a readout that is gone, and throw.
      _report(tester, <FrameTiming>[_timing(startMicros: 1000000)]);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
