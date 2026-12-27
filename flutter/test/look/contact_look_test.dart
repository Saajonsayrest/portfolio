import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/app.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/pages/contact/answer_grid.dart';
import 'package:sajon_portfolio/widgets/site_text_field.dart';

import '../support/pump_site.dart';

// A camera for the steps of the contact page, which `look_test.dart` cannot reach. Not a check.
//
//   flutter test test/look/contact_look_test.dart --update-goldens \
//     --dart-define=STEPS=1,2,3,4,5,error --dart-define=SIZES=390x844 --dart-define=OUT=/tmp/looks
void main() {
  const steps = String.fromEnvironment('STEPS');
  const sizes = String.fromEnvironment('SIZES', defaultValue: '390x844');
  const theme = String.fromEnvironment('THEME', defaultValue: 'light');
  const out = String.fromEnvironment('OUT', defaultValue: '/tmp/looks');
  const at = String.fromEnvironment('AT', defaultValue: '0');
  // The visitor's text setting, 2 for 200 per cent.
  const scale = String.fromEnvironment('SCALE', defaultValue: '1');

  if (steps.isEmpty) {
    test('nothing to draw', () {});
    return;
  }

  for (final light in <bool>[
    if (theme != 'dark') true,
    if (theme != 'light') false,
  ]) {
    for (final entry in sizes.split(',')) {
      final size = entry.split('x').map(double.parse).toList();
      for (final place in at.split(',')) {
        testWidgets('$entry $light $place', (tester) async {
          debugDisableShadows = false;
          tester.platformDispatcher.textScaleFactorTestValue = double.parse(
            scale,
          );
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          try {
            await pumpSite(
              tester,
              size: Size(size[0], size[1]),
              location: '/contact/',
              light: light,
            );

            Future<void> tapOn(Finder finder) async {
              await Scrollable.ensureVisible(
                tester.element(finder),
                alignment: 0.5,
              );
              await tester.pumpAndSettle();
              await tester.tap(finder, warnIfMissed: false);
              await tester.pumpAndSettle();
            }

            Future<void> choose(String label) =>
                tapOn(find.widgetWithText(AnswerTile, label));

            // The bar floats in sight, except with large text.
            Future<void> press(String label) async {
              if (find.text(label).hitTestable().evaluate().isEmpty) {
                return tapOn(find.text(label));
              }
              await tester.tap(find.text(label));
              await tester.pumpAndSettle();
            }

            Future<void> draw(String step) async {
              if (!steps.split(',').contains(step)) {
                return;
              }
              final position = tester
                  .state<ScrollableState>(find.byType(Scrollable).first)
                  .position;
              position.jumpTo(
                double.parse(place)
                    .clamp(0, position.maxScrollExtent)
                    .toDouble(),
              );
              await settleImages(tester);
              Directory(out).createSync(recursive: true);
              await expectLater(
                find.byType(SiteApp),
                matchesGoldenFile(
                  '$out/step${step}_${entry}_${light ? 'light' : 'dark'}_$place.png',
                ),
              );
              position.jumpTo(0);
              await tester.pumpAndSettle();
            }

            Future<void> type(String label, String words) async {
              final field = find.byWidgetPredicate(
                (w) => w is SiteTextField && w.label == label,
              );
              await tester.enterText(
                find.descendant(of: field, matching: find.byType(EditableText)),
                words,
              );
              await tester.pumpAndSettle();
            }

            await press(ContactCopy.next);
            await draw('error');
            await choose('New app');
            await choose('Video or audio features');
            await draw('1');
            await press(ContactCopy.next);
            await choose('Both');
            await draw('2');
            await press(ContactCopy.next);
            await choose('1 to 3 months');
            await draw('3');
            await press(ContactCopy.next);
            await draw('4');
            await press(ContactCopy.review);
            await draw('4error');
            await choose('2,000 to 5,000');
            await type(ContactCopy.nameLabel, 'Asha Rai');
            await type(
              ContactCopy.messageLabel,
              'A video app for a small school network. Teachers upload lessons and parents watch '
              'them at home. The old app stops when the phone is locked.',
            );
            await draw('4full');
            await press(ContactCopy.review);
            await draw('5');
          } finally {
            debugDisableShadows = true;
          }
        });
      }
    }
  }
}
