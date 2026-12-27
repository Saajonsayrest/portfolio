import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/content/site.dart';
import 'package:sajon_portfolio/content/static_pages.dart';
import 'package:sajon_portfolio/design/breakpoints.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/project_colour.dart';
import 'package:sajon_portfolio/design/shape.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/design/typography.dart';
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
    test('has the markers once each, the base href, the host element and the loader', () {
      expect(headMarker.allMatches(template).length, 1);
      expect(shellMarker.allMatches(template).length, 1);
      expect(template, contains('<base href="\$FLUTTER_BASE_HREF">'));
      expect(template, contains('<div id="app"></div>'));
      expect(
        template,
        contains('<script src="flutter_bootstrap.js" async></script>'),
      );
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

    test('the hairline is the token line colour, as a fraction', () {
      for (final (selector, c) in <(String, SiteColors)>[
        (':root', SiteColors.light),
        ('[data-theme="dark"] {', SiteColors.dark),
      ]) {
        final value = variable(block(selector), 'line');
        final parts = RegExp(r'[\d.]+')
            .allMatches(value)
            .map((m) => double.parse(m.group(0)!))
            .toList();
        expect(parts[0], closeTo(c.line.r * 255, 0.5), reason: selector);
        expect(parts[1], closeTo(c.line.g * 255, 0.5), reason: selector);
        expect(parts[2], closeTo(c.line.b * 255, 0.5), reason: selector);
        expect(parts[3], closeTo(c.line.a, 0.01), reason: selector);
      }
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

    test('the app is hidden and not clickable until it is ready', () {
      final hidden = block('#app {');
      expect(hidden, contains('opacity: 0'));
      expect(hidden, contains('pointer-events: none'));
      expect(
        template,
        contains('html.app-ready #app { opacity: 1; pointer-events: auto; }'),
      );
    });

    test(
      'the hidden shell stays in the page, clipped and never display:none',
      () {
        final rule = block('html.shell-hidden #shell');
        expect(rule, contains('clip-path'));
        expect(rule, isNot(contains('display')));
      },
    );

    test('the loader covers the page only with scripts on, and only until the app is ready', () {
      // Without scripts nothing adds .js, so the plain page is all there is.
      expect(block('#loader {'), contains('display: none'));
      expect(template, contains("root.classList.add('js')"));
      final shown = block('html.js #loader');
      expect(shown, contains('position: fixed'));
      expect(shown, contains('background: var(--bg)'));
      expect(block('html.shell-hidden #loader'), contains('display: none'));
      expect(template, contains('html.app-failed #loader'));
      // Hidden from screen readers, which read the plain page behind it.
      expect(template, contains('<div id="loader" aria-hidden="true">'));
    });

    test('the loader is the name and a thin line, with no picture', () {
      final loader = template.substring(
        template.indexOf('<div id="loader"'),
        template.indexOf('<div id="app">'),
      );
      expect(loader, contains('>${site.name}</div>'));
      expect(loader, contains('class="line"'));
      expect(loader, isNot(contains('<svg')));
      expect(loader, isNot(contains('<img')));
    });

    test(
      'the loader stands on the block the page starts with, in the same place',
      () {
        expect(block('html.js #loader'), contains('padding: var(--inset)'));
        final ground = block('#loader .block');
        expect(ground, contains('border-radius: var(--corner)'));
        expect(ground, contains('var(--top, var(--bg))'));
        expect(ground, contains('var(--top-end, var(--bg))'));
        expect(ground, contains('color: var(--top-words, var(--text))'));
      },
    );

    test('with reduced motion the loader bar stands still', () {
      expect(
        template,
        contains('prefers-reduced-motion: reduce) { #loader .line::after'),
      );
    });

    test('the loader lies under the app and over the plain page', () {
      int zIndex(String rule) =>
          int.parse(RegExp(r'z-index: (\d+)').firstMatch(rule)!.group(1)!);
      expect(
        zIndex(block('html.js #loader')),
        lessThan(zIndex(block('#app {'))),
      );
    });

    test('a slow or failed start gives the plain page back', () {
      // The head script gives up after ten seconds, and a start that throws does at once.
      expect(template, contains("root.classList.add('app-failed')"));
      expect(template, contains('}, 10000);'));
      expect(bootstrap, contains("root.classList.add('app-failed')"));
    });

    test('reduced motion turns the fade off', () {
      expect(
        template,
        contains('prefers-reduced-motion: reduce) { #app, .sh-listings li {'),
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
      expect(
        block('[data-theme="dark"] #loader .block {'),
        allOf(
          contains(
            'calc(${light.radius} * (min(100vw, 100vh) - 2 * var(--inset)))',
          ),
          contains('at $x% $y%, var(--top-glow, var(--bg)), '),
          contains(
            'var(--top-dusk, var(--bg)) $middle%, var(--top-night, var(--bg))',
          ),
        ),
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
        HomeCopy.proofTitle,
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

    test('the name and the button stand on one line in the header', () {
      TextStyle text(double size, double weight) => TextStyle(
        fontFamily: kTextFamily,
        fontSize: size,
        fontVariations: <FontVariation>[FontVariation('wght', weight)],
      );
      // The sizes and the space of .sh-top, .sh-brand and .sh-start.
      expect(block('.sh-top {'), contains('padding: 8px 8px 8px 20px'));
      expect(block('.sh-top .sh-brand {'), contains('font-size: 18px'));
      expect(block('.sh-top .sh-start {'), contains('padding: 0 14px'));
      final used =
          widthOf(site.name, text(18, 750)) +
          8 +
          widthOf(ShellCopy.start, text(15, 650)) +
          2 * 14;
      expect(used, lessThan(320 - 2 * 8 - 28 - 4));
    });
  });

  group('web/flutter_bootstrap.js', () {
    test('keeps the two placeholders Flutter fills in', () {
      expect(bootstrap, contains('{{flutter_js}}'));
      expect(bootstrap, contains('{{flutter_build_config}}'));
    });

    test('loads into #app and sends no font request to Google', () {
      expect(bootstrap, contains("getElementById('app')"));
      expect(bootstrap, contains('hostElement'));
      expect(bootstrap, contains("fontFallbackBaseUrl: '/fallback-fonts/'"));
      expect(bootstrap, isNot(contains('gstatic')));
      expect(bootstrap, isNot(contains('googleapis')));
    });

    test('has no service worker, which Flutter has retired', () {
      expect(bootstrap, isNot(contains('serviceWorker')));
    });

    test('swaps soon after the first frame, with a second way in', () {
      expect(bootstrap, contains("'flutter-first-frame'"));
      expect(bootstrap, contains('setTimeout(swap, settle)'));
      // The app skips its entrance while the shell covers it (shellStillCovers), so its first
      // frame is already the final picture and the fade needs only a short wait. A long wait
      // here is the startup lag the visitor feels.
      final settle = RegExp(r'var settle = (\d+);').firstMatch(bootstrap)!;
      expect(int.parse(settle.group(1)!), lessThanOrEqualTo(300));
      expect(bootstrap, contains('setTimeout(swap, 1500)'));
    });

    test(
      'the home page waits for the phone pictures, but only for a second',
      () {
        expect(bootstrap, contains("'flutter-first-screen-ready'"));
        // Home is the only page with the phone. The others have nothing to wait for.
        expect(
          bootstrap,
          contains("var screenReady = location.pathname !== '/';"),
        );
        final wait = RegExp(r'var screenWait = (\d+);').firstMatch(bootstrap)!;
        expect(int.parse(wait.group(1)!), lessThanOrEqualTo(1000));
      },
    );

    test('leaves timing marks for measuring the start', () {
      expect(bootstrap, contains("mark('flutter-first-frame')"));
      expect(bootstrap, contains("mark('app-ready')"));
    });

    test('the event the page waits for is the one the app sends', () {
      final web = File('lib/platform/dom_web.dart').readAsStringSync();
      expect(web, contains("web.Event('flutter-first-screen-ready')"));
    });

    test('the hero title is told when the visitor can see it', () {
      final web = File('lib/platform/dom_web.dart').readAsStringSync();
      expect(web, contains("'app-shown'"));
      // After the class that fades the app in, or the title would open behind the loader.
      expect(
        bootstrap.indexOf("dispatchEvent(new Event('app-shown'))"),
        greaterThan(bootstrap.indexOf("classList.add('app-ready')")),
      );
    });

    test('a failed start leaves the shell as it is', () {
      final catchBlock = bootstrap.substring(
        bootstrap.indexOf('catch (error)'),
      );
      expect(catchBlock, isNot(contains('swap(')));
    });

    test('hides the shell from tools and the tab order, not from the page', () {
      expect(bootstrap, contains("setAttribute('aria-hidden', 'true')"));
      expect(bootstrap, contains("setAttribute('inert', '')"));
      expect(bootstrap, contains("classList.add('shell-hidden')"));
      expect(bootstrap, contains("classList.add('app-ready')"));
      expect(bootstrap, isNot(contains('display')));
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
      expect(template, contains('href="favicon.png?v=5"'));
      expect(template, contains('href="icons/Icon-192.png?v=5"'));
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
