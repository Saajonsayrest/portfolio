import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/site.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/pages/about/about_header.dart';
import 'package:sajon_portfolio/pages/about/cover_letters.dart';
import 'package:sajon_portfolio/pages/about/phone_fan.dart';
import 'package:sajon_portfolio/pages/about/reading.dart';
import 'package:sajon_portfolio/pages/cv/cv_page.dart';
import 'package:sajon_portfolio/pages/home/call_screen.dart';
import 'package:sajon_portfolio/widgets/screen_shot.dart';
import 'package:sajon_portfolio/shell/bars.dart';
import 'package:sajon_portfolio/widgets/buttons.dart';
import 'package:sajon_portfolio/widgets/glass.dart';
import 'package:sajon_portfolio/widgets/heading.dart';
import 'package:sajon_portfolio/widgets/stretch_title.dart';
import 'package:sajon_portfolio/widgets/text_link.dart';
import 'package:url_launcher/link.dart';

import 'support/pump_site.dart';

Set<String> _hrefs(WidgetTester tester) => tester
    .widgetList<Link>(find.byType(Link))
    .map((link) => link.uri.toString())
    .toSet();

/// The page's own headings, without the ones of the bars and the footer.
List<int> _levels(WidgetTester tester) => tester
    .widgetList<Heading>(find.byType(Heading))
    .map((heading) => heading.level)
    .toList();

/// The words of a paragraph, however its last two words are held together.
Finder _words(String text) => find.text(heldTogether(text));

Finder _inCover(Finder what) =>
    find.descendant(of: find.byType(AboutHeader), matching: what);

/// The blue block at the top of the page.
Rect _block(WidgetTester tester) => tester.getRect(
  find
      .descendant(of: find.byType(GroundBlock), matching: find.byType(Ground))
      .first,
);

/// The sheet of the CV: the one pane of glass around the roles.
Finder _cvSheet() =>
    find.ancestor(of: find.text(CvCopy.roles), matching: find.byType(Glass));

bool _inside(Rect block, Rect pane) =>
    pane.left >= block.left &&
    pane.top >= block.top &&
    pane.right <= block.right &&
    pane.bottom <= block.bottom;

