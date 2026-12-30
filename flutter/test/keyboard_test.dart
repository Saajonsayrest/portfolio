import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/pages/contact/brief_builder.dart';
import 'package:sajon_portfolio/pages/services/stage_tabs.dart';
import 'package:sajon_portfolio/shell/bottom_bar.dart';
import 'package:sajon_portfolio/shell/footer.dart';
import 'package:sajon_portfolio/showcase/studio_phone.dart';
import 'package:sajon_portfolio/widgets/pressable.dart';

import 'support/pump_site.dart';

// Phase 9: the keyboard walk (interaction rule 4). Tab goes through the top bar, the page and the
// bottom bar in reading order, every stop shows the 2px accent ring, Enter and Space act.

Future<void> _tab(WidgetTester tester, {bool backwards = false}) async {
  if (backwards) {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  }
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  if (backwards) {
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  }
  await tester.pump();
}

/// The [Pressable] that holds [node], or null when it is something else (a text field).
Element? _pressableOf(FocusNode node) {
  Element? found;
  node.context!.visitAncestorElements((element) {
    if (element.widget is Pressable) {
      found = element;
      return false;
    }
    return true;
  });
  return found;
}

bool _inTextField(FocusNode node) {
  var inside = node.context!.widget is EditableText;
  node.context!.visitAncestorElements((element) {
    if (element.widget is EditableText) {
      inside = true;
      return false;
    }
    return true;
  });
  return inside;
}

