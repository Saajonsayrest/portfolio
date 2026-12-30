import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/bright.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/mark.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/content/site.dart';
import 'package:sajon_portfolio/content/static_pages.dart';
import 'package:sajon_portfolio/content/static_parts.dart';
import 'package:sajon_portfolio/design/breakpoints.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/project_colour.dart';
import 'package:sajon_portfolio/design/shape.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/design/typography.dart';
import 'package:sajon_portfolio/showcase/studio_phone.dart';
import 'package:sajon_portfolio/showcase/studio_screen.dart';
import 'package:sajon_portfolio/widgets/stretch_title.dart';

/// Width of [text] in one line, with the site's real fonts (test/flutter_test_config.dart).
double widthOf(String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return ((la > lb ? la : lb) + 0.05) / ((la > lb ? lb : la) + 0.05);
}

Color colourOf(String hex) =>
    Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));

// The files in web/ are plain text, so no test sees them run. These checks read them and keep
// them in step with the app: the same colours, the same fonts, the same storage key.
void main() {
  final template = File('web/index.html').readAsStringSync();
  final bootstrap = File('web/flutter_bootstrap.js').readAsStringSync();
  final script = File('web/site.js').readAsStringSync();
  final demo = File('web/demo.js').readAsStringSync();
  final manifest = jsonDecode(
    File('web/manifest.json').readAsStringSync(),
  ) as Map<String, Object?>;

  String hex(Color color) =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  /// The text between the braces after [selector].
  String block(String selector) {
    final start = template.indexOf(selector);
    expect(
      start,
      isNonNegative,
      reason: 'no "$selector" rule in web/index.html',
    );
    final open = template.indexOf('{', start);
    return template.substring(open + 1, template.indexOf('}', open));
  }

  String variable(String rules, String name) {
    final match = RegExp('--$name:\\s*([^;]+);').firstMatch(rules);
    expect(match, isNotNull, reason: '--$name is missing');
    return match!.group(1)!.trim();
  }

  group('web/index.html', () {
    test('has the markers once each, the base href and the script', () {
      expect(headMarker.allMatches(template).length, 1);
      expect(shellMarker.allMatches(template).length, 1);
      expect(template, contains('<base href="\$FLUTTER_BASE_HREF">'));
      expect(template, contains('<script src="site.js" defer></script>'));
      // The engine must never come with the page itself. demo.js fetches it after the page.
      expect(template, isNot(contains('flutter_bootstrap.js')));
      expect(template, contains('<html lang="en" data-theme="light">'));
    });

    test('the head marker comes before the theme script, so the script finds the meta tag', () {
      expect(
        template.indexOf(headMarker),
        lessThan(template.indexOf('localStorage')),
      );
    });

    test('the viewport allows zooming', () {
      final viewport = RegExp(r'<meta name="viewport" content="([^"]*)">')
          .firstMatch(template)!
          .group(1)!;
      expect(viewport, contains('width=device-width'));
      expect(viewport, isNot(contains('maximum-scale')));
      expect(viewport, isNot(contains('user-scalable')));
    });

    for (final (name, selector, c) in <(String, String, SiteColors)>[
      ('light', ':root', SiteColors.light),
      ('dark', '[data-theme="dark"] {', SiteColors.dark),
    ]) {
      test('the $name colours are the $name tokens', () {
        final rules = block(selector);
        final tokens = <String, Color>{
          'bg': c.bg,
          'surface': c.surface,
          'text': c.text,
          'muted': c.textMuted,
          'faint': c.textFaint,
          'accent': c.accent,
          'button': c.button,
          'on-button': c.onButton,
        };
        for (final token in tokens.entries) {
          expect(
            variable(rules, token.key).toUpperCase(),
            hex(token.value),
            reason: '--${token.key}',
          );
        }
      });
    }

    test('no thin lines stand between the items of a list', () {
      // Space, size and colour separate things here. A line under each item looked machine made.
      expect(
        template,
        isNot(
          matches(RegExp(r'border-(top|bottom|block)[a-z-]*: *(1|1\.5|2)px')),
        ),
      );
    });

    test('the strip of paper, the corners and the side space are the ones of the app', () {
      final wide = RegExp(r'@media \(min-width: (\d+)px\) \{ :root \{([^}]*)\}')
          .allMatches(template)
          .toList();
      expect(wide.length, 2);
      final sizes = <(int, String)>[
        (0, block(':root')),
        for (final match in wide) (int.parse(match.group(1)!), match.group(2)!),
      ];
      for (final (from, rules) in sizes) {
        // The first and the last width of each step.
        final next = sizes
            .map((size) => size.$1)
            .firstWhere((start) => start > from, orElse: () => 2561);
        for (final width in <int>[from == 0 ? 320 : from, next - 1]) {
          final layout = SiteLayout.fromWidth(width.toDouble());
          expect(
            variable(rules, 'inset'),
            '${blockInset(layout).round()}px',
            reason: 'inset at $width',
          );
          expect(
            variable(rules, 'corner'),
            '${Corners.block(layout).round()}px',
            reason: 'corner at $width',
          );
          expect(
            variable(rules, 'pad'),
            '${layout.sidePadding.round()}px',
            reason: 'side space at $width',
          );
        }
      }
      expect(
        template,
        contains('calc(${SiteLayout.contentMaxWidth.round()}px + 2 *'),
      );
    });

    test('the page colours in static_pages.dart are the tokens', () {
      expect(darkBackground, hex(SiteColors.dark.bg));
      expect(lightBackground, hex(SiteColors.light.bg));
      expect(template, contains("setAttribute('content', '$darkBackground')"));
    });

    test('the theme script reads the key and value the app writes', () {
      final dom = File('lib/platform/dom_web.dart').readAsStringSync();
      expect(dom, contains("_themeKey = 'theme'"));
      expect(dom, contains("_darkValue = 'dark'"));
      expect(template, contains("localStorage.getItem('theme') === 'dark'"));
    });

    test('section titles, small titles and ledes use the type scale', () {
      String clamp(double Function(SiteType type) size) {
        double at(double width) =>
            size(SiteType.forWidth(width, SiteColors.light));
        return 'clamp(${at(360).round()}px, ';
      }

      String end(double Function(SiteType type) size) =>
          ', ${size(SiteType.forWidth(1440, SiteColors.light)).round()}px)';

      for (final (rule, size) in <(String, double Function(SiteType))>[
        (':where(#shell) h2 {', (type) => type.h2.fontSize!),
        (':where(#shell) h3 {', (type) => type.h3.fontSize!),
        ('.sh-hello, .sh-lede {', (type) => type.lede.fontSize!),
      ]) {
        expect(block(rule), contains(clamp(size)), reason: rule);
        expect(block(rule), contains(end(size)), reason: rule);
      }
    });

    test('the shell fonts are the exact files the app fetches', () {
      final urls = RegExp(r'url\("(assets/assets/fonts/[^"]+)"\)')
          .allMatches(template)
          .map((m) => m.group(1)!)
          .toList();
      expect(urls, isNotEmpty);
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final url in urls) {
        // Flutter serves `assets/fonts/X` from `assets/assets/fonts/X`, with the brackets escaped.
        final asset = Uri.decodeFull(url)
            .replaceFirst('assets/assets/', 'assets/');
        expect(File(asset).existsSync(), isTrue, reason: asset);
        expect(
          pubspec,
          contains(asset),
          reason: '$asset is not a font in pubspec.yaml',
        );
      }
      // Every font of the app, each with one preload at the same address as the app asks for, so
      // each is downloaded once. No brackets in the names, so no 404 on a differently encoded
      // address.
      final fonts = RegExp(r'asset: (assets/fonts/\S+)')
          .allMatches(pubspec)
          .map((m) => 'assets/${m.group(1)!}')
          // One file has two names (see pubspec.yaml).
          .toSet()
          .toList();
      expect(urls, fonts);
      final preloads = RegExp(
        r'<link rel="preload" as="font" [^>]*href="([^"]+)"',
      ).allMatches(template).map((m) => m.group(1)!).toList();
      expect(preloads, fonts);
      expect(template, isNot(contains('%5B')));
      expect(block('@font-face {'), contains('font-family: $kDisplayFamily;'));
      expect(block('@font-face {'), contains('font-stretch: 50% 150%'));
      expect(block('@font-face {'), contains('font-weight: 100 900'));
    });

    test('the live phone is out of reach until it is there', () {
      final hidden = block('.sh-live {');
      expect(hidden, contains('opacity: 0'));
      expect(hidden, contains('pointer-events: none'));
      expect(
        block('.sh-live.on {'),
        allOf(contains('opacity: 1'), contains('pointer-events: auto')),
      );
      // A finger that moves up or down on it scrolls the page.
      expect(
        block('.sh-live, .sh-live * {'),
        contains('touch-action: pan-y !important'),
      );
    });

    test('nothing covers the page while it loads', () {
      expect(template, isNot(contains('loader"')));
      expect(template, isNot(contains('#loader')));
    });

    test('the bars let a tap between them through to the page', () {
      expect(block('#bars { --bar'), contains('pointer-events: none'));
    });

    test('nothing moves for ever', () {
      // The ring only moves with the scroll, and so does everything else.
      expect(template, isNot(contains('infinite')));
      expect(script, isNot(contains('setInterval')));
    });

    test(
      'the glass is on the bars themselves, with an answer for every wish',
      () {
        // A name for the page change on a bar, and the glass has nothing behind it to blur.
        expect(
          block('.glass::before {'),
          contains('-webkit-backdrop-filter: blur('),
        );
        expect(template, isNot(contains('view-transition-name')));
        expect(template, contains('prefers-reduced-transparency: reduce'));
        expect(template, contains('prefers-contrast: more'));
        expect(
          block('.calm .glass::before {'),
          contains('backdrop-filter: none'),
        );
      },
    );

    test('the scroll timeline of the hero ignores the scroll padding', () {
      // Without the inset the hero ran 100 pixels ahead of the page.
      expect(template, contains('view-timeline: --reel block 0px;'));
    });

    test('a screen that goes away in the hero stays solid', () {
      // A see-through screen let the ones under it shine through, with their words.
      expect(block('.sh-scr {'), contains('background: #'));
      expect(block('@keyframes sh-under'), isNot(contains('opacity')));
      expect(
        template,
        contains('.sh-scr + .sh-scr:not(:last-child) img { animation: sh-dim'),
      );
    });

    test('a phone has one shadow, because Safari draws two with a square', () {
      final shadows = RegExp(
        r'\.sh-(?:phone, \.sh-poster|device) \{[^}]*box-shadow: ([^;]+);',
      ).allMatches(template).map((match) => match.group(1)!).toList();
      expect(shadows, hasLength(2));
      for (final shadow in shadows) {
        expect('rgba('.allMatches(shadow), hasLength(1), reason: shadow);
      }
    });

    test('the hero takes the height of the window from one place', () {
      // site.js measures it, because a new tab of Safari can give a wrong 100svh.
      expect(block('.sh-hero { --t'), contains('--high: 100svh;'));
      expect('100svh'.allMatches(template), hasLength(1));
      expect(script, contains("hero.style.setProperty('--high'"));
      expect(
        block('.sh-hero { --t'),
        contains('--step: calc(var(--part) * var(--high))'),
      );
      expect(
        script,
        contains("step: high * parseFloat(look.getPropertyValue('--part'))"),
      );
    });

    test('with less motion nothing slides or grows', () {
      expect(
        template,
        contains('prefers-reduced-motion: reduce) { .sh-listings li, .sh-pill'),
      );
      expect(
        template,
        contains(
          'prefers-reduced-motion: reduce) { #bars, #bars * { transition: none',
        ),
      );
    });

    test('the phones of About stand whole before their block ends', () {
      expect(
        block('.sh-fan > :nth-child(n) { animation-name'),
        contains('animation-range: entry 0% entry 96%'),
      );
      // The rule that holds the phone of a first screen must not push another phone down.
      expect(template, contains('.sh-hold > .sh-device { position: sticky;'));
      expect(
        template,
        isNot(contains(RegExp(r'\n\s*\.sh-device \{[^}]*sticky'))),
      );
    });

    test('nothing of the old look is left', () {
      for (final old in <String>['Bricolage', 'Caveat', '<em', 'rotate(']) {
        expect(template, isNot(contains(old)), reason: old);
      }
    });
  });

  group('the blocks of colour', () {
    test('the grounds are the ones of the app', () {
      expect(projectGrounds.keys.toSet(), projectSlugs.toSet());
      for (final entry in projectGrounds.entries) {
        expect(entry.value, hex(projectGroundOf(entry.key)), reason: entry.key);
      }
      expect(heroLight, hex(SiteColors.light.heroGround));
      expect(heroDark, hex(SiteColors.dark.heroGround));
      final footer = block('.sh-foot { --ground:');
      expect(variable(footer, 'ground'), heroDark);
      expect(variable(footer, 'ground-end'), lightEnd(heroDark));
    });

    final grounds = <String>[...projectGrounds.values, heroLight, heroDark];

    test('the soft light and the words follow the rules of the app', () {
      for (final ground in grounds) {
        final colour = colourOf(ground);
        final on = SiteColors.on(colour);
        expect(isDeep(ground), on.isDark, reason: ground);
        final words = isDeep(ground) ? wordsOnDeep : wordsOnBright;
        expect(words, hex(on.text), reason: ground);

        final end = colourOf(lightEnd(ground));
        final appEnd = groundLight(colour).colors.last;
        for (final (a, b) in <(double, double)>[
          (end.r, appEnd.r),
          (end.g, appEnd.g),
          (end.b, appEnd.b),
        ]) {
          // One step of 255 for rounding.
          expect(a, closeTo(b, 1.1 / 255), reason: ground);
        }
      }
    });

    test(
      'in the dark theme the grounds and their light are the ones of the app',
      () {
        expect(nights.keys.toSet(), <String>{
          ...projectGrounds.values,
          heroDark,
        });
        for (final MapEntry(key: ground, value: night) in nights.entries) {
          final app = nightOf(colourOf(ground));
          expect(night.ground, hex(app.ground), reason: ground);
          expect(night.glow, hex(app.glow), reason: ground);
          // White words, whatever the block has in the light theme.
          expect(SiteColors.on(app.ground).isDark, isTrue, reason: ground);
          expect(
            hex(SiteColors.on(app.ground).text),
            wordsOnDeep,
            reason: ground,
          );
        }
        final footer = block('.sh-foot { --ground:');
        final night = nights[heroDark]!;
        expect(variable(footer, 'night'), night.ground);
        expect(variable(footer, 'dusk'), dusk(night));
        expect(variable(footer, 'glow'), night.glow);
      },
    );

    testWidgets('in the dark theme the light shines from the same place', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            brightness: Brightness.dark,
            extensions: const <ThemeExtension<dynamic>>[SiteColors.dark],
          ),
          home: Ground(color: colourOf(heroDark), child: const SizedBox()),
        ),
      );
      final box = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(Ground),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final light =
          (box.decoration! as BoxDecoration).gradient! as RadialGradient;
      final centre = light.center as Alignment;
      final x = ((centre.x + 1) * 50).round();
      final y = ((centre.y + 1) * 50).round();
      final middle = (light.stops![1] * 100).round();
      expect(hex(light.colors[1]), dusk(nights[heroDark]!));
      expect(
        block('[data-theme="dark"] .sh-block, [data-theme="dark"] .sh-foot {'),
        contains('at $x% $y%, var(--glow), var(--dusk) $middle%, var(--night)'),
      );
    });

    test('words on every part of every block pass 4.5 to 1', () {
      for (final ground in grounds) {
        final words = colourOf(isDeep(ground) ? wordsOnDeep : wordsOnBright);
        for (final part in <String>[ground, lightEnd(ground)]) {
          expect(
            contrast(words, colourOf(part)),
            greaterThanOrEqualTo(4.5),
            reason: part,
          );
        }
      }
      for (final night in nights.values) {
        for (final part in <String>[night.ground, dusk(night), night.glow]) {
          expect(
            contrast(colourOf(wordsOnDeep), colourOf(part)),
            greaterThanOrEqualTo(4.5),
            reason: part,
          );
        }
      }
    });

    test(
      'the words and the buttons in the CSS are the ones for the ground',
      () {
        for (final (selector, ground) in <(String, String)>[
          ('.sh-bright {', heroLight),
          ('.sh-deep, .sh-foot, [data-theme="dark"] .sh-block {', heroDark),
        ]) {
          final rules = block(selector);
          final on = SiteColors.on(colourOf(ground));
          for (final name in <String>['text', 'muted', 'faint', 'accent']) {
            expect(
              variable(rules, name),
              hex(on.text),
              reason: '$selector $name',
            );
          }
          expect(variable(rules, 'button'), hex(on.button), reason: selector);
          expect(
            variable(rules, 'on-button'),
            hex(on.onButton),
            reason: selector,
          );
        }
      },
    );
  });

  // Nobody sees the plain page while it is built, so its large titles are measured here with the
  // real font: each line ends at the edge and never past it.
  group('titles that fit', () {
    void measure(FitLine line, double ems, {double growth = 1}) {
      final (text, stretch) = line;
      const room = 1000.0;
      final width = widthOf(
        text,
        displayStyle(
          size: room / ems * growth,
          stretch: stretch,
          color: SiteColors.ink,
        ),
      );
      // Half a per cent of air, so rounding in a browser never wraps the last word.
      expect(width, lessThanOrEqualTo(room * 0.995), reason: '$text at $ems');
      // Only a word with the widest letters and the most growth may end before the edge.
      if (stretch < kWidest || growth < kMostGrowth) {
        expect(width, greaterThan(room * 0.98), reason: '$text at $ems');
      }
      if (growth > 1) {
        expect(stretch, kWidest, reason: '$text grows before it is wide');
      }
      expect(growth, inInclusiveRange(1, kMostGrowth), reason: text);
      expect(stretch, inInclusiveRange(kNarrowest, kWidest), reason: text);
    }

    test('every line of every page title fills its line', () {
      for (final title in fitTitles.values) {
        for (final line in title.narrow) {
          measure(line, narrowEms, growth: title.narrowGrowth);
        }
        for (final line in title.wide) {
          measure(line, wideEms, growth: title.wideGrowth);
        }
      }
    });

    test('every line of every name on a block fills its line', () {
      for (final lines in fitNames.values) {
        for (final line in lines) {
          measure(line, appEms);
        }
      }
    });

    test('the sizes in the CSS are the ones measured here', () {
      expect(
        template,
        contains(
          '.sh-fit { font-size: calc(var(--room) / $narrowEms * var(--gn, 1)); }',
        ),
      );
      expect(
        template,
        contains(
          '.sh-fit { font-size: calc(var(--room) / $wideEms * var(--gw, 1)); }',
        ),
      );
      expect(
        block('.sh-app-name { font-size'),
        contains('calc(var(--room) / $appEms)'),
      );
    });

    test('the space between the letters is the one of the display style', () {
      for (final stretch in <double>[50, 61.7, 100, 144.4, 150]) {
        final style = displayStyle(
          size: 1,
          stretch: stretch,
          color: SiteColors.ink,
        );
        expect(
          letterSpacingEm(stretch),
          closeTo(style.letterSpacing!, 0.00001),
        );
      }
    });

    test('every page title and every name on a block has its lines', () {
      for (final title in <String>[
        HomeCopy.headline,
        HomeCopy.ctaTitle,
        WorkCopy.title,
        ServicesCopy.title,
        AboutCopy.title,
        CvCopy.title,
        ContactCopy.title,
        '404',
        for (final project in projects) project.name,
      ]) {
        expect(fitTitles, contains(title));
        // The lines are the title itself and not an older one.
        final fit = fitTitles[title]!;
        expect(fit.wide.map((line) => line.$1).join(' '), title);
        expect(fit.narrow.map((line) => line.$1).join(' '), title);
      }
      for (final name in <String>[
        for (final project in projects) project.name,
        for (final project in featuredProjects)
          HomeCopy.cards[project.slug]!.name,
      ]) {
        expect(fitNames, contains(name));
        expect(fitNames[name]!.map((line) => line.$1).join(' '), name);
      }
    });
  });

  // The other places where a word could be too long for the smallest phone, 320 wide.
  group('on a phone 320 wide', () {
    const room = 320.0 - 2 * (8 + 20);

    double longest(String text, TextStyle style) => text
        .split(' ')
        .map((word) => widthOf(word, style))
        .reduce((a, b) => a > b ? a : b);

    test('no word of a section title is wider than the page', () {
      final style = displayStyle(size: 36, stretch: 84, color: SiteColors.ink);
      for (final title in <String>[
        HomeCopy.workTitle,
        HomeCopy.servicesTitle,
        HomeCopy.aboutTitle,
        WorkCopy.listingsTitle,
        CaseCopy.did,
        CaseCopy.builtWith,
        CaseCopy.needTitle,
        AboutCopy.experience,
        AboutCopy.education,
        AboutCopy.research,
        AboutCopy.languages,
        ContactCopy.sideTitle,
        CvCopy.topSkills,
      ]) {
        expect(longest(title, style), lessThan(room), reason: title);
      }
    });

    test('no word of the next project is wider than its block', () {
      final style = displayStyle(size: 34, stretch: 80, color: SiteColors.ink);
      for (final project in projects) {
        expect(longest(project.name, style), lessThan(room));
      }
    });

    test('the name and the theme switch stand on one line', () {
      // The sizes of the smallest phone, and of .bar-theme and #bars.
      expect(
        block('.bar-me {'),
        contains('padding: 0 22px 0 calc(var(--bar) / 2 - 14px)'),
      );
      expect(block('.bar-me {'), contains('font: 720 21px/1'));
      expect(block('.bar-mark {'), contains('width: 28px'));
      expect(block('#bars { --bar'), contains('--bar: 52px; --edge: 16px'));
      final name = widthOf(
        ShellCopy.name,
        displayStyle(size: 21, weight: 720, color: SiteColors.ink),
      );
      final me = 12 + 28 + 10 + name + 22;
      expect(16 + me + 52 + 16, lessThan(320 - 12));
    });

    test('the four pages and the button fit in the bar at the bottom', () {
      // The bar is 8 from each edge, with 6 inside. Each page gets the same share.
      final words = TextStyle(
        fontFamily: kTextFamily,
        fontSize: 15,
        fontVariations: const <FontVariation>[FontVariation('wght', 620)],
      );
      final start = widthOf(ShellCopy.startShort, words) + 2 * 14 + 6;
      final share = (320 - 2 * 8 - 2 * 6 - start) / mainNav.length;
      for (final item in mainNav) {
        expect(
          widthOf(item.label, words.copyWith(fontSize: 12)),
          lessThan(share),
          reason: item.label,
        );
      }
    });
  });

  group('web/flutter_bootstrap.js', () {
    test('keeps the two placeholders Flutter fills in', () {
      expect(bootstrap, contains('{{flutter_js}}'));
      expect(bootstrap, contains('{{flutter_build_config}}'));
    });

    test(
      'runs in the phone of Services and sends no font request to Google',
      () {
        // The second one is the whole site as one app, for `flutter run`.
        expect(
          bootstrap,
          contains(
            "hostElement: document.querySelector('.sh-live') || "
            "document.getElementById('app')",
          ),
        );
        expect(bootstrap, contains("fontFallbackBaseUrl: '/fallback-fonts/'"));
        expect(bootstrap, isNot(contains('gstatic')));
        expect(bootstrap, isNot(contains('googleapis')));
      },
    );

    test('has no service worker, which Flutter has retired', () {
      expect(bootstrap, isNot(contains('serviceWorker')));
    });

    test('gets the engine ready and leaves the start to the page', () {
      expect(bootstrap, contains('window.siteEngineReady({'));
      expect(bootstrap, contains('window.siteEngineFailed()'));
      for (final page in <String>[demo, script]) {
        expect(page, contains('window.siteEngineReady = '));
        expect(page, contains('window.siteEngineFailed = '));
      }
    });

    test('new Safari gets the fast engine, with a way back', () {
      expect(
        bootstrap,
        contains(
          'config.wasmAllowList = '
          '{ blink: true, webkit: fast.on, gecko: false, unknown: false };',
        ),
      );
      // The note is written before the start, and taken away when the engine has lived for a while.
      // It belongs to one tab: a second tab that is opened meanwhile is no crash.
      expect(bootstrap, contains("sessionStorage.setItem(key, 'starting')"));
      expect(bootstrap, contains("localStorage.setItem(key, 'off')"));
      expect(bootstrap, contains("addEventListener('pagehide'"));
      expect(
        bootstrap.indexOf('config.wasmAllowList'),
        lessThan(bootstrap.indexOf('_flutter.loader.load(')),
      );
      // Its thread needs a page that is cut off from others. Safari only knows this word for it.
      final hosting = File('../firebase.json').readAsStringSync();
      expect(
        hosting,
        contains('"Cross-Origin-Embedder-Policy", "value": "require-corp"'),
      );
    });
  });

  group('web/site.js', () {
    test('starts the whole app only where there is no page', () {
      final without = script.indexOf('if (!bars || !shell) {');
      final load = script.indexOf('flutter_bootstrap.js');
      expect(load, greaterThan(without));
      expect(load, lessThan(script.indexOf('return;', without)));
      expect('flutter_bootstrap.js'.allMatches(script), hasLength(1));
    });

    test('every tone it gives to the glass has its colours', () {
      expect(block('.sh-hero.light .sh-dock'), contains('#06182A'));
      expect(block('.sh-hero.deep .sh-tray'), contains('rgba(6, 24, 42, .56)'));
      for (final tone in <String>['bright', 'light', 'deep']) {
        expect(
          template,
          contains('#bars[data-foot="$tone"] .bar-pages'),
          reason: tone,
        );
        expect(script, contains("'$tone'"), reason: tone);
      }
    });

    test('the theme switch writes what the app reads', () {
      expect(script, contains("localStorage.setItem('theme', 'dark')"));
      expect(script, contains("localStorage.removeItem('theme')"));
      expect(script, contains("'$darkBackground' : '$lightBackground'"));
    });
  });

  group('web/demo.js', () {
    final line = File('lib/platform/demo_line_web.dart').readAsStringSync();

    test('hears everything the live phone says', () {
      for (final word in <String>['demo-started', 'demo-drawn', 'demo-tone']) {
        expect(line, contains("'$word'"), reason: word);
        expect(demo, contains("addEventListener('$word'"), reason: word);
      }
      expect(line, contains("@JS('siteDemo')"));
      expect(
        demo,
        contains('window.siteDemo.show(front - 1, night(), covered())'),
      );
      expect(demo, contains('window.siteDemo.rest()'));
    });

    test('sets the engine up and starts it only when nobody scrolls', () {
      expect(demo, contains('return new Promise(whenQuiet)'));
      expect(
        bootstrap.indexOf('await window.siteQuiet()'),
        lessThan(bootstrap.indexOf('engineInitializer.initializeEngine(')),
      );
      expect(
        demo,
        matches(
          RegExp(
            r'siteEngineReady = function \(runner\) \{\s*whenQuiet\(function',
          ),
        ),
      );
    });

    test('never touches the canvas before the engine has drawn on it', () {
      // getContext on a canvas that the engine had not taken yet broke the phone for the whole visit.
      final started = demo.indexOf("addEventListener('demo-started'");
      final asks = demo.indexOf('if (!hasDrawn()) return giveUp();');
      expect(asks, greaterThan(started));
      expect('hasDrawn()'.allMatches(demo), hasLength(2));
    });

    test('measures the tray in the size of the live screen', () {
      expect(demo, contains('var WIDTH = ${StudioScreen.size.width.round()};'));
    });

    test('every service has a demo, in order, with its pictures', () {
      expect(demos.keys, services.map((service) => service.id));
      expect(
        demos.values.map((demo) => demo.scene),
        DemoScene.values.map((scene) => scene.name),
      );
      for (final MapEntry(:key, :value) in demos.entries) {
        expect(projectSlugs, contains(value.colour), reason: key);
        expect(ServicesCopy.demoNames, contains(key));
        for (final part in <String>['', '-full']) {
          for (final time in <String>['', '-night']) {
            final file = 'web/shots/demo-${value.scene}$part$time.webp';
            expect(File(file).existsSync(), isTrue, reason: file);
          }
        }
      }
    });
  });

  group('the mark and the glass', () {
    test('every project has a bright colour for a dark drawing', () {
      expect(brightColours.keys.toSet(), projectSlugs.toSet());
      for (final colour in brightColours.values) {
        expect(
          contrast(colourOf(colour), SiteColors.ink),
          greaterThanOrEqualTo(3),
          reason: colour,
        );
      }
    });

    test('the bar and the start page draw the mark of content/mark.dart', () {
      final start = File('tool/flutter_only/index.html').readAsStringSync();
      expect(renderBars('/'), contains('d="$markPath"'));
      expect(start, contains('d="$markPath"'));
      expect(start, contains("clip-path: path('$markPath')"));
      expect(script, contains("line.style.setProperty('--at', at)"));
    });

    test('the three pieces at the top are one glass', () {
      // A button without this keeps the solid background of the browser under its glass.
      expect(block('.bar-theme { right'), contains('background: none'));
      // No piece has a pane of its own at the top.
      expect(template, isNot(contains('#bars .bar-me {')));
    });

    test(
      'words on the glass can be read over black, over white and between',
      () {
        Color over(Color pane, Color behind) => Color.alphaBlend(pane, behind);
        Color pane(String rules) {
          final parts = RegExp(r'[\d.]+')
              .allMatches(variable(rules, 'pane'))
              .map((match) => double.parse(match.group(0)!))
              .toList();
          return Color.from(
            alpha: parts[3],
            red: parts[0] / 255,
            green: parts[1] / 255,
            blue: parts[2] / 255,
          );
        }

        for (final selector in <String>[
          '#bars { --bar',
          '#bars[data-on="deep"], [data-theme="dark"] #bars {',
          '#bars[data-foot="bright"] .bar-pages, #bars[data-foot="light"] .bar-pages {',
          '#bars[data-foot="deep"] .bar-pages, [data-theme="dark"] #bars:where(:not([data-foot="light"])) .bar-pages {',
        ]) {
          final rules = block(selector);
          final words = colourOf(variable(rules, 'words'));
          final dim = double.parse(variable(rules, 'dim'));
          for (var grey = 0.0; grey <= 1; grey += 0.1) {
            final light = (grey * dim).clamp(0.0, 1.0);
            final behind = Color.from(
              alpha: 1,
              red: light,
              green: light,
              blue: light,
            );
            expect(
              contrast(words, over(pane(rules), behind)),
              greaterThanOrEqualTo(4.5),
              reason: '$selector over ${grey.toStringAsFixed(1)}',
            );
          }
        }
      },
    );

    test('each line of a first title ends at the edge and never past it', () {
      expect(heroFit.map((line) => line.$1).join(' '), HomeCopy.headline);
      expect(demoFit.map((line) => line.$1).join(' '), ServicesCopy.demoTitle);
      expect(template, contains('+ var(--pad))) / $heroEms)'));
      expect(
        block('.sh-lines {'),
        contains('calc(var(--t) * $heroEms / var(--ems, $heroEms))'),
      );
      for (final (lines, ems) in <(List<FitLine>, double)>[
        (heroFit, heroEms),
        (demoFit, demoEms),
        for (final demo in demos.values) (demo.name, appEms),
      ]) {
        for (final (text, stretch) in lines) {
          final width = widthOf(
            text,
            displayStyle(
              size: 1000 / ems,
              stretch: stretch,
              color: SiteColors.ink,
            ),
          );
          // A short word with the widest letters may end before the edge.
          expect(
            width,
            inInclusiveRange(stretch < kWidest ? 980 : 0, 995),
            reason: text,
          );
        }
      }
    });
  });

  group('web/manifest.json', () {
    test('names the site and uses the paper colour', () {
      expect(manifest['name'], site.name);
      expect(manifest['description'], site.description);
      expect(manifest['theme_color'], lightBackground);
      expect(manifest['background_color'], lightBackground);
      expect(manifest['start_url'], '/');
    });

    test('every icon exists at the size it claims', () {
      final icons = (manifest['icons']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(icons.length, 4);
      expect(icons.where((i) => i['purpose'] == 'maskable').length, 2);
      for (final icon in icons) {
        final file = File('web/${icon['src']}');
        expect(file.existsSync(), isTrue, reason: '${icon['src']}');
        final (width, height) = _pngSize(file);
        expect('${width}x$height', icon['sizes'], reason: '${icon['src']}');
      }
    });

    test('the favicon and the touch icon the template names exist', () {
      // The ?v= makes a browser fetch the icon again after a change. Raise it with each new icon.
      expect(template, contains('href="favicon.png?v=13"'));
      expect(template, contains('href="icons/Icon-192.png?v=13"'));
      expect(File('web/favicon.png').existsSync(), isTrue);
      final (width, height) = _pngSize(File('web/favicon.png'));
      expect(width, height);
      expect(
        width % 48,
        0,
        reason: 'search engines want a multiple of 48 pixels',
      );
    });
  });
}

/// Width and height from the header of a PNG file.
(int, int) _pngSize(File file) {
  final bytes = file.readAsBytesSync();
  final data = ByteData.sublistView(Uint8List.fromList(bytes));
  return (data.getUint32(16), data.getUint32(20));
}
