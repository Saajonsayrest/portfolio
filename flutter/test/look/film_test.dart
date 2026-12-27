import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sajon_portfolio/app.dart';
import 'package:sajon_portfolio/design/theme_controller.dart';
import 'package:sajon_portfolio/router/router.dart';
import 'package:sajon_portfolio/shell/theme_toggle.dart';
import 'package:sajon_portfolio/widgets/pop_from.dart';
import 'package:sajon_portfolio/widgets/pressable.dart';

import '../support/pump_site.dart';

// A film camera, not a check: puts the frames of a movement side by side in one picture. It does
// nothing unless it is told what to film:
//
//   flutter test test/look/film_test.dart --dart-define=FILM=turn --dart-define=PAGE=/work/ \
//     --dart-define=TO=Services --dart-define=THEME=dark --dart-define=OUT=/tmp/film.png
//
// FILM   turn (press the menu button TO), theme (press the theme button), scroll (BY pixels a frame)
// SIZE   the window, STEP ms between two pictures, COUNT pictures, FROM where the page is scrolled
void main() {
  const film = String.fromEnvironment('FILM');
  const page = String.fromEnvironment('PAGE', defaultValue: '/');
  const to = String.fromEnvironment('TO', defaultValue: 'Services');
  const theme = String.fromEnvironment('THEME', defaultValue: 'dark');
  const window = String.fromEnvironment('SIZE', defaultValue: '1440x900');
  const step = int.fromEnvironment('STEP', defaultValue: 64);
  const count = int.fromEnvironment('COUNT', defaultValue: 20);
  const from = int.fromEnvironment('FROM');
  const by = int.fromEnvironment('BY', defaultValue: 20);
  const out = String.fromEnvironment('OUT', defaultValue: '/tmp/film.png');

  if (film.isEmpty) {
    test('nothing to film', () {});
    return;
  }

  testWidgets('$film $page', (tester) async {
    debugDisableShadows = false;
    try {
      final parts = window.split('x').map(double.parse).toList();
      final size = Size(parts[0], parts[1]);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = buildRouter(initialLocation: page);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        SiteApp(
          router: router,
          themeController: ThemeController(initialLight: theme == 'light'),
        ),
      );
      Future<void> run(int ms) async {
        for (var t = 0; t < ms; t += 16) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      await run(1600);
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      while (position.pixels < from) {
        position.jumpTo((position.pixels + 300).clamp(0, from).toDouble());
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await run(1200);

      switch (film) {
        case 'turn':
          final button = tester.element(
            find
                .ancestor(
                  of: find.text(to).hitTestable(),
                  matching: find.byType(Pressable),
                )
                .first,
          );
          LastPressed.note(button, 22);
          GoRouter.of(button).go('/${to.toLowerCase()}/');
          await tester.pump();
        case 'theme':
          await tapThemeToggle(tester);
          expect(find.byType(ThemeToggle), findsWidgets);
      }

      final shots = <ui.Image>[];
      for (var i = 0; i < count; i++) {
        final layer =
            tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        await tester.runAsync(() async {
          shots.add(await layer.toImage(Offset.zero & size, pixelRatio: 0.3));
          // Pictures of the new page load outside the test clock.
          await Future<void>.delayed(const Duration(milliseconds: 20));
        });
        for (var t = 0; t < step; t += 16) {
          if (film == 'scroll') {
            position.jumpTo(
              (position.pixels + by).clamp(0, position.maxScrollExtent),
            );
          }
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      const columns = 5;
      final w = shots.first.width + 6.0;
      final h = shots.first.height + 6.0;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (final (i, shot) in shots.indexed) {
        canvas.drawImage(
          shot,
          Offset(i % columns * w, (i ~/ columns) * h),
          Paint(),
        );
      }
      await tester.runAsync(() async {
        final strip = await recorder.endRecording().toImage(
          (columns * w).round(),
          ((count / columns).ceil() * h).round(),
        );
        final bytes = await strip.toByteData(format: ui.ImageByteFormat.png);
        File(out)
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      });
      await run(2000);
    } finally {
      debugDisableShadows = true;
    }
  });
}
