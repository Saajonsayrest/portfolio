import 'dart:ui' show SemanticsRole, SemanticsValidationResult;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/brief.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/site.dart';
import 'package:sajon_portfolio/design/breakpoints.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/shape.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/pages/contact/answer_grid.dart';
import 'package:sajon_portfolio/pages/contact/brief_builder.dart';
import 'package:sajon_portfolio/pages/contact/brief_summary.dart';
import 'package:sajon_portfolio/pages/contact/direct_ways.dart';
import 'package:sajon_portfolio/pages/contact/step_slide.dart';
import 'package:sajon_portfolio/pages/contact/sticky_foot.dart';
import 'package:sajon_portfolio/shell/bars.dart';
import 'package:sajon_portfolio/widgets/buttons.dart';
import 'package:sajon_portfolio/widgets/glass.dart';
import 'package:sajon_portfolio/widgets/heading.dart';
import 'package:sajon_portfolio/widgets/reveal.dart';
import 'package:sajon_portfolio/widgets/site_text_field.dart';
import 'package:sajon_portfolio/widgets/stretch_title.dart';
import 'package:url_launcher/link.dart';

import 'support/pump_site.dart';

const String _message =
    'A video app for a small school network. Teachers upload lessons.';

/// More phones than `kDevices` has: the usual small Android ones, and an iPhone with the bars of
/// the browser in the way.
const Map<String, Size> _phones = <String, Size>{
  'small Android': Size(360, 640),
  'Android': Size(360, 800),
  'phone with a home button': Size(375, 667),
  'phone in a browser with bars': Size(390, 664),
};

// Reading the page.

BriefBuilderState _stateOf(WidgetTester tester) =>
    tester.state<BriefBuilderState>(find.byType(BriefBuilder));

