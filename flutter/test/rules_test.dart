import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/widgets/pressable.dart';
import 'package:url_launcher/link.dart';

import 'support/pump_site.dart';

// Phase 9: the interaction rules of plan/02-design.md that no other test covers. Rule 4 is in
// keyboard_test.dart, rule 6 in navigation_test.dart, rule 8 in a11y_test.dart.
void main() {
  final paths = <String>[...siteRoutes.map((route) => route.path)];
  const sizes = <String, Size>{'360': Size(360, 800), '1280': Size(1280, 800)};

  group('Rule 1: every link is a real anchor', () {
    for (final entry in sizes.entries) {
      for (final path in paths) {
        testWidgets('${entry.key}px: $path', (tester) async {
          await pumpFullPage(tester, width: entry.value.width, location: path);
          final links = tester
              .widgetList<Pressable>(find.byType(Pressable))
              .where((pressable) => pressable.isLink)
              .length;
          expect(links, greaterThan(3));
          // Each link-shaped control sits inside a `Link`, which is an <a href> in the browser.
          for (final element in find.byType(Pressable).evaluate()) {
            if ((element.widget as Pressable).isLink) {
              var inside = false;
              element.visitAncestorElements((ancestor) {
                if (ancestor.widget is Link) {
                  inside = true;
                  return false;
                }
                return true;
              });
              expect(inside, isTrue, reason: 'a link control with no Link');
            }
          }
          // And each `Link` has a target the browser can open.
          for (final link in tester.widgetList<Link>(find.byType(Link))) {
            final uri = link.uri!;
            // The CV link is made from the page address, which is a file path on the VM.
            final cv = uri.path.endsWith('.pdf');
            expect(
              uri.hasScheme
                  ? <String>['https', 'mailto', 'tel', if (cv) 'file']
                  : <String>[''],
              contains(uri.scheme),
              reason: '$uri is not a path, https, mailto or tel link',
            );
            if (!uri.hasScheme) {
              expect(uri.path, startsWith('/'));
            }
          }
        });
      }
    }
  });

  group('Rule 2: text is selectable, buttons and chips are not', () {
    for (final path in paths) {
      testWidgets(path, (tester) async {
        await pumpSite(tester, size: sizes['1280']!, location: path);
        // One selection area around the whole page, so a drag can cross sections.
        expect(find.byType(SelectionArea), findsOneWidget);
        // The content of every pressable thing opts out of it.
        final pressables = find.byType(Pressable);
        expect(pressables, findsWidgets);
        for (final element in pressables.evaluate()) {
          final disabled = find.descendant(
            of: find.byElementPredicate((e) => identical(e, element)),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is SelectionContainer && widget.registrar == null,
            ),
          );
          expect(disabled, findsWidgets, reason: 'a Pressable can be selected');
        }
      });
    }
  });

  group('Rule 3: a pointer cursor on everything clickable', () {
    for (final entry in sizes.entries) {
      for (final path in paths) {
        testWidgets('${entry.key}px: $path', (tester) async {
          await pumpFullPage(tester, width: entry.value.width, location: path);
          final detectors = find.descendant(
            of: find.byType(Pressable),
            matching: find.byType(FocusableActionDetector),
          );
          expect(detectors, findsWidgets);
          for (final detector in tester.widgetList<FocusableActionDetector>(
            detectors,
          )) {
            if (detector.enabled) {
              expect(detector.mouseCursor, SystemMouseCursors.click);
            }
          }
        });
      }
    }
  });

  group('Rule 5: the tab title follows the page', () {
    for (final route in siteRoutes) {
      testWidgets(route.path, (tester) async {
        await pumpSite(tester, size: sizes['1280']!, location: route.path);
        final titles = tester
            .widgetList<Title>(find.byType(Title))
            .map((title) => title.title)
            .toList();
        expect(titles, contains(route.title));
        expect(route.title, isNotEmpty);
      });
    }

    testWidgets('every page has a different title', (tester) async {
      final titles = siteRoutes.map((route) => route.title).toList();
      expect(titles.toSet().length, titles.length);
    });

    testWidgets('an unknown path gets the not found title', (tester) async {
      await pumpSite(tester, size: sizes['1280']!, location: '/nope/');
      final titles = tester
          .widgetList<Title>(find.byType(Title))
          .map((title) => title.title)
          .toList();
      expect(titles, contains(notFoundTitle));
    });
  });

  group('Rule 9: text can grow without clipping', () {
    // The visitor's text size setting, up to 200 per cent (WCAG 1.4.4). Browser zoom shrinks the
    // window instead, which `layout_test.dart` covers down to 320px.
    for (final scale in <double>[1.5, 2.0]) {
      for (final entry in sizes.entries) {
        for (final path in paths) {
          testWidgets('x$scale text, ${entry.key}px: $path', (tester) async {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            // The whole page, so sections far down are built and measured too.
            await pumpFullPage(
              tester,
              width: entry.value.width,
              location: path,
            );
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });
}
