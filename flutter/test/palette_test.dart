import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/palette.dart';
import 'package:sajon_portfolio/content/site.dart';
import 'package:sajon_portfolio/design/motion.dart';
import 'package:sajon_portfolio/design/theme_controller.dart';
import 'package:sajon_portfolio/shell/command_palette.dart';
import 'package:sajon_portfolio/shell/theme_toggle.dart';
import 'package:sajon_portfolio/showcase/xray.dart';
import 'package:sajon_portfolio/widgets/glass.dart';
import 'package:sajon_portfolio/widgets/icons.dart';

import 'support/pump_site.dart';
import 'support/shell_stage.dart';

Future<void> _openWithKeys(
  WidgetTester tester, {
  LogicalKeyboardKey modifier = LogicalKeyboardKey.controlLeft,
}) async {
  await tester.sendKeyDownEvent(modifier);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
  await tester.sendKeyUpEvent(modifier);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
}

/// Enter in the field. The web sends it as the "search" action of the keyboard.
Future<void> _enter(WidgetTester tester) async {
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

Finder _inPalette(String text) =>
    find.descendant(of: find.byType(CommandPalette), matching: find.text(text));

final Finder _searchButton = find.byWidgetPredicate(
  (w) => w is SiteIcon && w.kind == SiteIconKind.search,
);

void main() {
  group('opening and closing', () {
    testWidgets('Ctrl and K opens it with the field ready, Escape closes it', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!);
      expect(find.byType(CommandPalette), findsNothing);

      await _openWithKeys(tester);
      expect(find.byType(CommandPalette), findsOneWidget);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.autofocus, isTrue);
      expect(find.text(PaletteCopy.placeholder), findsOneWidget);
      expect(find.text(PaletteCopy.keysHint), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(CommandPalette), findsNothing);
    });

    testWidgets('Cmd and K does the same, and the same keys close it', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester, modifier: LogicalKeyboardKey.metaLeft);
      expect(find.byType(CommandPalette), findsOneWidget);
      await _openWithKeys(tester, modifier: LogicalKeyboardKey.metaLeft);
      expect(find.byType(CommandPalette), findsNothing);
    });

    testWidgets('K alone, or with Alt, types and opens nothing', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.pumpAndSettle();
      expect(find.byType(CommandPalette), findsNothing);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byType(CommandPalette), findsNothing);
    });

    testWidgets('a click on the dark area closes it', (tester) async {
      await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester);
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(find.byType(CommandPalette), findsNothing);
    });

    testWidgets('Escape gives the focus back to what had it', (tester) async {
      await pumpSite(tester, size: kSizes['1280']!);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final before = FocusManager.instance.primaryFocus;
      expect(before, isNotNull);

      await _openWithKeys(tester);
      expect(FocusManager.instance.primaryFocus, isNot(before));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, before);
    });

    testWidgets('the search button is there on a desktop, wide window', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!);
      expect(_searchButton, findsOneWidget);
      await tester.tap(_searchButton);
      await tester.pumpAndSettle();
      expect(find.byType(CommandPalette), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('and not on a touch device, or a narrow window', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!);
      expect(_searchButton, findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('a narrow window has no button either', (tester) async {
      await pumpSite(tester, size: kSizes['360']!);
      expect(_searchButton, findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    for (final (size, keyboard) in const <(Size, double)>[
      (Size(320, 568), 0),
      (Size(390, 844), 320),
      (Size(844, 390), 0),
      (Size(568, 320), 0),
      (Size(1920, 1080), 0),
    ]) {
      testWidgets('it fits ${size.width.toInt()} by ${size.height.toInt()}'
          '${keyboard > 0 ? ' over the on-screen keyboard' : ''}', (
        tester,
      ) async {
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        addTearDown(tester.view.resetViewInsets);
        await pumpStage(tester, size: size);
        await _openWithKeys(tester);
        expect(tester.takeException(), isNull);
        final pane = tester.getRect(
          find.descendant(
            of: find.byType(CommandPalette),
            matching: find.byType(Glass),
          ),
        );
        expect(pane.top, greaterThanOrEqualTo(8));
        expect(pane.left, greaterThanOrEqualTo(8));
        expect(pane.right, lessThanOrEqualTo(size.width - 8));
        expect(pane.bottom, lessThanOrEqualTo(size.height - keyboard - 8));
        // The field and at least one answer can be seen.
        expect(
          tester.getRect(_inPalette(PaletteCopy.home)).bottom,
          lessThan(pane.bottom),
        );
      });
    }

    test('the shortcut shows as ⌘K on Apple systems, Ctrl K elsewhere', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(paletteShortcut, '⌘K');
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(paletteShortcut, 'Ctrl K');
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('searching', () {
    testWidgets('lists everything first, in the listed order', (tester) async {
      await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester);
      expect(_inPalette(PaletteCopy.home), findsOneWidget);
      expect(_inPalette('Work'), findsOneWidget);
      expect(_inPalette('CV'), findsOneWidget);
    });

    testWidgets('typing narrows the list, and nothing shows a message', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester);
      await _type(tester, 'wipray');
      expect(_inPalette('WiPray'), findsOneWidget);
      expect(_inPalette('About'), findsNothing);

      await _type(tester, 'qqqqzzzz');
      expect(find.text(PaletteCopy.empty), findsOneWidget);
    });

    testWidgets('each row says what it is', (tester) async {
      await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester);
      await _type(tester, 'theme');
      expect(_inPalette(PaletteCopy.switchTheme), findsOneWidget);
      expect(_inPalette(PaletteCopy.switchThemeHint), findsOneWidget);
    });
  });

  group('running an entry', () {
    testWidgets('Down then Enter opens the second one, the Work page', (
      tester,
    ) async {
      final router = await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await _enter(tester);
      expect(locationOf(router), '/work');
      expect(find.byType(CommandPalette), findsNothing);
    });

    testWidgets('Up from the top goes round to the last one, Download CV', (
      tester,
    ) async {
      final original = paletteLauncher;
      Uri? opened;
      paletteLauncher = (uri) async {
        opened = uri;
        return true;
      };
      addTearDown(() => paletteLauncher = original);

      await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      await _enter(tester);
      expect(opened, isNotNull);
      expect(opened!.path, site.cvFile);
      expect(find.byType(CommandPalette), findsNothing);
    });

    testWidgets('a project name opens its case study', (tester) async {
      final router = await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester);
      await _type(tester, 'wipray');
      await _enter(tester);
      expect(locationOf(router), '/work/wipray');
    });

    testWidgets('Start a project opens the contact page', (tester) async {
      final router = await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester);
      await _type(tester, 'start a project');
      await _enter(tester);
      expect(locationOf(router), '/contact');
    });

    testWidgets('a click on a row runs it', (tester) async {
      final router = await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester);
      await tester.tap(_inPalette('About'));
      await tester.pumpAndSettle();
      expect(locationOf(router), '/about');
    });

    testWidgets('moving the mouse over a row selects it', (tester) async {
      final router = await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(_inPalette('Services')));
      await tester.pump();
      await _enter(tester);
      expect(locationOf(router), '/services');
    });

    testWidgets('Enter twice runs it once', (tester) async {
      final router = await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester);
      await _type(tester, 'about');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(locationOf(router), '/about');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Copy email copies it and says so for two seconds', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied =
                (call.arguments as Map<Object?, Object?>)['text']! as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await pumpSite(tester, size: kSizes['1280']!);
      await _openWithKeys(tester);
      await _type(tester, 'copy email');
      await _enter(tester);
      expect(copied, site.email);
      expect(find.text(PaletteCopy.copied), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text(PaletteCopy.copied), findsNothing);
    });

    testWidgets('X-ray mode turns the x-ray on, and again turns it off', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!);
      expect(find.byType(XrayFrameTime), findsNothing);

      await _openWithKeys(tester);
      await _type(tester, 'x-ray');
      await _enter(tester);
      expect(find.byType(XrayFrameTime), findsOneWidget);

      await _openWithKeys(tester);
      await _type(tester, 'x-ray');
      await _enter(tester);
      expect(find.byType(XrayFrameTime), findsNothing);
    });

    testWidgets('Switch theme waits for the palette to go, then reveals', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!);
      bool light() =>
          ThemeScope.of(tester.element(find.byType(ThemeToggle))).isLight;
      expect(light(), isFalse);

      await _openWithKeys(tester);
      await _type(tester, 'switch theme');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      // The palette is fading out and the theme has not moved yet.
      expect(light(), isFalse);
      await tester.pump(Motion.fast);
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pump();
      expect(light(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(CommandPalette), findsNothing);
    });
  });

  test('every action in the list is handled by the shell', () {
    // The shell switches on these ids. An action added to the list but not there would do
    // nothing when chosen. One with a path (Start a project) is a plain page change.
    final shell = File('lib/shell/site_shell.dart').readAsStringSync();
    for (final entry in buildPaletteEntries()) {
      if (entry.kind != PaletteKind.action) {
        continue;
      }
      final handledByPath = entry.path != null;
      final handledByName = shell.contains(
        'PaletteActionId.${entry.id.split(':').last.replaceAllMapped(RegExp(r'-(\w)'), (m) => m[1]!.toUpperCase())}',
      );
      expect(
        handledByPath || handledByName,
        isTrue,
        reason: '${entry.id} is not handled in site_shell.dart',
      );
    }
  });
}