ScrollPosition _scroll(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

Finder _tile(String label) => find.byWidgetPredicate(
  (w) => w is AnswerTile && w.label == label,
  description: 'answer "$label"',
);

Finder _field(String label) => find.byWidgetPredicate(
  (w) => w is SiteTextField && w.label == label,
  description: 'field "$label"',
);

Finder _input(String label) =>
    find.descendant(of: _field(label), matching: find.byType(TextField));

Finder _editable(String label) =>
    find.descendant(of: _field(label), matching: find.byType(EditableText));

final Finder _title = find.descendant(
  of: find.byType(BriefBuilder),
  matching: find.byType(StretchTitle),
);

/// The bar with Back and Next.
final Finder _foot = find.descendant(
  of: find.byType(StickyFoot),
  matching: find.byType(Glass),
);

/// The question the page asks now.
String _question(WidgetTester tester) =>
    tester.widget<StretchTitle>(_title).lines.join(' ');

List<String> _chosen(WidgetTester tester) => <String>[
  for (final tile in tester.widgetList<AnswerTile>(find.byType(AnswerTile)))
    if (tile.chosen) tile.label,
];

Set<String> _hrefs(WidgetTester tester) => tester
    .widgetList<Link>(find.byType(Link))
    .map((link) => link.uri.toString())
    .toSet();

/// Where the two bars of the shell stand over the page.
BarPlaces _barsOf(WidgetTester tester) =>
    BarPlaces.of(tester.element(find.byType(BriefBuilder)));

/// The lower edge of the top bar.
double _topEdge(WidgetTester tester) => _barsOf(tester).topEdge;

/// The upper edge of the bar with the pages, or the end of the window where there is none.
double _bottomEdge(WidgetTester tester) =>
    tester.view.physicalSize.height - _barsOf(tester).bottomEdge;

// Using the page.

/// Presses what a visitor can see. What is off the screen is scrolled to first.
Future<void> _press(WidgetTester tester, Finder finder) async {
  if (finder.hitTestable().evaluate().isEmpty) {
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
  }
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String label) =>
    _press(tester, _tile(label));

Future<void> _next(WidgetTester tester) =>
    _press(tester, find.text(ContactCopy.next));

Future<void> _type(WidgetTester tester, String label, String words) async {
  await tester.enterText(_input(label), words);
  await tester.pumpAndSettle();
}

/// Answers every question well and stops on the review. [onStep] runs on each step as soon as it
/// is there.
Future<void> _fillAll(
  WidgetTester tester, {
  String message = _message,
  Future<void> Function(int step)? onStep,
}) async {
  await onStep?.call(0);
  await _choose(tester, 'New app');
  await _choose(tester, 'Video or audio features');
  await _next(tester);
  await onStep?.call(1);
  await _choose(tester, 'Both');
  await _next(tester);
  await onStep?.call(2);
  await _choose(tester, '1 to 3 months');
  await _next(tester);
  await onStep?.call(3);
  await _choose(tester, '2,000 to 5,000');
  await _type(tester, ContactCopy.nameLabel, 'Asha Rai');
  await _type(tester, ContactCopy.messageLabel, message);
  await _press(tester, find.text(ContactCopy.review));
  await onStep?.call(4);
}

/// Goes to the last question with the first three answered.
Future<void> _toDetails(WidgetTester tester) async {
  await _choose(tester, 'New app');
  await _next(tester);
  await _choose(tester, 'Both');
  await _next(tester);
  await _choose(tester, 'No fixed date');
  await _next(tester);
  expect(_stateOf(tester).step, 3);
}

void _setTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void main() {
  // A tap that lands on something else is a failed test here, not a warning.
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);

  group('Contact page', () {
    /// What was opened, and whether in the same tab.
    final launched = <(Uri, bool)>[];
    String? copied;

    setUp(() {
      launched.clear();
      copied = null;
    });

    Future<void> pumpBrief(
      WidgetTester tester, {
      Brief initial = const Brief(),
      double width = 1280,
    }) async {
      tester.view.physicalSize = Size(width, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied =
                (call.arguments as Map<Object?, Object?>)['text'] as String?;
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
      await tester.pumpWidget(
        RevealScope(
          showAll: true,
          child: MaterialApp(
            theme: buildTheme(SiteColors.dark),
            home: Material(
              child: SingleChildScrollView(
                child: BriefBuilder(
                  initial: initial,
                  launcher: (uri, {required sameTab}) async {
                    launched.add((uri, sameTab));
                    return true;
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('starts on step 1 and shows the live brief beside the form', (
      tester,
    ) async {
      await pumpBrief(tester);
      expect(_stateOf(tester).step, 0);
      expect(find.text('Step 1 of 4'), findsOneWidget);
      expect(_question(tester), ContactCopy.typeQuestion);
      expect(find.text(ContactCopy.yourBrief), findsOneWidget);
      expect(find.text(ContactCopy.reviewEmpty), findsOneWidget);
    });

    testWidgets('the live brief fills in with every answer', (tester) async {
      await pumpBrief(tester);
      Finder inBrief(String words) => find.descendant(
        of: find.byType(BriefSummary),
        matching: find.text(words),
      );
      await _choose(tester, 'New app');
      await _choose(tester, 'Payments or subscriptions');
      expect(inBrief('New app, Payments or subscriptions'), findsOneWidget);
      expect(find.text(ContactCopy.reviewEmpty), findsNothing);
      await _next(tester);
      await _choose(tester, 'iOS');
      expect(inBrief('iOS'), findsOneWidget);
      await _choose(tester, 'Android');
      expect(inBrief('iOS'), findsNothing);
      expect(inBrief('Android'), findsOneWidget);
    });

    testWidgets('?type= starts with those needs chosen', (tester) async {
      await pumpBrief(tester, initial: Brief.fromTypeParam('media,payments'));
      expect(_stateOf(tester).brief.types, <String>{'media', 'payments'});
      expect(_chosen(tester), <String>[
        'Video or audio features',
        'Payments or subscriptions',
      ]);
    });

    testWidgets('Next with nothing chosen shows the error and stays', (
      tester,
    ) async {
      await pumpBrief(tester);
      await _next(tester);
      expect(_stateOf(tester).step, 0);
      expect(find.text(ContactCopy.errorType), findsOneWidget);

      // Choosing something clears it, and Next moves on.
      await _choose(tester, 'Something else');
      expect(find.text(ContactCopy.errorType), findsNothing);
      await _next(tester);
      expect(_stateOf(tester).step, 1);
      expect(find.text('Step 2 of 4'), findsOneWidget);
    });

    testWidgets('a need can be chosen and un-chosen, a platform is one only', (
      tester,
    ) async {
      await pumpBrief(tester);
      await _choose(tester, 'New app');
      await _choose(tester, 'Fix or take over an app');
      expect(_stateOf(tester).brief.types, <String>{'new-app', 'fix'});
      await _choose(tester, 'New app');
      expect(_stateOf(tester).brief.types, <String>{'fix'});

      await _next(tester);
      await _choose(tester, 'Android');
      await _choose(tester, 'iOS');
      expect(_stateOf(tester).brief.platform, 'iOS');
      expect(_chosen(tester), <String>['iOS']);
      // Pressing the chosen one again keeps it chosen.
      await _choose(tester, 'iOS');
      expect(_stateOf(tester).brief.platform, 'iOS');
    });

    testWidgets('Back keeps what was typed', (tester) async {
      await pumpBrief(tester);
      await _fillAll(tester);
      expect(_stateOf(tester).step, BriefBuilderState.reviewStep);
      // The review has Back, which returns to the details.
      await _press(tester, find.text(ContactCopy.back));
      expect(_stateOf(tester).step, 3);
      expect(_stateOf(tester).brief.name, 'Asha Rai');
      expect(
        tester
            .widget<TextField>(_input(ContactCopy.nameLabel))
            .controller!
            .text,
        'Asha Rai',
      );
      expect(
        tester
            .widget<TextField>(_input(ContactCopy.messageLabel))
            .controller!
            .text,
        _message,
      );
    });

    testWidgets(
      'the last step shows every error, and the keyboard goes to the first field',
      (tester) async {
        await pumpBrief(tester);
        await _toDetails(tester);

        await _press(tester, find.text(ContactCopy.review));
        expect(_stateOf(tester).step, 3);
        expect(find.text(ContactCopy.errorBudget), findsOneWidget);
        expect(find.text(ContactCopy.errorName), findsOneWidget);
        expect(find.text(ContactCopy.errorMessageShort), findsOneWidget);
        final nameField = tester.widget<TextField>(
          _input(ContactCopy.nameLabel),
        );
        expect(nameField.focusNode!.hasFocus, isTrue);

        // A bad link is its own error, and the link may be left empty.
        await _choose(tester, 'Not sure yet');
        await _type(tester, ContactCopy.nameLabel, 'Asha');
        await _type(tester, ContactCopy.messageLabel, 'x' * 700);
        await _type(tester, ContactCopy.linkLabel, 'not a link');
        expect(find.text(ContactCopy.errorBudget), findsNothing);
        expect(find.text(ContactCopy.errorName), findsNothing);
        expect(find.text(ContactCopy.errorMessageLong), findsOneWidget);
        expect(find.text(ContactCopy.errorLink), findsOneWidget);
        expect(find.text('700 of ${Brief.messageMax}'), findsOneWidget);
      },
    );

    testWidgets('each error stands beside what is wrong', (tester) async {
      await pumpBrief(tester);
      await _toDetails(tester);
      await _press(tester, find.text(ContactCopy.review));
      for (final (label, error) in <(String, String)>[
        (ContactCopy.nameLabel, ContactCopy.errorName),
        (ContactCopy.messageLabel, ContactCopy.errorMessageShort),
      ]) {
        expect(
          find.descendant(of: _field(label), matching: find.text(error)),
          findsOneWidget,
          reason: '$error is not at $label',
        );
      }
      // The error of the tiles is right over the first of them.
      final error = tester.getRect(find.text(ContactCopy.errorBudget));
      final first = tester.getRect(_tile('Under 500'));
      expect(error.bottom, lessThanOrEqualTo(first.top));
      expect(first.top - error.bottom, lessThan(30));
    });

    testWidgets('the keyboard goes to the message, then to the link', (
      tester,
    ) async {
      await pumpBrief(tester);
      await _toDetails(tester);
      await _choose(tester, 'Under 500');
      await _type(tester, ContactCopy.nameLabel, 'Asha');
      await _type(tester, ContactCopy.linkLabel, 'not a link');

      bool focused(String label) =>
          tester.widget<TextField>(_input(label)).focusNode!.hasFocus;
      await _press(tester, find.text(ContactCopy.review));
      expect(focused(ContactCopy.messageLabel), isTrue);

      await _type(tester, ContactCopy.messageLabel, _message);
      await _press(tester, find.text(ContactCopy.review));
      expect(focused(ContactCopy.linkLabel), isTrue);

      await _type(tester, ContactCopy.linkLabel, 'example.com');
      await _press(tester, find.text(ContactCopy.review));
      expect(_stateOf(tester).step, BriefBuilderState.reviewStep);
      expect(find.text('example.com'), findsOneWidget);
    });

    testWidgets(
      'the review offers email, WhatsApp and copy, and each does its job',
      (tester) async {
        await pumpBrief(tester);
        await _fillAll(tester);
        final brief = _stateOf(tester).brief;
        expect(brief.isComplete, isTrue);
        expect(_question(tester), ContactCopy.reviewTitle);
        expect(find.text(ContactCopy.allDone), findsOneWidget);
        // The words that tell what happens, and that nothing is kept.
        expect(
          find.text(ContactCopy.sentNote.replaceAll('. ', '.\n')),
          findsOneWidget,
        );
        expect(find.text(ContactCopy.privacyNote), findsOneWidget);

        await tester.tap(find.text(ContactCopy.sendEmail));
        await tester.pump();
        expect(launched.last.$1, brief.mailto);
        expect(
          launched.last.$2,
          isTrue,
          reason: 'mailto opens in the same tab',
        );

        await tester.tap(find.text(ContactCopy.sendWhatsapp));
        await tester.pump();
        expect(launched.last.$1, brief.whatsapp);
        expect(launched.last.$2, isFalse, reason: 'wa.me opens in a new tab');

        await tester.tap(find.text(ContactCopy.copyBrief));
        await tester.pump();
        expect(copied, brief.plainText);
        expect(find.text(ContactCopy.copied), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));

        // Nothing was sent or stored by the page: only two links were handed to the phone.
        expect(launched.length, 2);
        expect(find.text(ContactCopy.longNote), findsNothing);
      },
    );

    testWidgets('email is the main one of the three', (tester) async {
      await pumpBrief(tester);
      await _fillAll(tester);
      final main = tester
          .widgetList<PrimaryButton>(find.byType(PrimaryButton))
          .map((button) => button.label);
      expect(main, <String>[ContactCopy.sendEmail]);
    });

    testWidgets(
      'a brief too long for a link is copied, and the link carries a short line',
      (tester) async {
        await pumpBrief(tester);
        // 600 Nepali letters make a link far over the limit.
        final nepali = List<String>.filled(
          110,
          'मलाई एप',
        ).join(' ').substring(0, 600);
        await _fillAll(tester, message: nepali);
        final brief = _stateOf(tester).brief;
        expect(brief.mailtoTooLong, isTrue);

        await _press(tester, find.text(ContactCopy.sendEmail));
        expect(copied, brief.plainText);
        expect(launched.last.$1, brief.mailtoShort);
        expect(find.text(ContactCopy.longNote), findsOneWidget);
      },
    );

    testWidgets('Start over clears every answer', (tester) async {
      await pumpBrief(tester);
      await _fillAll(tester);
      await _press(tester, find.text(ContactCopy.startOver));
      expect(_stateOf(tester).step, 0);
      expect(_stateOf(tester).brief.types, isEmpty);
      expect(_stateOf(tester).brief.name, '');
      expect(_chosen(tester), isEmpty);
      // Going back through the steps finds the fields empty too.
      await _toDetails(tester);
      expect(find.text('Asha Rai'), findsNothing);
    });

    testWidgets('a tap on an answer of the review changes just that one', (
      tester,
    ) async {
      await pumpBrief(tester);
      await _fillAll(tester);
      await _press(tester, find.text('1 to 3 months'));
      expect(_stateOf(tester).step, 2);
      expect(_question(tester), ContactCopy.timelineQuestion);
      expect(_chosen(tester), <String>['1 to 3 months']);
      // One button, and it goes straight back to the review.
      expect(find.text(ContactCopy.back).hitTestable(), findsNothing);
      expect(find.text(ContactCopy.next), findsNothing);
      await _choose(tester, 'Within a month');
      await _press(tester, find.text(ContactCopy.review));
      expect(_stateOf(tester).step, BriefBuilderState.reviewStep);
      expect(_stateOf(tester).brief.timeline, 'Within a month');
      expect(_stateOf(tester).brief.name, 'Asha Rai');
    });

    testWidgets('an answer taken away from the review has to be given again', (
      tester,
    ) async {
      await pumpBrief(tester);
      await _fillAll(tester);
      await _press(tester, find.text('New app, Video or audio features'));
      expect(_stateOf(tester).step, 0);
      await _choose(tester, 'New app');
      await _choose(tester, 'Video or audio features');
      await _press(tester, find.text(ContactCopy.review));
      expect(_stateOf(tester).step, 0);
      expect(find.text(ContactCopy.errorType), findsOneWidget);
    });

    testWidgets('on a phone the brief comes at the review and not before', (
      tester,
    ) async {
      await pumpBrief(tester, width: 360);
      expect(find.byType(BriefSummary), findsNothing);
      expect(find.byType(BriefReview), findsNothing);
      await _fillAll(tester);
      expect(find.byType(BriefSummary), findsNothing);
      expect(find.byType(BriefReview), findsOneWidget);
      expect(find.text('Asha Rai'), findsOneWidget);
      expect(find.text(ContactCopy.sendEmail), findsOneWidget);
    });

    testWidgets(
      'the page gives the email with a copy button, WhatsApp and the profiles',
      (tester) async {
        await pumpFullPage(tester, width: 1280, location: '/contact/');
        final hrefs = _hrefs(tester);
        expect(hrefs, contains('mailto:${site.email}'));
        expect(hrefs, contains(site.whatsappUrl));
        expect(hrefs, contains(SiteLinks.linkedin));
        expect(hrefs, contains(SiteLinks.upwork));
        expect(hrefs, isNot(contains(SiteLinks.fiverr)));
        expect(find.text(HomeCopy.copyEmail), findsOneWidget);
        // The reply time line waits for his answer.
        expect(ContactCopy.replyTime, isEmpty);
      },
    );

    testWidgets('the real page reads ?type= from the address', (tester) async {
      await pumpFullPage(
        tester,
        width: 1280,
        location: '/contact/?type=payments',
      );
      expect(_stateOf(tester).brief.types, <String>{'payments'});
    });
  });

  group('Contact page on every device', () {
    for (final entry in kDevices.entries) {
      for (final light in <bool>[true, false]) {
        testWidgets(
          '${entry.key} ${light ? 'light' : 'dark'}: every step fits',
          (tester) async {
            await pumpSite(
              tester,
              size: entry.value,
              location: '/contact/',
              light: light,
            );
            expect(tester.takeException(), isNull);
            // With an error first, which takes room of its own.
            await _next(tester);
            expect(tester.takeException(), isNull, reason: 'the first error');
            await _fillAll(
              tester,
              onStep: (step) async {
                expect(tester.takeException(), isNull, reason: 'step $step');
                for (final tile in find.byType(AnswerTile).evaluate()) {
                  final box = tester.getRect(find.byWidget(tile.widget));
                  final label = (tile.widget as AnswerTile).label;
                  final words = tester.getRect(
                    find.descendant(
                      of: find.byWidget(tile.widget),
                      matching: find.text(label),
                    ),
                  );
                  expect(
                    box.contains(words.topLeft) &&
                        box.contains(words.bottomRight),
                    isTrue,
                    reason: '"$label" is not inside its tile',
                  );
                  expect(box.left, greaterThanOrEqualTo(0));
                  expect(box.right, lessThanOrEqualTo(entry.value.width));
                }
              },
            );
            expect(_stateOf(tester).step, BriefBuilderState.reviewStep);
            await scrollToBottom(tester);
            expect(tester.takeException(), isNull, reason: 'the end');
          },
        );
      }
    }

    for (final size in const <Size>[Size(360, 800), Size(1280, 800)]) {
      testWidgets('text at 200 per cent, ${size.width.toInt()}px', (
        tester,
      ) async {
        _setTextScale(tester, 2);
        await pumpSite(tester, size: size, location: '/contact/');
        await _next(tester);
        await _fillAll(
          tester,
          onStep: (step) async {
            expect(tester.takeException(), isNull, reason: 'step $step');
            // Nothing floats over a page that is this large.
            expect(find.byType(StickyFoot), findsNothing);
          },
        );
        expect(_stateOf(tester).step, BriefBuilderState.reviewStep);
        await scrollToBottom(tester);
        expect(tester.takeException(), isNull);
      });
    }

    for (final width in <double>[320, 360, 390, 820, 1180]) {
      for (final scale in <double>[1.1, 1.3]) {
        testWidgets('text at $scale, ${width.toInt()}px', (tester) async {
          _setTextScale(tester, scale);
          await pumpSite(tester, size: Size(width, 820), location: '/contact/');
          await _fillAll(
            tester,
            onStep: (step) async {
              expect(tester.takeException(), isNull, reason: 'step $step');
              if (step < 4) {
                // The words between Back and Next touch neither of them.
                final words = tester.getRect(
                  find.text('Step ${step + 1} of 4'),
                );
                for (final button in <Type>[GhostButton, PrimaryButton]) {
                  final there = find.descendant(
                    of: _foot,
                    matching: find.byType(button),
                  );
                  if (there.evaluate().isNotEmpty) {
                    expect(tester.getRect(there).overlaps(words), isFalse);
                  }
                }
              }
            },
          );
          await scrollToBottom(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('the tiles under the form stand on its lines', (tester) async {
      for (final size in kDevices.values) {
        await pumpFullPage(tester, width: size.width, location: '/contact/');
        final form = tester.getRect(find.byType(AnswerGrid)).left;
        final label = find.descendant(
          of: find.byType(DirectWays),
          matching: find.text(ContactCopy.emailLabel),
        );
        final way = find
            .ancestor(of: label, matching: find.byType(Container))
            .first;
        expect(tester.getRect(way).left, form, reason: '$size');
      }
    });
  });

  group('The first screen', () {
    for (final entry in <String, Size>{..._phones, ...kDevices}.entries) {
      // 320 pixels of height hold the question and two of the three rows.
      if (entry.value.height < 390) {
        continue;
      }
      testWidgets(
        '${entry.key}: the question, all its answers and Next are in sight',
        (tester) async {
          await pumpSite(tester, size: entry.value, location: '/contact/');
          expect(_scroll(tester).pixels, 0);
          final foot = tester.getRect(_foot);
          final title = tester.getRect(_title);
          expect(title.top, greaterThan(_topEdge(tester)));
          expect(find.byType(AnswerTile), findsNWidgets(7));
          for (final (_, label) in ContactCopy.types) {
            final tile = tester.getRect(_tile(label));
            expect(tile.top, greaterThan(title.bottom), reason: label);
            expect(
              tile.bottom,
              lessThanOrEqualTo(foot.top),
              reason: '"$label" is behind the bar with Next',
            );
            expect(tile.height, greaterThanOrEqualTo(48));
          }
          expect(
            foot.bottom,
            lessThanOrEqualTo(_bottomEdge(tester)),
            reason: 'Next is under the bar with the pages',
          );
          expect(find.text(ContactCopy.next).hitTestable(), findsOneWidget);
        },
      );
    }
  });

  group('Back and Next', () {
    for (final entry in <String, Size>{..._phones, ...kDevices}.entries) {
      // A phone on its side has them at the end of the form.
      if (entry.value.height < 520) {
        continue;
      }
      testWidgets('${entry.key}: stay in the same place in every step', (
        tester,
      ) async {
        await pumpSite(tester, size: entry.value, location: '/contact/');
        Rect? place;
        await _fillAll(
          tester,
          onStep: (step) async {
            expect(_scroll(tester).pixels, 0, reason: 'step $step');
            final foot = tester.getRect(_foot);
            place ??= foot;
            expect(foot, place, reason: 'step $step');
            // The main button is always at the right end.
            final main = tester.getRect(
              find.descendant(of: _foot, matching: find.byType(PrimaryButton)),
            );
            expect(place!.right - main.right, lessThanOrEqualTo(6));
            // The words in the middle touch neither button.
            final words = find.text('Step ${step + 1} of 4');
            if (step > 0 && step < BriefBuilderState.reviewStep) {
              expect(tester.getRect(words).right, lessThan(main.left));
              expect(
                tester.getRect(words).left,
                greaterThan(
                  tester
                      .getRect(
                        find.widgetWithText(GhostButton, ContactCopy.back),
                      )
                      .right,
                ),
              );
            }
          },
        );
      });
    }

    testWidgets('stay while a long step scrolls, and leave with the form', (
      tester,
    ) async {
      await pumpSite(tester, size: const Size(390, 664), location: '/contact/');
      await _toDetails(tester);
      final place = tester.getRect(_foot);
      for (final at in <double>[60, 120, 240]) {
        _scroll(tester).jumpTo(at);
        await tester.pump();
        expect(tester.getRect(_foot), place, reason: 'at $at');
        expect(find.text(ContactCopy.back).hitTestable(), findsOneWidget);
      }
      // At the end of the form it goes with it, and is not there over the rest of the page.
      _scroll(tester).jumpTo(560);
      await tester.pump();
      expect(tester.getRect(_foot).bottom, lessThan(place.bottom - 60));
      await scrollToBottom(tester);
      expect(_foot, findsNothing);
    });

    testWidgets('a look at the footer loses no answer', (tester) async {
      await pumpSite(tester, size: const Size(390, 664), location: '/contact/');
      await _toDetails(tester);
      await _choose(tester, 'Over 15,000');
      await _type(tester, ContactCopy.nameLabel, 'Asha Rai');
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      await scrollToBottom(tester);
      expect(find.byType(AnswerTile), findsNothing);
      _scroll(tester).jumpTo(0);
      await tester.pumpAndSettle();
      expect(_stateOf(tester).step, 3);
      expect(_chosen(tester), <String>['Over 15,000']);
      expect(_stateOf(tester).brief.name, 'Asha Rai');
      expect(_stateOf(tester).brief.platform, 'Both');
    });

    testWidgets('rise with the safe area of a phone', (tester) async {
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetViewPadding);
      await pumpSite(tester, size: const Size(390, 844), location: '/contact/');
      // The bar with the pages stands higher there.
      expect(_bottomEdge(tester), lessThan(844 - 72));
      expect(
        tester.getRect(_foot).bottom,
        lessThanOrEqualTo(_bottomEdge(tester)),
      );
    });

    testWidgets('stand over the on-screen keyboard, and so does the field', (
      tester,
    ) async {
      const keyboard = 336.0;
      await pumpSite(tester, size: const Size(390, 844), location: '/contact/');
      await _toDetails(tester);
      addTearDown(tester.view.resetViewInsets);
      for (final label in <String>[
        ContactCopy.nameLabel,
        ContactCopy.messageLabel,
        ContactCopy.linkLabel,
      ]) {
        await _press(tester, _input(label));
        tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
        await tester.pumpAndSettle();
        final foot = tester.getRect(_foot);
        expect(foot.bottom, lessThanOrEqualTo(844 - keyboard), reason: label);
        expect(find.text(ContactCopy.review).hitTestable(), findsOneWidget);
        final cursor = tester.renderObject<RenderBox>(_editable(label));
        final line = cursor.localToGlobal(Offset.zero).dy;
        expect(line, greaterThan(_topEdge(tester)));
        expect(line + 26, lessThan(foot.top), reason: '$label is hidden');
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
      }
    });

    testWidgets('do not cover the field on a very small screen', (
      tester,
    ) async {
      await pumpSite(tester, size: const Size(320, 568), location: '/contact/');
      await _toDetails(tester);
      await _press(tester, _input(ContactCopy.nameLabel));
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final field = tester.getRect(_input(ContactCopy.nameLabel));
      expect(field.overlaps(tester.getRect(_foot)), isFalse);
      expect(field.bottom, lessThanOrEqualTo(568 - 260));
    });
  });

  group('Keyboard and focus', () {
    FocusNode focused() => FocusManager.instance.primaryFocus!;

    Future<void> tab(WidgetTester tester, {bool backwards = false}) async {
      if (backwards) {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      if (backwards) {
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      }
      await tester.pumpAndSettle();
    }

    bool within(FocusNode node, Finder finder) {
      final wanted = finder.evaluate().toSet();
      var found = wanted.contains(node.context);
      node.context!.visitAncestorElements((element) {
        found = found || wanted.contains(element);
        return !found;
      });
      return found;
    }

    testWidgets('a new step gives the focus to its question', (tester) async {
      await pumpSite(tester, size: kDevices['laptop']!, location: '/contact/');
      Future<void> check(String question) async {
        expect(_question(tester), question);
        expect(Focus.of(tester.element(_title)), focused());
        // From there Tab goes to the first answer.
        await tab(tester);
        expect(within(focused(), find.byType(AnswerTile).first), isTrue);
      }

      await _choose(tester, 'New app');
      await _next(tester);
      await check(ContactCopy.platformQuestion);
      await _press(tester, find.text(ContactCopy.back));
      await check(ContactCopy.typeQuestion);
    });

    for (final size in const <Size>[
      Size(320, 568),
      Size(390, 664),
      Size(1280, 720),
    ]) {
      testWidgets('nothing with the focus is behind a bar at $size', (
        tester,
      ) async {
        await pumpSite(tester, size: size, location: '/contact/');
        await _toDetails(tester);
        final top = _topEdge(tester);

        void inSight() {
          final rect = focused().rect;
          expect(rect.top, greaterThanOrEqualTo(top), reason: '${focused()}');
          expect(
            rect.bottom,
            lessThanOrEqualTo(tester.getRect(_foot).top),
            reason: '${focused()}',
          );
        }

        // Six budgets and three fields, down and up again.
        final stops = <FocusNode>[];
        for (var i = 0; i < 9; i++) {
          await tab(tester);
          expect(within(focused(), find.byType(StepSlide)), isTrue);
          stops.add(focused());
          inSight();
        }
        expect(stops.toSet().length, 9);
        // The same order in every window, also where the message stands beside the other two.
        for (final (i, label) in <String>[
          ContactCopy.nameLabel,
          ContactCopy.messageLabel,
          ContactCopy.linkLabel,
        ].indexed) {
          expect(within(stops[6 + i], _field(label)), isTrue, reason: label);
        }
        for (var i = 7; i >= 0; i--) {
          await tab(tester, backwards: true);
          expect(focused(), stops[i]);
          inSight();
        }
      });
    }

    testWidgets('a missing budget brings the page back to the question', (
      tester,
    ) async {
      await pumpSite(tester, size: const Size(390, 664), location: '/contact/');
      await _toDetails(tester);
      await _type(tester, ContactCopy.nameLabel, 'Asha Rai');
      await _type(tester, ContactCopy.messageLabel, _message);
      _scroll(tester).jumpTo(220);
      await tester.pumpAndSettle();
      await _press(tester, find.text(ContactCopy.review));
      expect(_stateOf(tester).step, 3);
      expect(_scroll(tester).pixels, 0);
      final error = tester.getRect(find.text(ContactCopy.errorBudget));
      expect(error.bottom, lessThan(tester.getRect(_foot).top));
    });

    testWidgets('the label of a field puts the cursor in it', (tester) async {
      await pumpSite(tester, size: kDevices['laptop']!, location: '/contact/');
      await _toDetails(tester);
      await tester.tap(find.text(ContactCopy.messageLabel));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(_input(ContactCopy.messageLabel))
            .focusNode!
            .hasFocus,
        isTrue,
      );
    });

    testWidgets('each field asks for the right keyboard and saved words', (
      tester,
    ) async {
      await pumpSite(tester, size: kDevices['phone']!, location: '/contact/');
      await _toDetails(tester);
      TextField field(String label) => tester.widget<TextField>(_input(label));
      final name = field(ContactCopy.nameLabel);
      expect(name.keyboardType, TextInputType.name);
      expect(name.autofillHints, <String>[AutofillHints.name]);
      final link = field(ContactCopy.linkLabel);
      expect(link.keyboardType, TextInputType.url);
      expect(link.autofillHints, <String>[AutofillHints.url]);
      expect(link.autocorrect, isFalse);
      final message = field(ContactCopy.messageLabel);
      expect(message.keyboardType, TextInputType.multiline);
      // A long text scrolls inside the field and never pushes the page apart.
      final before = tester.getSize(_input(ContactCopy.messageLabel)).height;
      await _type(tester, ContactCopy.messageLabel, 'A long line. ' * 60);
      final after = tester.getSize(_input(ContactCopy.messageLabel)).height;
      expect(after, greaterThan(before));
      expect(after, lessThan(320));
    });
  });

  group('What a screen reader gets', () {
    testWidgets('one title of level 1, and the question under it', (
      tester,
    ) async {
      await pumpSite(tester, size: kDevices['laptop']!, location: '/contact/');
      List<Heading> level(int level) => tester
          .widgetList<Heading>(find.byType(Heading))
          .where((heading) => heading.level == level)
          .toList();
      await _fillAll(
        tester,
        onStep: (step) async {
          expect(level(1).length, 1, reason: 'step $step');
          expect((level(1).single.child as Text).data, ContactCopy.title);
          expect(level(2).first.label, _question(tester));
        },
      );
    });

    testWidgets('needs are checkboxes, a platform is a radio button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSite(tester, size: kDevices['phone']!, location: '/contact/');

      Matcher answer(String label, {required bool on, required bool one}) =>
          isSemantics(
            label: label,
            hasCheckedState: true,
            isChecked: on,
            isInMutuallyExclusiveGroup: one,
            hasTapAction: true,
            isFocusable: true,
          );

      expect(
        tester.getSemantics(_tile('New app')),
        answer('New app', on: false, one: false),
      );
      await _choose(tester, 'New app');
      expect(
        tester.getSemantics(_tile('New app')),
        answer('New app', on: true, one: false),
      );

      await _next(tester);
      await _choose(tester, 'iOS');
      expect(
        tester.getSemantics(_tile('iOS')),
        answer('iOS', on: true, one: true),
      );
      expect(
        tester.getSemantics(_tile('Android')),
        answer('Android', on: false, one: true),
      );
      // The group has the question as its name.
      final group = tester.getSemantics(_tile('iOS')).parent!;
      expect(group.role, SemanticsRole.radioGroup);
      expect(group.label, ContactCopy.platformQuestion);
      handle.dispose();
    });

    testWidgets('a field has its label, and says when it is wrong', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSite(tester, size: kDevices['laptop']!, location: '/contact/');
      await _toDetails(tester);

      expect(
        tester.getSemantics(_editable(ContactCopy.nameLabel)),
        isSemantics(
          label: ContactCopy.nameLabel,
          isTextField: true,
          isRequired: true,
          validationResult: SemanticsValidationResult.none,
        ),
      );
      expect(
        tester.getSemantics(_editable(ContactCopy.linkLabel)),
        isSemantics(
          label: ContactCopy.linkLabel,
          isTextField: true,
          hasRequiredState: false,
        ),
      );
      await _press(tester, find.text(ContactCopy.review));
      expect(
        tester.getSemantics(_editable(ContactCopy.nameLabel)),
        isSemantics(
          label: ContactCopy.nameLabel,
          validationResult: SemanticsValidationResult.invalid,
        ),
      );
      for (final error in <String>[
        ContactCopy.errorBudget,
        ContactCopy.errorName,
        ContactCopy.errorMessageShort,
      ]) {
        expect(
          tester.getSemantics(find.text(error)),
          isSemantics(label: error, isLiveRegion: true),
          reason: error,
        );
      }
      handle.dispose();
    });

    testWidgets('a line of the review is one button that says it all', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSite(tester, size: kDevices['laptop']!, location: '/contact/');
      await _fillAll(tester);
      expect(
        tester.getSemantics(find.text('1 to 3 months')),
        isSemantics(
          label:
              '${ContactCopy.briefTimeline}, 1 to 3 months, ${ContactCopy.change}',
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    for (final size in const <Size>[Size(360, 800), Size(1280, 800)]) {
      for (final light in <bool>[true, false]) {
        testWidgets(
          '${size.width.toInt()}px ${light ? 'light' : 'dark'}: targets, names and contrast',
          (tester) async {
            final handle = tester.ensureSemantics();
            await pumpSite(
              tester,
              size: size,
              location: '/contact/',
              light: light,
            );
            Future<void> check() async {
              await expectLater(
                tester,
                meetsGuideline(androidTapTargetGuideline),
              );
              await expectLater(
                tester,
                meetsGuideline(labeledTapTargetGuideline),
              );
              await expectLater(tester, meetsGuideline(textContrastGuideline));
            }

            await _next(tester);
            await _fillAll(tester, onStep: (_) => check());
            await _press(tester, find.text(ContactCopy.back));
            await _type(tester, ContactCopy.nameLabel, '');
            await _press(tester, find.text(ContactCopy.review));
            expect(find.text(ContactCopy.errorName), findsOneWidget);
            await check();
            handle.dispose();
          },
        );
      }
    }
  });

  group('From step to step', () {
    /// Where the first answer stands a little after the change began, and in the end.
    Future<(double, double)> change(WidgetTester tester, Finder button) async {
      double left() => tester
          .getTopLeft(
            find.byWidgetPredicate(
              (w) =>
                  w is AnswerTile &&
                  w.label ==
                      (_stateOf(tester).step == 1 ? 'Android' : 'New app'),
            ),
          )
          .dx;
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final early = left();
      await tester.pumpAndSettle();
      return (early, left());
    }

    testWidgets('the new one comes from the side the visitor goes to', (
      tester,
    ) async {
      await pumpSite(tester, size: kDevices['phone']!, location: '/contact/');
      await _choose(tester, 'New app');
      final (early, end) = await change(tester, find.text(ContactCopy.next));
      expect(early, greaterThan(end + 4));
      final (back, home) = await change(tester, find.text(ContactCopy.back));
      expect(back, lessThan(home - 4));
    });

    testWidgets('with reduced motion nothing moves', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpSite(tester, size: kDevices['phone']!, location: '/contact/');
      await _choose(tester, 'New app');
      final (early, end) = await change(tester, find.text(ContactCopy.next));
      expect(early, end);
      final (back, home) = await change(tester, find.text(ContactCopy.back));
      expect(back, home);
    });

    testWidgets('the height follows without a jump, and the old step is gone', (
      tester,
    ) async {
      Future<void> pump(int step, double height) => tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(),
            child: Align(
              alignment: Alignment.topLeft,
              child: StepSlide(
                step: step,
                forward: true,
                child: SizedBox(height: height, child: Text('step $step')),
              ),
            ),
          ),
        ),
      );
      double height() => tester.getSize(find.byType(StepSlide)).height;

      final handle = tester.ensureSemantics();
      await pump(0, 100);
      expect(height(), 100);
      await pump(1, 500);
      expect(height(), 100, reason: 'it jumped');
      final seen = <double>[height()];
      while (seen.last < 500) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(height(), greaterThanOrEqualTo(seen.last));
        expect(seen.length, lessThan(40), reason: 'it never gets there');
        seen.add(height());
        // While the old one fades out it is no longer there for a screen reader.
        expect(find.semantics.byLabel('step 0'), findsNothing);
      }
      expect(seen.where((h) => h > 110 && h < 490).length, greaterThan(3));
      await tester.pumpAndSettle();
      expect(find.text('step 0'), findsNothing);
      expect(find.text('step 1'), findsOneWidget);
      handle.dispose();
    });
  });

  group('The 404 page', () {
    for (final entry in kDevices.entries) {
      for (final light in <bool>[true, false]) {
        testWidgets(
          '${entry.key} ${light ? 'light' : 'dark'}: one block fills the window',
          (tester) async {
            await pumpSite(
              tester,
              size: entry.value,
              location: '/nope/',
              light: light,
            );
            expect(tester.takeException(), isNull);
            final layout = SiteLayout.fromWidth(
              entry.value.width,
              height: entry.value.height,
            );
            final block = tester.getRect(find.byType(GroundBlock).first);
            final number = tester.getRect(find.byType(StretchTitle));
            final line = tester.getRect(find.text(NotFoundCopy.line));
            final home = tester.getRect(
              find.widgetWithText(PrimaryButton, NotFoundCopy.home),
            );

            // Up to the bar with the pages where there is one, else to the window's edge.
            final bars = BarPlaces.of(
              tester.element(find.byType(GroundBlock).first),
            );
            final end = entry.value.height - bars.bottomEdge;
            expect(block.bottom, lessThanOrEqualTo(entry.value.height));
            if (!layout.isShort) {
              expect(block.bottom, inInclusiveRange(end - 20, end));
            }
            expect(home.bottom, lessThan(block.bottom));
            // The number is the page: from one side of the block to the other.
            final side = blockInset(layout) + layout.sidePadding;
            expect(number.width, greaterThan(entry.value.width - side * 2));
            expect(number.bottom, lessThanOrEqualTo(line.top));
            // A digit starts a little under the top of its line.
            expect(number.top, greaterThanOrEqualTo(bars.topEdge - 8));

            await scrollToBottom(tester);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('says what is wrong and has two ways on', (tester) async {
      await pumpSite(tester, size: kDevices['laptop']!, location: '/nope/');
      final title = tester.widget<StretchTitle>(find.byType(StretchTitle));
      expect(title.lines, <String>['404']);
      expect(title.level, 1);
      expect(find.text(NotFoundCopy.line), findsOneWidget);
      expect(
        tester
            .widget<PrimaryButton>(
              find.widgetWithText(PrimaryButton, NotFoundCopy.home),
            )
            .href,
        '/',
      );
      expect(
        tester
            .widget<GhostButton>(
              find.widgetWithText(GhostButton, NotFoundCopy.work),
            )
            .href,
        '/work/',
      );
      final first = tester
          .widgetList<Heading>(find.byType(Heading))
          .where((heading) => heading.level == 1);
      expect(first.length, 1);
      // The block fills the window, and the rest of the shell is under it.
      await scrollToBottom(tester);
      expect(find.text(FooterCopy.madeWith), findsOneWidget);
    });

    for (final size in const <Size>[Size(360, 800), Size(1280, 800)]) {
      testWidgets('text at 200 per cent, ${size.width.toInt()}px', (
        tester,
      ) async {
        _setTextScale(tester, 2);
        await pumpSite(tester, size: size, location: '/nope/');
        expect(tester.takeException(), isNull);
        final number = tester.getRect(find.text('404'));
        expect(number.left, greaterThanOrEqualTo(0));
        expect(number.right, lessThanOrEqualTo(size.width));
        await scrollToBottom(tester);
        expect(tester.takeException(), isNull);
      });

      for (final light in <bool>[true, false]) {
        testWidgets(
          '${size.width.toInt()}px ${light ? 'light' : 'dark'}: targets, names and contrast',
          (tester) async {
            final handle = tester.ensureSemantics();
            await pumpSite(
              tester,
              size: size,
              location: '/nope/',
              light: light,
            );
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            handle.dispose();
          },
        );
      }
    }
  });
}