bool _isScrubber(FocusNode node) {
  var found = false;
  node.context!.visitAncestorElements((element) {
    if (element.widget.runtimeType.toString() == '_Scrubber') {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

/// What a screen reader would say for the stop: the label, or the first text inside.
String _labelOf(FocusNode node) {
  final element = _pressableOf(node);
  if (element == null) {
    return '';
  }
  final label = (element.widget as Pressable).semanticLabel;
  if (label != null) {
    return label;
  }
  String text = '';
  void visit(Element child) {
    if (text.isNotEmpty) {
      return;
    }
    final widget = child.widget;
    if (widget is Text && widget.data != null) {
      text = widget.data!;
      return;
    }
    child.visitChildren(visit);
  }

  element.visitChildren(visit);
  return text;
}

/// The focused widget and the eight widgets above it, for a failure message.
String _describe(FocusNode node) {
  final chain = <String>[node.context!.widget.runtimeType.toString()];
  node.context!.visitAncestorElements((element) {
    chain.add(element.widget.runtimeType.toString());
    return chain.length < 9;
  });
  return '${chain.join(' < ')} at ${node.rect}';
}

final Finder _ring = find.byWidgetPredicate((widget) {
  if (widget is! DecoratedBox) {
    return false;
  }
  final decoration = widget.decoration;
  return decoration is BoxDecoration &&
      decoration.border is Border &&
      (decoration.border! as Border).top.width == 2;
});

class _Stop {
  const _Stop(this.node, this.rect, this.label);
  final FocusNode node;
  final Rect rect;
  final String label;

  @override
  String toString() => '"$label" at ${rect.topLeft}';
}

/// Presses Tab until the focus comes back to the first stop, and returns every stop. Every
/// stop must be a pressable thing with its ring showing, or a text field.
Future<List<_Stop>> _walk(WidgetTester tester, {int max = 400}) async {
  final stops = <_Stop>[];
  for (var press = 1; press <= max; press++) {
    await _tab(tester);
    final node = FocusManager.instance.primaryFocus;
    expect(node, isNotNull, reason: 'Tab press $press left nothing focused');
    if (node!.context == null) {
      fail('Tab press $press focused a node that is not in the tree');
    }
    if (stops.isNotEmpty && identical(node, stops.first.node)) {
      return stops;
    }
    if (stops.isNotEmpty && identical(node, stops.last.node)) {
      fail('Tab press $press did not move: stuck on ${stops.last}');
    }
    final pressable = _pressableOf(node);
    if (_isScrubber(node)) {
      // The seek bar of the live phone draws its own focus ring on the thumb.
    } else if (pressable != null) {
      expect(
        find.descendant(
          of: find.byElementPredicate(
            (element) => identical(element, pressable),
          ),
          matching: _ring,
        ),
        findsWidgets,
        reason: 'no focus ring on "${_labelOf(node)}" (press $press)',
      );
    } else {
      expect(
        _inTextField(node),
        isTrue,
        reason:
            'press $press focused something that is neither a pressable '
            'thing nor a text field: ${_describe(node)}',
      );
    }
    stops.add(_Stop(node, node.rect, _labelOf(node)));
  }
  fail('Tab never came back to the start after $max presses');
}

/// Tabs until [test] is true for the focused node. Returns it.
Future<FocusNode> _tabUntil(
  WidgetTester tester,
  bool Function(FocusNode node) test, {
  int max = 120,
}) async {
  for (var press = 1; press <= max; press++) {
    await _tab(tester);
    final node = FocusManager.instance.primaryFocus;
    if (node?.context != null && test(node!)) {
      return node;
    }
  }
  fail('Tab did not reach the wanted stop in $max presses');
}

void main() {
  final paths = siteRoutes.map((route) => route.path).toList();

  group('Tab walks every page in reading order', () {
    // A window as tall as the page, so nothing scrolls and every position stays put.
    for (final width in <double>[1280, 360]) {
      for (final path in paths) {
        testWidgets('${width.toInt()}px: $path', (tester) async {
          await pumpFullPage(tester, width: width, location: path);
          final stops = await _walk(tester);

          expect(stops.length, greaterThan(5), reason: 'too few stops: $stops');
          // The first stop is in the top bar. The last one of the page is in the footer, and on a
          // phone the bar at the bottom comes after it.
          expect(
            stops.first.label,
            'Sajon Shrestha, home',
            reason: 'first stop is ${stops.first}',
          );
          expect(stops.first.rect.top, lessThan(100));
          final bar = <String>[
            for (final item in mainNav) item.label,
            ShellCopy.start,
          ];
          final hasBar = find.byType(BottomBar).evaluate().isNotEmpty;
          expect(hasBar, width == 360);
          if (hasBar) {
            expect(<String>[
              for (final stop in stops.skip(stops.length - bar.length))
                stop.label,
            ], bar);
          }
          final lastOfPage =
              stops[stops.length - 1 - (hasBar ? bar.length : 0)];
          final footerTop = tester.getTopLeft(find.byType(Footer)).dy;
          expect(
            lastOfPage.rect.top,
            greaterThanOrEqualTo(footerTop),
            reason: 'last stop is $lastOfPage, the footer starts at $footerTop',
          );

          // Reading order: the next stop is never well above the one before it. The exception is
          // the next column, which may start higher than where the last column ended.
          for (var i = 1; i < stops.length; i++) {
            final before = stops[i - 1].rect;
            final now = stops[i].rect;
            expect(
              now.top >= before.top - 64 || now.left >= before.right,
              isTrue,
              reason: '${stops[i]} comes after ${stops[i - 1]}',
            );
          }

          // Everything focusable is really on the page: no stop is hidden off screen.
          final size = tester.view.physicalSize;
          for (final stop in stops) {
            expect(
              Offset.zero & size,
              isNot(predicate<Rect>((screen) => !screen.overlaps(stop.rect))),
              reason: '$stop is outside the page',
            );
          }
        });
      }
    }

    testWidgets(
      'home: the two hero buttons come first, then the apps and the arrows',
      (tester) async {
        await pumpFullPage(tester, width: 1280);
        final stops = await _walk(tester);
        final labels = stops.map((stop) => stop.label).toList();

        final second = labels.indexOf(HomeCopy.secondaryCta);
        expect(second, isPositive);
        final last = second + heroApps.length + 3;
        expect(labels.sublist(second - 1, last), <String>[
          HomeCopy.primaryCta,
          HomeCopy.secondaryCta,
          for (final app in heroApps) app.show,
          HomeCopy.reelPrevious,
          HomeCopy.reelNext,
        ]);
      },
    );

    // The player is the scene with the most controls: play, the small player, the seek bar, three
    // qualities and the weak network.
    for (final width in <double>[1280, 360]) {
      testWidgets('services, ${width.toInt()}px: Tab goes through the demo '
          'phone in one run', (tester) async {
        await pumpFullPage(
          tester,
          width: width,
          location: '/services/#playback',
        );
        final stops = await _walk(tester);
        List<int> stopsIn<T extends Widget>() => <int>[
          for (final (i, stop) in stops.indexed)
            if (stop.node.context!.findAncestorWidgetOfExactType<T>() != null)
              i,
        ];
        final phone = stopsIn<StudioPhone>();
        expect(phone, hasLength(7));
        expect(phone.last - phone.first, 6, reason: 'one run: $stops');
        final body = tester.getRect(find.byType(StudioPhone));
        for (final i in phone) {
          expect(body.contains(stops[i].rect.center), isTrue);
        }

        // The six names are one stop. On a small screen they stand under the phone and come after
        // it, on a large one they stand at its left and come first.
        final names = stopsIn<StageTabs>();
        expect(names, hasLength(1));
        expect(names.single > phone.last, width == 360);
      });
    }

    testWidgets('Shift and Tab goes back one stop', (tester) async {
      await pumpSite(tester, size: kSizes['1280']!, location: '/work/');
      await _tab(tester);
      await _tab(tester);
      final second = FocusManager.instance.primaryFocus;
      await _tab(tester);
      expect(FocusManager.instance.primaryFocus, isNot(second));
      await _tab(tester, backwards: true);
      expect(FocusManager.instance.primaryFocus, second);
    });
  });

  group('The bar at the bottom of a phone', () {
    bool inBar(FocusNode node) =>
        node.context!.findAncestorWidgetOfExactType<BottomBar>() != null;

    testWidgets('Shift and Tab from the start of the page goes to it', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['360']!);
      final labels = <String>[];
      for (var press = 1; press <= mainNav.length + 1; press++) {
        await _tab(tester, backwards: true);
        final node = FocusManager.instance.primaryFocus!;
        expect(inBar(node), isTrue, reason: _describe(node));
        labels.add(_labelOf(node));
      }
      expect(labels, <String>[
        ShellCopy.start,
        for (final item in mainNav.reversed) item.label,
      ]);
    });

    testWidgets('Enter on a page opens it, and Tab starts again at the top', (
      tester,
    ) async {
      final router = await pumpSite(tester, size: kSizes['360']!);
      for (var press = 0; press < 4; press++) {
        await _tab(tester, backwards: true);
      }
      final focus = FocusManager.instance.primaryFocus!;
      expect(_labelOf(focus), 'Services');
      expect(inBar(focus), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settleAfterLink(tester);
      expect(locationOf(router), '/services');
      await _tab(tester);
      expect(
        _labelOf(FocusManager.instance.primaryFocus!),
        'Sajon Shrestha, home',
      );
    });

    testWidgets('it is out of reach while the search window is open', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['360']!);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      for (var press = 1; press <= 4; press++) {
        await _tab(tester, backwards: true);
        expect(inBar(FocusManager.instance.primaryFocus!), isFalse);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await _tab(tester, backwards: true);
      expect(inBar(FocusManager.instance.primaryFocus!), isTrue);
    });
  });

  group('The brief builder', () {
    BriefBuilderState stateOf(WidgetTester tester) =>
        tester.state<BriefBuilderState>(find.byType(BriefBuilder));

    bool isChip(FocusNode node, String label) =>
        _labelOf(node).toUpperCase() == label.toUpperCase();

    testWidgets('a need is chosen with Space, and Enter on Next moves on', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!, location: '/contact/');
      await _tabUntil(tester, (node) => isChip(node, 'New app'));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(stateOf(tester).brief.types, <String>{'new-app'});

      // Space again takes it away. Enter chooses it as well.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(stateOf(tester).brief.types, isEmpty);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(stateOf(tester).brief.types, <String>{'new-app'});

      await _tabUntil(tester, (node) => _labelOf(node) == ContactCopy.next);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(stateOf(tester).step, 1);
      expect(find.text('Step 2 of 4'), findsOneWidget);
    });

    testWidgets('Enter on Next with nothing chosen shows the error and stays', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!, location: '/contact/');
      await _tabUntil(tester, (node) => _labelOf(node) == ContactCopy.next);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(stateOf(tester).step, 0);
      expect(find.text(ContactCopy.errorType), findsOneWidget);
    });

    testWidgets('the keyboard can walk all four steps to the review', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!, location: '/contact/');

      Future<void> choose(String label) async {
        await _tabUntil(tester, (node) => isChip(node, label));
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
      }

      Future<void> press(String label) async {
        await _tabUntil(tester, (node) => _labelOf(node) == label);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      }

      await choose('New app');
      await press(ContactCopy.next);
      await choose('Both');
      await press(ContactCopy.next);
      await choose('1 to 3 months');
      await press(ContactCopy.next);
      expect(stateOf(tester).step, 3);

      await choose('2,000 to 5,000');
      // The fields take typed text from the keyboard.
      await _tabUntil(tester, _inTextField);
      tester.testTextInput.enterText('Asha Rai');
      await tester.pumpAndSettle();
      await _tabUntil(tester, _inTextField);
      tester.testTextInput.enterText(
        'A video app for a small school network. Teachers upload lessons.',
      );
      await tester.pumpAndSettle();
      await press(ContactCopy.review);
      expect(stateOf(tester).step, BriefBuilderState.reviewStep);
      expect(stateOf(tester).brief.name, 'Asha Rai');
    });
  });
}
