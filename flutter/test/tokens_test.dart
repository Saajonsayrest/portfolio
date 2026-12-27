import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/design/breakpoints.dart';
import 'package:sajon_portfolio/design/project_colour.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/design/typography.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// A colour with transparency laid over a solid one, as the eye sees it.
Color over(Color top, Color under) => Color.alphaBlend(top, under);

void main() {
  const themes = <String, SiteColors>{
    'dark': SiteColors.dark,
    'light': SiteColors.light,
  };

  group('colour contrast (WCAG AA, 4.5 to 1 for text)', () {
    for (final entry in themes.entries) {
      final c = entry.value;
      final grounds = <String, Color>{
        'bg': c.bg,
        'surface': c.surface,
        'surfaceHigh': c.surfaceHigh,
      };
      final texts = <String, Color>{
        'text': c.text,
        'textMuted': c.textMuted,
        'textFaint': c.textFaint,
        'accent': c.accent,
        'danger': c.danger,
        'success': c.success,
      };
      for (final text in texts.entries) {
        for (final ground in grounds.entries) {
          test('${entry.key}: ${text.key} on ${ground.key}', () {
            expect(
              contrast(text.value, ground.value),
              greaterThanOrEqualTo(4.5),
            );
          });
        }
      }

      for (final (name, words, fill) in <(String, Color, Color)>[
        ('words on the accent fill', c.onAccent, c.accent),
        ('words on the main button', c.onButton, c.button),
        ('words on the loud colour', c.onPop, c.pop),
        ('words on the strip of installs', c.onBand, c.band),
        ('install counts on the strip', SiteColors.popFill, c.band),
        (
          'the quiet label in an open service row',
          over(c.onBand.withValues(alpha: 0.72), c.band),
          c.band,
        ),
      ]) {
        test('${entry.key}: $name', () {
          expect(contrast(words, fill), greaterThanOrEqualTo(4.5));
        });
      }

      test('${entry.key}: the main button stands out from the page', () {
        expect(contrast(c.button, c.bg), greaterThanOrEqualTo(3));
      });

      test('${entry.key}: chip label on a selected chip', () {
        final chipFill = over(c.accent.withValues(alpha: 0.16), c.bg);
        expect(contrast(c.text, chipFill), greaterThanOrEqualTo(4.5));
      });

      test(
        '${entry.key}: the heart and the hairline are visible shapes (3 to 1)',
        () {
          expect(contrast(c.love, c.bg), greaterThanOrEqualTo(3));
        },
      );
    }

    test('the blues are the three blues of the Flutter logo', () {
      expect(SiteColors.popFill, const Color(0xFF54C5F8));
      expect(SiteColors.popDeep, const Color(0xFF29B6F6));
      expect(SiteColors.popInk, const Color(0xFF01579B));
      expect(SiteColors.light.accent, SiteColors.popInk);
      expect(SiteColors.dark.accent, SiteColors.popFill);
    });

    test('everything on the blue band can be read, over the circle too', () {
      const c = SiteColors.popBand;
      for (final ground in <Color>[c.bg, c.pop, c.surface]) {
        for (final words in <Color>[
          c.text,
          c.textMuted,
          c.textFaint,
          c.accent,
        ]) {
          expect(contrast(words, ground), greaterThanOrEqualTo(4.5));
        }
      }
      expect(contrast(c.onButton, c.button), greaterThanOrEqualTo(4.5));
    });

    final grounds = <String, Color>{
      'the hero, light': SiteColors.light.heroGround,
      'the hero, dark': SiteColors.dark.heroGround,
      for (final project in projects) project.slug: projectGround(project),
    };
    for (final entry in grounds.entries) {
      test('every word and button reads on the ground of ${entry.key}', () {
        final c = SiteColors.on(entry.value);
        for (final (name, words) in <(String, Color)>[
          ('text', c.text),
          ('textMuted', c.textMuted),
          ('textFaint', c.textFaint),
          ('accent', c.accent),
          ('danger', c.danger),
          ('success', c.success),
        ]) {
          expect(
            contrast(words, c.bg),
            greaterThanOrEqualTo(4.5),
            reason: name,
          );
        }
        expect(contrast(c.text, c.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(c.onButton, c.button), greaterThanOrEqualTo(4.5));
        expect(contrast(c.onBand, c.band), greaterThanOrEqualTo(4.5));
        expect(contrast(c.button, c.bg), greaterThanOrEqualTo(3));
      });
    }
  });

  group('fluid type', () {
    test('is the minimum at 360 and below, the maximum at 1440 and above', () {
      expect(fluid(320, 44, 104), 44);
      expect(fluid(360, 44, 104), 44);
      expect(fluid(1440, 44, 104), 104);
      expect(fluid(2560, 44, 104), 104);
    });

    test('is linear in between', () {
      expect(fluid(900, 44, 104), closeTo(74, 0.001));
    });

    test('page titles are 52 on a phone and 112 on a large screen', () {
      expect(SiteType.forWidth(360, SiteColors.light).pageTitle.fontSize, 52);
      expect(SiteType.forWidth(1440, SiteColors.light).pageTitle.fontSize, 112);
    });

    test('the display face is for large titles only', () {
      for (final width in <double>[320, 768, 1440]) {
        final type = SiteType.forWidth(width, SiteColors.light);
        for (final style in <TextStyle>[
          type.display,
          type.pageTitle,
          type.h2,
        ]) {
          expect(style.fontFamily, kDisplayFamily);
          expect(style.fontSize, greaterThanOrEqualTo(34));
        }
        for (final style in <TextStyle>[
          type.h3,
          type.lede,
          type.body,
          type.small,
          type.label,
          type.button,
        ]) {
          expect(style.fontFamily, kTextFamily);
        }
      }
    });
  });

  group('layout classes', () {
    test('switch at 600, 1024 and 1440', () {
      expect(SiteLayout.fromWidth(599).size, SiteSize.compact);
      expect(SiteLayout.fromWidth(600).size, SiteSize.medium);
      expect(SiteLayout.fromWidth(1023).size, SiteSize.medium);
      expect(SiteLayout.fromWidth(1024).size, SiteSize.expanded);
      expect(SiteLayout.fromWidth(1439).size, SiteSize.expanded);
      expect(SiteLayout.fromWidth(1440).size, SiteSize.large);
    });

    test('columns and side padding follow the table', () {
      expect(SiteLayout.fromWidth(360).columns, 4);
      expect(SiteLayout.fromWidth(360).sidePadding, 20);
      expect(SiteLayout.fromWidth(768).columns, 8);
      expect(SiteLayout.fromWidth(768).sidePadding, 32);
      expect(SiteLayout.fromWidth(1280).columns, 12);
      expect(SiteLayout.fromWidth(1280).sidePadding, 48);
    });

    test(
      'the pages are on top from an upright tablet up, at the bottom under it',
      () {
        expect(SiteLayout.fromWidth(430).pagesOnTop, isFalse);
        expect(SiteLayout.fromWidth(673).pagesOnTop, isFalse);
        expect(SiteLayout.fromWidth(744).pagesOnTop, isTrue);
        expect(SiteLayout.fromWidth(1440).bottomBarHeight, 0);
        expect(SiteLayout.fromWidth(430).bottomBarHeight, greaterThan(48));
        // With text twice as large the links would not fit on top any more.
        expect(SiteLayout.fromWidth(1280, textScale: 2).pagesOnTop, isFalse);
      },
    );

    test('a phone on its side is short, a laptop is not', () {
      expect(SiteLayout.fromWidth(844, height: 390).isShort, isTrue);
      expect(SiteLayout.fromWidth(1280, height: 720).isShort, isFalse);
    });

    test('content never gets wider than 1320', () {
      expect(SiteLayout.fromWidth(1920).contentWidth, 1320);
      expect(SiteLayout.fromWidth(1280).contentWidth, 1184);
      expect(SiteLayout.fromWidth(360).contentWidth, 320);
    });
  });
}
