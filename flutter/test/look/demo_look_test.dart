import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/app.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/pages/services/stage_tabs.dart';
import 'package:sajon_portfolio/showcase/studio_clock.dart';
import 'package:sajon_portfolio/showcase/studio_phone.dart';
import 'package:sajon_portfolio/showcase/studio_widgets.dart';
import 'package:sajon_portfolio/widgets/pressable.dart';

import '../support/pump_site.dart';

// Temporary camera for the stage. Deleted before the hand over.
// A state is the number of a service, and then what to do in it: `3>Pay>Tap the code to pay`.
void main() {
  const sizes = String.fromEnvironment('SIZES', defaultValue: '1440x900');
  const states = String.fromEnvironment('STATES', defaultValue: '0,1,2,3,4,5');
  const theme = String.fromEnvironment('THEME', defaultValue: 'light');
  const crop = bool.fromEnvironment('CROP');
  const live = bool.fromEnvironment('LIVE');
  const at = int.fromEnvironment('AT');
  const columns = int.fromEnvironment('COLS', defaultValue: 3);
  const out = '/tmp/pf/looks/services';

  Finder control(String label) =>
      find.byWidgetPredicate((w) => w is StudioTap && w.semanticLabel == label);

  for (final entry in sizes.split(',')) {
    final parts = entry.split('x').map(double.parse).toList();
    String name(int i) => '$out/stage_${entry}_${theme}_$i.png';
    for (final (i, state) in states.split(',').indexed) {
      testWidgets('$entry $state', (tester) async {
        debugDisableShadows = false;
        studioHoldStill = !live;
        try {
          await pumpSite(
            tester,
            size: Size(parts[0], parts[1]),
            location: '/services/',
            light: theme == 'light',
            settle: false,
          );
          Future<void> wait(int ms) async {
            for (var t = 0; t < ms; t += 50) {
              await tester.pump(const Duration(milliseconds: 50));
            }
          }

          await wait(1500);
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          final steps = state.split('>');
          final index = int.parse(steps.first);
          final tab = tester.widget<Pressable>(
            find
                .ancestor(
                  of: find.text(stageName(services[index])),
                  matching: find.byType(Pressable),
                )
                .first,
          );
          tab.onPressed!();
          await wait(1500);
          for (final step in steps.skip(1)) {
            // g1 picks service 1 and does not wait.
            final go = step.startsWith('g')
                ? int.tryParse(step.substring(1))
                : null;
            if (go != null) {
              tester
                  .widget<Pressable>(
                    find
                        .ancestor(
                          of: find.text(stageName(services[go])),
                          matching: find.byType(Pressable),
                        )
                        .first,
                  )
                  .onPressed!();
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 16));
              continue;
            }
            if (step.startsWith('w')) {
              final ms = int.tryParse(step.substring(1));
              if (ms != null) {
                await wait(ms);
                continue;
              }
            }
            final target = control(step).evaluate().isNotEmpty
                ? control(step).first
                : find.text(step).first;
            await tester.tap(target, warnIfMissed: true);
            await wait(900);
          }
          if (at > 0) {
            tester
                .state<ScrollableState>(find.byType(Scrollable).first)
                .position
                .jumpTo(at.toDouble());
            await wait(600);
          }
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await tester.pump();
          Directory(out).createSync(recursive: true);
          await expectLater(
            crop ? find.byType(StudioPhone) : find.byType(SiteApp),
            matchesGoldenFile(name(i)),
          );
        } finally {
          debugDisableShadows = true;
          studioHoldStill = false;
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
    testWidgets('$entry sheet', (tester) async {
      await tester.runAsync(() async {
        final images = <ui.Image>[];
        for (var i = 0; i < states.split(',').length; i++) {
          final file = File(name(i));
          if (file.existsSync()) {
            images.add(await decodeImageFromList(file.readAsBytesSync()));
          }
        }
        final w = images.map((i) => i.width).reduce(math.max) + 20;
        final h = images.map((i) => i.height).reduce(math.max) + 20;
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)..drawColor(Colors.white, BlendMode.src);
        for (final (i, image) in images.indexed) {
          canvas.drawImage(
            image,
            Offset((i % columns) * w + 10.0, (i ~/ columns) * h + 10.0),
            Paint(),
          );
        }
        final sheet = await recorder.endRecording().toImage(
          w * math.min(columns, images.length),
          h * (images.length / columns).ceil(),
        );
        final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
        File('$out/sheet_${entry}_$theme.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    });
  }
}