void main() {
  group('heldTogether', () {
    test('only the last space changes, and the words stay the same', () {
      expect(heldTogether('one two three'), 'one two\u00A0three');
      expect(heldTogether('one'), 'one');
      expect(heldTogether('one two'), 'one\u00A0two');
      expect(
        heldTogether('session and notification controls'),
        'session and notification controls',
      );
      for (final paragraph in summary) {
        expect(heldTogether(paragraph).replaceAll('\u00A0', ' '), paragraph);
      }
    });
  });

  group('About page', () {
    testWidgets(
      'says who I am, the four roles, seven skill areas and the degree',
      (tester) async {
        await pumpFullPage(tester, width: 1280, location: '/about/');
        for (final paragraph in summary) {
          expect(find.text(paragraph), findsOneWidget);
        }
        for (final role in experience) {
          expect(find.text(role.role), findsOneWidget, reason: role.role);
          expect(find.text(role.period), findsOneWidget);
          expect(_words(role.place), findsWidgets);
          // The tile with the most installs names the app, and the app has its company's name.
          expect(find.text(role.company), findsWidgets);
          for (final bullet in role.bullets) {
            expect(_words(bullet), findsOneWidget);
          }
        }
        expect(skills.length, 7);
        for (final skill in skills) {
          // "Languages" is a skill area and also the title of the part on spoken languages.
          expect(find.text(skill.area), findsWidgets);
          expect(_words(skill.items), findsOneWidget);
        }
        expect(find.text(education.degree), findsOneWidget);
        expect(_words(education.note), findsOneWidget);
        for (final interest in research.interests) {
          expect(_words(interest), findsOneWidget);
        }
        expect(find.text(research.project.name), findsOneWidget);
        for (final bullet in research.project.bullets) {
          expect(_words(bullet), findsOneWidget);
        }
        expect(find.textContaining(research.project.supervisor), findsWidgets);
        for (final language in languages) {
          expect(find.text(language.name), findsOneWidget);
          expect(find.text(language.level), findsOneWidget);
        }
      },
    );

    for (final width in <double>[390, 1280]) {
      testWidgets(
        'links to the employers, the school and the two profiles at $width',
        (tester) async {
          await pumpFullPage(tester, width: width, location: '/about/');
          // Only the links of the page itself. The footer links to the profiles too.
          final hrefs = tester
              .widgetList<TextLink>(
                find.descendant(
                  of: find.byType(ReadingPart),
                  matching: find.byType(TextLink),
                ),
              )
              .map((link) => link.href)
              .toSet();
          expect(hrefs, <String>{
            for (final role in experience) ?role.companyUrl,
            education.schoolUrl,
            education.universityUrl,
            SiteLinks.linkedin,
            SiteLinks.github,
          });
          expect(_hrefs(tester), containsAll(hrefs));
        },
      );

      testWidgets('every link of the page is at least 48 by 48 at $width', (
        tester,
      ) async {
        await pumpFullPage(tester, width: width, location: '/about/');
        final links = find.descendant(
          of: find.byType(ReadingPart),
          matching: find.byType(TextLink),
        );
        expect(links, findsNWidgets(7));
        for (final link in links.evaluate()) {
          final size = link.size!;
          expect(size.height, greaterThanOrEqualTo(48));
          expect(size.width, greaterThanOrEqualTo(48));
        }
      });
    }

    testWidgets('a profile link is read with its name and its address', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpFullPage(tester, width: 1280, location: '/about/');
      expect(
        find.bySemanticsLabel('LinkedIn, linkedin.com/in/sajonshrestha'),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('one title of level 1, then one of level 2 for each part', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpFullPage(tester, width: 1280, location: '/about/');
      expect(find.bySemanticsLabel(AboutCopy.title), findsWidgets);
      final levels = _levels(tester);
      expect(levels.first, 1);
      expect(levels.where((level) => level == 1).length, 1);
      final parts = tester
          .widgetList<PartTitle>(find.byType(PartTitle))
          .map((part) => part.title)
          .toList();
      expect(parts, <String>[
        AboutCopy.experience,
        AboutCopy.skills,
        AboutCopy.education,
        AboutCopy.research,
        AboutCopy.languages,
        AboutCopy.elsewhere,
      ]);
      semantics.dispose();
    });

    testWidgets('the rows share two columns on a wide window', (tester) async {
      await pumpFullPage(tester, width: 1440, location: '/about/');
      final periods = <double>{
        for (final role in experience)
          tester.getTopLeft(find.text(role.period)).dx,
        tester.getTopLeft(find.text(education.period)).dx,
      };
      final titles = <double>{
        for (final role in experience)
          tester.getTopLeft(find.text(role.role)).dx,
        tester.getTopLeft(find.text(education.degree)).dx,
        tester.getTopLeft(find.text(research.project.name)).dx,
        tester.getTopLeft(_words(research.interests.first)).dx,
      };
      expect(periods.length, 1, reason: '$periods');
      expect(titles.length, 1, reason: '$titles');
      expect(titles.single, greaterThan(periods.single + 300));
    });
  });

  group('the cover of About', () {
    // The devices, and windows that people pull into other shapes.
    const windows = <String, Size>{
      ...kDevices,
      'common Android phone': Size(360, 640),
      'large phone on its side': Size(932, 430),
      'square window': Size(1000, 1000),
      'low laptop window': Size(1440, 600),
      'half of a laptop': Size(720, 900),
      'monitor on its end': Size(1200, 1920),
      'large monitor on its end': Size(1440, 2560),
    };
    for (final MapEntry(key: name, value: size) in windows.entries) {
      testWidgets('the name, the buttons and the phones stand in the block, '
          '$name', (tester) async {
        await pumpSite(tester, size: size, location: '/about/');
        final block = _block(tester);
        final title = tester.getRect(_inCover(find.byType(StretchTitle)));
        expect(_inside(block, title), isTrue);
        // The phones start under the name and the buttons.
        final fan = tester.getRect(_inCover(find.byType(PhoneFan)));
        expect(fan.top, greaterThan(title.bottom));
        expect(
          fan.top,
          greaterThan(
            tester.getRect(_inCover(find.byType(PrimaryButton))).bottom,
          ),
        );
        // Every phone is whole.
        expect(fan.bottom, lessThan(block.bottom - 30));
        final phones = _inCover(find.byType(PhoneBody)).evaluate();
        expect(phones.length, block.width < 600 ? 3 : 5);
        for (final phone in phones) {
          expect(
            _inside(
              block,
              tester.getRect(find.byElementPredicate((e) => e == phone)),
            ),
            isTrue,
          );
        }
        for (final type in <Type>[PrimaryButton, GhostButton]) {
          expect(
            _inside(block, tester.getRect(_inCover(find.byType(type)))),
            isTrue,
          );
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the phones show the call and the apps of Home', (
      tester,
    ) async {
      await pumpSite(tester, size: const Size(1440, 900), location: '/about/');
      expect(_inCover(find.byType(CallScreen)), findsOneWidget);
      for (final app in PhoneFan.apps) {
        expect(
          _inCover(
            find.byWidgetPredicate(
              (widget) => widget is PhoneShot && widget.asset == app.screen,
            ),
          ),
          findsOneWidget,
        );
      }
    });
  });

  group('the summary on About', () {
    for (final MapEntry(key: name, value: size) in kDevices.entries) {
      testWidgets('every paragraph is there once on a $name', (tester) async {
        await pumpFullPage(tester, width: size.width, location: '/about/');
        for (final paragraph in summary) {
          expect(find.text(paragraph), findsOneWidget);
        }
      });
    }

    testWidgets('stands under the cover, the first paragraph much larger', (
      tester,
    ) async {
      await pumpFullPage(tester, width: 1440, location: '/about/');
      for (final paragraph in summary) {
        expect(_inCover(find.text(paragraph)), findsNothing);
      }
      double sizeOf(String text) =>
          tester.widget<Text>(find.text(text)).style!.fontSize!;
      expect(sizeOf(summary[0]), greaterThan(sizeOf(summary[1]) * 1.8));
      expect(sizeOf(summary[1]), greaterThanOrEqualTo(20));
      // The other two stand beside each other, on the same line.
      final second = tester.getRect(find.text(summary[1]));
      final third = tester.getRect(find.text(summary[2]));
      expect(second.top, third.top);
      expect(second.right, lessThan(third.left));
    });
  });

  group('CV page', () {
    testWidgets('the download is a real link to the PDF in a new tab', (
      tester,
    ) async {
      await pumpFullPage(tester, width: 1280, location: '/cv/');
      expect(cvUrl(), endsWith(site.cvFile));
      expect(Uri.parse(cvUrl()).hasScheme, isTrue);
      expect(_hrefs(tester), contains(cvUrl()));
      expect(_hrefs(tester), contains(SiteLinks.linkedin));
      expect(find.text(CvCopy.download), findsOneWidget);
      final link = tester
          .widgetList<Link>(find.byType(Link))
          .firstWhere((l) => l.uri.toString() == cvUrl());
      expect(link.target, LinkTarget.blank);
    });

    for (final MapEntry(key: name, value: size) in kDevices.entries) {
      testWidgets('the sheet stands on the feet of the two letters, $name', (
        tester,
      ) async {
        await pumpSite(tester, size: size, location: '/cv/');
        final block = _block(tester);
        final cover = tester.widget<CoverLetters>(find.byType(CoverLetters));
        expect(cover.title, CvCopy.title);
        final word = cover.words.single;
        final baseline = block.top + word.baseline;
        final sheet = tester.getRect(_cvSheet());
        // Enough to see that it is in front, not so much that a "V" could be a "U".
        final covered = (baseline - sheet.top) / (word.fit.size * 0.69);
        expect(covered, inInclusiveRange(0.1, 0.25));
        // The letters start under the top bar, and the PDF is in the first window.
        final bar = BarPlaces.of(tester.element(find.byType(CvPage)));
        expect(baseline - word.fit.size * 0.72, greaterThan(bar.topEdge));
        final download = tester.getRect(
          find.ancestor(
            of: find.text(CvCopy.download),
            matching: find.byType(PrimaryButton),
          ),
        );
        expect(download.bottom, lessThan(size.height - bar.bottomEdge));
        // It stands on the block or on the sheet, never across the edge between them.
        expect(
          download.bottom <= sheet.top || download.top >= sheet.top,
          isTrue,
        );
      });
    }

    testWidgets('shows the roles, the degree and the main skills on the page', (
      tester,
    ) async {
      await pumpFullPage(tester, width: 1280, location: '/cv/');
      for (final role in experience) {
        expect(find.text(role.period), findsOneWidget);
        expect(find.text(role.role), findsOneWidget);
        expect(_words('${role.company}, ${role.place}'), findsOneWidget);
        expect(_words(role.bullets.first), findsOneWidget);
      }
      expect(find.text(education.degree), findsOneWidget);
      expect(_words(education.note), findsOneWidget);
      for (final area in <String>[
        'Cross-platform',
        'Languages',
        'Native and media',
        'Release and quality',
      ]) {
        final skill = skills.firstWhere((s) => s.area == area);
        expect(find.text(area), findsOneWidget, reason: area);
        expect(_words(skill.items), findsOneWidget, reason: area);
      }
    });

    testWidgets('one title of level 1, then the three parts', (tester) async {
      await pumpFullPage(tester, width: 1280, location: '/cv/');
      expect(_levels(tester).where((level) => level == 1).length, 1);
      final parts = tester
          .widgetList<PartTitle>(find.byType(PartTitle))
          .map((part) => part.title)
          .toList();
      expect(parts, <String>[CvCopy.roles, CvCopy.education, CvCopy.topSkills]);
    });

    for (final width in <double>[820, 1180, 1440, 1920]) {
      testWidgets('periods and texts stand on two straight lines at $width', (
        tester,
      ) async {
        await pumpFullPage(tester, width: width, location: '/cv/');
        double left(Finder finder) => tester.getTopLeft(finder).dx;
        final leads = <double>{
          for (final role in experience) left(find.text(role.period)),
          left(find.text(education.period)),
          left(find.text('Cross-platform')),
        };
        final texts = <double>{
          for (final role in experience) left(find.text(role.role)),
          left(find.text(education.degree)),
          left(_words(skills.first.items)),
        };
        expect(leads.length, 1, reason: '$leads');
        expect(texts.length, 1, reason: '$texts');
        expect(texts.single, greaterThan(leads.single));
      });
    }

    for (final light in <bool>[true, false]) {
      testWidgets('the sheet lifts off the ${light ? 'light' : 'dark'} page', (
        tester,
      ) async {
        await pumpSite(
          tester,
          size: const Size(1440, 900),
          location: '/cv/',
          light: light,
        );
        final colors = light ? SiteColors.light : SiteColors.dark;
        expect(tester.widget<Glass>(_cvSheet()).still, isTrue);
        expect(Glass.stillFill(colors), isNot(colors.bg));
      });
    }
  });

  group('every screen', () {
    for (final page in <String>['/about/', '/cv/']) {
      for (final MapEntry(key: name, value: size) in kDevices.entries) {
        for (final light in <bool>[true, false]) {
          testWidgets(
            '$page has no overflow on a $name, ${light ? 'light' : 'dark'}',
            (tester) async {
              await pumpSite(tester, size: size, location: page, light: light);
              expect(tester.takeException(), isNull);
              await scrollToBottom(tester);
              expect(tester.takeException(), isNull);
            },
          );
        }
      }

      for (final width in <double>[360, 1280]) {
        testWidgets(
          '$page has no overflow with text at 200 per cent at $width',
          (tester) async {
            tester.platformDispatcher.textScaleFactorTestValue = 2;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            await pumpFullPage(tester, width: width, location: page);
            expect(tester.takeException(), isNull);
            // Nothing runs out of the window sideways.
            for (final text in find.byType(Text).evaluate()) {
              final box = text.renderObject! as RenderBox;
              final right = box
                  .localToGlobal(box.size.topRight(Offset.zero))
                  .dx;
              expect(
                right,
                lessThanOrEqualTo(width + 0.5),
                reason: '${text.widget}',
              );
            }
          },
        );
      }
    }

    for (final width in <double>[360, 1280]) {
      testWidgets(
        'the name never breaks inside a word at 200 per cent, $width',
        (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpSite(tester, size: Size(width, 800), location: '/about/');
          final title = tester.widget<Text>(
            find.descendant(
              of: find.byType(StretchTitle).first,
              matching: find.text(AboutCopy.title),
            ),
          );
          final room = tester
              .getSize(
                find.descendant(
                  of: find.byType(AboutHeader),
                  matching: find.byType(StretchTitle),
                ),
              )
              .width;
          for (final word in AboutCopy.title.split(' ')) {
            final painter = TextPainter(
              text: TextSpan(text: word, style: title.style),
              textDirection: TextDirection.ltr,
              textScaler: const TextScaler.linear(2),
            )..layout();
            expect(painter.width, lessThanOrEqualTo(room), reason: word);
            painter.dispose();
          }
        },
      );
    }
  });
}
