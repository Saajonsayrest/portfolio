import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/content/site.dart';
import 'package:sajon_portfolio/content/static_pages.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/router/page_ground.dart';

/// The real template, so a change to web/index.html is tested too.
String get _template => File('web/index.html').readAsStringSync();

Map<String, String> get _files => buildStaticFiles(_template);

/// Text of the HTML with tags removed and entities turned back into characters.
String _text(String html) => html
    .replaceAll(RegExp(r'<script[\s\S]*?</script>'), ' ')
    .replaceAll(RegExp(r'<[^>]+>'), ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll(RegExp(r'\s+'), ' ');

List<Map<String, Object?>> _jsonLd(String html) => <Map<String, Object?>>[
  for (final match in RegExp(
    r'<script type="application/ld\+json">([\s\S]*?)</script>',
  ).allMatches(html))
    jsonDecode(match.group(1)!) as Map<String, Object?>,
];

Iterable<String> _hrefs(String html) =>
    RegExp(r'href="([^"]*)"').allMatches(html).map((m) => m.group(1)!);

String _metaContent(String html, String attribute, String name) {
  final match = RegExp(
    '<meta $attribute="${RegExp.escape(name)}" content="([^"]*)">',
  ).firstMatch(html);
  expect(match, isNotNull, reason: 'missing <meta $attribute="$name">');
  return match!.group(1)!;
}

void main() {
  group('the page files', () {
    test('there is one file per route, plus 404, sitemap and robots', () {
      final expected = <String>{
        for (final route in siteRoutes) routeFile(route),
        '404.html',
        'sitemap.xml',
        'robots.txt',
      };
      expect(_files.keys.toSet(), expected);
    });

    test('route paths map to the file the host serves', () {
      final byPath = <String, String>{
        for (final route in siteRoutes) route.path: routeFile(route),
      };
      expect(byPath['/'], 'index.html');
      expect(byPath['/work/'], 'work/index.html');
      expect(byPath['/work/wipray/'], 'work/wipray/index.html');
      expect(
        byPath.length,
        siteRoutes.length,
        reason: 'two routes share a path',
      );
    });

    test('every case study has a page', () {
      for (final slug in projectSlugs) {
        expect(
          _files.containsKey('work/$slug/index.html'),
          isTrue,
          reason: slug,
        );
      }
    });

    test('the output is the same every time', () {
      expect(buildStaticFiles(_template), _files);
    });

    test('a template without a marker fails loudly', () {
      expect(
        () => fillTemplate('<html></html>', head: 'a', shell: 'b'),
        throwsStateError,
      );
      expect(
        () => fillTemplate(headMarker, head: 'a', shell: 'b'),
        throwsStateError,
      );
    });

    test('no comment ships in a page, only the content', () {
      for (final entry in _files.entries.where(
        (e) => e.key.endsWith('.html'),
      )) {
        expect(entry.value, isNot(contains('<!--')), reason: entry.key);
      }
    });

    test('both markers are used up', () {
      for (final entry in _files.entries.where(
        (e) => e.key.endsWith('.html'),
      )) {
        expect(entry.value, isNot(contains(headMarker)), reason: entry.key);
        expect(entry.value, isNot(contains(shellMarker)), reason: entry.key);
      }
    });
  });

  group('the head of every page', () {
    for (final route in siteRoutes) {
      test(route.path, () {
        final html = _files[routeFile(route)]!;
        expect(html, contains('<title>${escapeHtml(route.title)}</title>'));
        expect(
          _metaContent(html, 'name', 'description'),
          escapeHtml(route.description),
        );
        expect(
          html,
          contains('<link rel="canonical" href="${site.url}${route.path}">'),
        );
        expect(
          _metaContent(html, 'property', 'og:url'),
          '${site.url}${route.path}',
        );
        expect(
          _metaContent(html, 'property', 'og:title'),
          escapeHtml(route.title),
        );
        expect(
          _metaContent(html, 'property', 'og:image'),
          '${site.url}${route.ogImage}',
        );
        expect(
          _metaContent(html, 'name', 'twitter:card'),
          'summary_large_image',
        );
        expect(
          _metaContent(html, 'name', 'twitter:image'),
          '${site.url}${route.ogImage}',
        );
        expect(_metaContent(html, 'name', 'theme-color'), lightBackground);
        expect(html, isNot(contains('noindex')));
      });
    }

    test('the description of a page is real text, not empty', () {
      for (final route in siteRoutes) {
        expect(route.description.trim(), isNotEmpty, reason: route.path);
      }
    });

    test('the head is inside <head>, before any body content', () {
      final html = _files['index.html']!;
      expect(html.indexOf('<title>'), lessThan(html.indexOf('</head>')));
      expect(html.indexOf('</head>'), lessThan(html.indexOf('<body>')));
    });
  });

  group('JSON-LD', () {
    test('every page names the person, with only facts from the profile', () {
      for (final route in siteRoutes) {
        final blocks = _jsonLd(_files[routeFile(route)]!);
        final person = blocks.firstWhere((b) => b['@type'] == 'Person');
        expect(person['name'], site.name, reason: route.path);
        expect(person['url'], site.url);
        expect(person['jobTitle'], experience.first.role);
        expect(person['sameAs'], <String>[
          for (final link in profileLinks) link.url,
        ]);
        expect(
          (person['worksFor']! as Map<String, Object?>)['name'],
          experience.first.company,
        );
        expect(
          (person['address']! as Map<String, Object?>)['addressLocality'],
          'Kathmandu',
        );
      }
    });

    test('only a case study has a breadcrumb, and it ends at the page', () {
      for (final route in siteRoutes) {
        final blocks = _jsonLd(_files[routeFile(route)]!);
        final crumbs = blocks.where((b) => b['@type'] == 'BreadcrumbList');
        final isCase = projects.any((p) => p.path == route.path);
        if (!isCase) {
          expect(crumbs, isEmpty, reason: route.path);
          continue;
        }
        final items = crumbs.single['itemListElement']! as List<Object?>;
        final last = items.last! as Map<String, Object?>;
        expect(items.length, 3, reason: route.path);
        expect(last['item'], '${site.url}${route.path}');
        expect(last['position'], 3);
        expect((items.first! as Map<String, Object?>)['item'], '${site.url}/');
      }
    });

    test('a "<" in the data is written in a form that cannot end the tag', () {
      final json = jsonForScript(<String, String>{'a': '</script>'});
      expect(json, isNot(contains('<')));
      expect(jsonDecode(json), <String, String>{'a': '</script>'});
    });

    test('a "<" in the data cannot close the script tag', () {
      for (final entry in _files.entries.where(
        (e) => e.key.endsWith('.html'),
      )) {
        final blocks = RegExp(
          r'<script type="application/ld\+json">([\s\S]*?)</script>',
        ).allMatches(entry.value);
        for (final block in blocks) {
          expect(block.group(1), isNot(contains('<')), reason: entry.key);
        }
      }
    });
  });

  group('the shell of every page', () {
    for (final route in siteRoutes) {
      test(route.path, () {
        final html = _files[routeFile(route)]!;
        expect(html, contains('<div id="shell">'));
        expect('<h1'.allMatches(html).length, 1, reason: 'one h1');
        expect(html, contains('<main class="sh-main">'));
        expect(html, contains('<footer class="sh-foot">'));
        // The shell is text and links. The only script is the JSON-LD in the head.
        final scripts = RegExp(r'<script[^>]*>')
            .allMatches(html)
            .map((m) => m.group(0));
        for (final tag in scripts) {
          expect(
            tag == '<script type="application/ld+json">' ||
                tag == '<script>' ||
                tag == '<script src="flutter_bootstrap.js" async>',
            isTrue,
            reason: '$tag on ${route.path}',
          );
        }
        final shell = html.substring(
          html.indexOf('<div id="shell">'),
          html.indexOf('<div id="app">'),
        );
        expect(shell, isNot(contains('<script')));
        expect(shell, isNot(contains('<img')));
      });
    }

    test('every link on the site goes to a page that exists', () {
      final known = <String>{
        for (final route in siteRoutes) route.path,
        site.cvFile,
      };
      for (final entry in _files.entries.where(
        (e) => e.key.endsWith('.html'),
      )) {
        for (final href in _hrefs(entry.value)) {
          if (href.startsWith('http') || href.startsWith('mailto:')) {
            continue;
          }
          // Head links (icon, manifest, font) are files, not pages.
          if (!href.startsWith('/')) {
            continue;
          }
          final path = href.split('?').first;
          expect(known, contains(path), reason: '$href in ${entry.key}');
        }
      }
    });

    test(
      'a link to another site opens safely and is never to a hidden platform',
      () {
        for (final entry in _files.entries.where(
          (e) => e.key.endsWith('.html'),
        )) {
          final externals = RegExp(r'<a [^>]*href="https?://[^"]*"[^>]*>')
              .allMatches(entry.value)
              .map((m) => m.group(0)!);
          for (final tag in externals) {
            expect(
              tag,
              contains('rel="noopener"'),
              reason: '$tag in ${entry.key}',
            );
          }
          if (!SiteLinks.fiverrConfirmed) {
            expect(
              entry.value,
              isNot(contains('fiverr.com')),
              reason: entry.key,
            );
          }
        }
      },
    );

    test('the footer links the same pages as the app footer', () {
      final html = _files['index.html']!;
      for (final item in mainNav) {
        expect(html, contains('href="${item.path}">${item.label}</a>'));
      }
      expect(html, contains('href="mailto:${site.email}">${site.email}</a>'));
      for (final link in profileLinks) {
        expect(html, contains('href="${link.url}"'));
      }
    });

    test('every tag of the page is closed, in the right order', () {
      // Tags that never have an end.
      const single = <String>{'meta', 'link', 'br', 'img', 'base'};
      for (final entry in _files.entries.where(
        (e) => e.key.endsWith('.html'),
      )) {
        final html = entry.value.replaceAll(
          RegExp(r'<(script|style)[^>]*>[\s\S]*?</\1>'),
          '',
        );
        final open = <String>[];
        for (final match in RegExp(
          r'<(/?)([a-z][a-z0-9]*)[^>]*>',
        ).allMatches(html)) {
          final tag = match.group(2)!;
          if (single.contains(tag)) {
            continue;
          }
          if (match.group(1)!.isEmpty) {
            // A paragraph holds words and links, never a block.
            if (open.isNotEmpty && open.last == 'p') {
              expect(tag, anyOf('a', 'span', 'strong'), reason: entry.key);
            }
            open.add(tag);
          } else {
            expect(open, isNotEmpty, reason: '</$tag> in ${entry.key}');
            expect(open.removeLast(), tag, reason: entry.key);
          }
        }
        expect(open, isEmpty, reason: entry.key);
      }
    });

    test('headings never skip a level', () {
      for (final entry in _files.entries.where(
        (e) => e.key.endsWith('.html'),
      )) {
        var before = 0;
        for (final match in RegExp(r'<h([1-6])[ >]').allMatches(entry.value)) {
          final level = int.parse(match.group(1)!);
          expect(level, lessThanOrEqualTo(before + 1), reason: entry.key);
          before = level;
        }
      }
    });

    test('a spoken name of a link starts with the words that can be seen', () {
      final named = RegExp(r'<a [^>]*aria-label="([^"]*)"[^>]*>([^<]*)</a>')
          .allMatches(_files['index.html']!)
          .toList();
      expect(named.length, featuredProjects.length);
      for (final match in named) {
        expect(match.group(1), startsWith(match.group(2)!));
      }
      expect(
        named.map((match) => match.group(1)).toSet().length,
        named.length,
        reason: 'two links have the same spoken name',
      );
    });

    test('the page a visitor is on is marked in the header', () {
      String? current(String file) =>
          RegExp(r'<a aria-current="page" href="([^"]*)"')
              .firstMatch(_files[file]!)
              ?.group(1);
      expect(current('index.html'), isNull);
      expect(current('404.html'), isNull);
      expect(current('cv/index.html'), '/cv/');
      expect(current('work/ncash/index.html'), '/work/');
    });

    test('every class in a page has a rule, and every rule has a page', () {
      final css = _template.substring(
        _template.indexOf('<style>'),
        _template.indexOf('</style>'),
      );
      final styled = RegExp(r'\.(sh-[a-z-]+)')
          .allMatches(css)
          .map((m) => m.group(1)!)
          .toSet();
      final used = <String>{
        for (final entry in _files.entries.where(
          (e) => e.key.endsWith('.html'),
        ))
          for (final match in RegExp(r'class="([^"]*)"').allMatches(
            entry.value.substring(entry.value.indexOf('<div id="shell">')),
          ))
            ...match.group(1)!.split(' ').where((c) => c.startsWith('sh-')),
      };
      // The page and the group of blocks only hold other things together.
      expect(used.difference(styled), <String>{'sh-main', 'sh-apps'});
      // For a title without measured lines. No page has one today.
      expect(styled.difference(used), <String>{'sh-plain'});
      expect('{'.allMatches(css).length, '}'.allMatches(css).length);
    });

    test('every project stands on its own colour', () {
      for (final (file, count) in <(String, int)>[
        ('index.html', featuredProjects.length),
        ('work/index.html', projects.length),
      ]) {
        final blocks = RegExp(
          r'<article class="sh-app sh-block sh-(deep|bright)" style="--ground:(#[0-9A-F]{6});',
        ).allMatches(_files[file]!).toList();
        expect(blocks.length, count, reason: file);
        for (final block in blocks) {
          final deep = block.group(1) == 'deep';
          expect(deep, isDeep(block.group(2)!), reason: file);
        }
      }
      for (final project in projects) {
        final html = _files['work/${project.slug}/index.html']!;
        expect(
          html,
          contains(':root{--top:${projectGrounds[project.slug]};'),
          reason: project.slug,
        );
        expect(html, contains('sh-first'), reason: project.slug);
      }
      // The app fades in over the loader, so both start every page on the same colour.
      for (final meta in siteRoutes) {
        final top = topBlock(meta.path)?.light;
        final app = pageGround(SiteColors.light, meta.path);
        expect(
          top,
          app == null
              ? isNull
              : '#${(app.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
          reason: meta.path,
        );
      }
      // All the other pages but Work start on the blue of the hero, like the app.
      for (final file in <String>[
        'index.html',
        'about/index.html',
        'services/index.html',
        'cv/index.html',
        'contact/index.html',
        '404.html',
      ]) {
        final html = _files[file]!;
        expect(html, contains(':root{--top:$heroLight;'), reason: file);
        expect(
          html,
          contains('--top-night:${nights[heroDark]!.ground};'),
          reason: file,
        );
      }
      // The loader and the first block agree on every page. A page that starts on paper has no block
      // at its top and a loader of plain paper.
      for (final MapEntry(key: file, value: html) in _files.entries) {
        expect(
          html.contains('sh-open sh-block sh-first'),
          html.contains('{--top:'),
          reason: file,
        );
      }
      expect(_files['work/index.html'], isNot(contains('{--top:')));
    });

    test('hidden blocks stay hidden while their copy is empty', () {
      expect(ProcessCopy.steps, isEmpty);
      expect(FaqCopy.items, isEmpty);
      for (final route in siteRoutes) {
        final text = _text(_files[routeFile(route)]!);
        expect(text, isNot(contains(ProcessCopy.title)), reason: route.path);
        expect(text, isNot(contains(FaqCopy.title)), reason: route.path);
      }
    });
  });

  group('the shell says what the app says', () {
    test('Home: headline, lede, calls to action, section titles', () {
      final text = _text(_files['index.html']!);
      for (final words in <String>[
        HomeCopy.hello,
        HomeCopy.headline,
        HomeCopy.lede,
        HomeCopy.primaryCta,
        HomeCopy.secondaryCta,
        HomeCopy.proofTitle,
        HomeCopy.workTitle,
        HomeCopy.servicesTitle,
        HomeCopy.aboutTitle,
        ...HomeCopy.about,
        HomeCopy.ctaTitle,
      ]) {
        expect(text, contains(words));
      }
    });

    test('Home: every listing, every service, every featured project', () {
      final html = _files['index.html']!;
      final text = _text(html);
      for (final listing in playListings) {
        expect(text, contains(listing.name));
        expect(text, contains(listing.note));
      }
      for (final service in services) {
        final copy = HomeCopy.services[service.id]!;
        expect(text, contains(copy.title));
        expect(text, contains(copy.body));
      }
      for (final project in featuredProjects) {
        final card = HomeCopy.cards[project.slug]!;
        expect(html, contains('href="${project.path}">${card.name}</a>'));
        expect(text, contains(card.line));
        expect(text, contains(card.fact));
      }
    });

    test('a case study keeps every bullet, the stack and the facts', () {
      for (final project in projects) {
        final html = _files['work/${project.slug}/index.html']!;
        final text = _text(html);
        expect(text, contains(project.name));
        expect(text, contains(project.headline));
        expect(text, contains(project.context));
        expect(text, contains(project.period));
        for (final bullet in project.bullets) {
          expect(text, contains(bullet), reason: project.slug);
        }
        for (final word in project.stack) {
          expect(text, contains(word), reason: project.slug);
        }
        final link = project.link;
        if (link != null) {
          expect(html, contains('href="${link.url}"'));
        }
        expect(html, contains('href="$contactPath?type=${project.briefType}"'));
        expect(text, contains(CaseCopy.needLines[project.slug]!));
      }
    });

    test(
      'a case study with no public screenshots says so, the others do not',
      () {
        for (final project in projects) {
          final text = _text(_files['work/${project.slug}/index.html']!);
          expect(
            text.contains(CaseCopy.noScreens),
            project.screenshots.isEmpty,
            reason: project.slug,
          );
        }
      },
    );

    test('Work: every project and the Google Play table', () {
      final text = _text(_files['work/index.html']!);
      expect(text, contains(WorkCopy.lede));
      for (final project in projects) {
        expect(text, contains(project.name));
        expect(text, contains(project.headline));
      }
      for (final listing in playListings) {
        expect(text, contains(listing.name));
      }
    });

    test('Services: every service with its stack and its proof', () {
      final html = _files['services/index.html']!;
      final text = _text(html);
      expect(text, contains(ServicesCopy.lede));
      for (final service in services) {
        expect(text, contains(service.title));
        expect(text, contains(service.body));
        for (final word in service.stack) {
          expect(text, contains(word));
        }
        for (final slug in service.proof) {
          expect(html, contains('href="/work/$slug/"'));
        }
      }
    });

    test('About: summary, every role, skills, degree, research, languages', () {
      final text = _text(_files['about/index.html']!);
      for (final paragraph in summary) {
        expect(text, contains(paragraph));
      }
      for (final role in experience) {
        expect(text, contains(role.role));
        expect(text, contains(role.period));
        for (final bullet in role.bullets) {
          expect(text, contains(bullet));
        }
      }
      for (final skill in skills) {
        expect(text, contains(skill.area));
        expect(text, contains(skill.items));
      }
      expect(text, contains(education.degree));
      expect(text, contains(education.note));
      for (final interest in research.interests) {
        expect(text, contains(interest));
      }
      expect(text, contains(research.project.name));
      for (final bullet in research.project.bullets) {
        expect(text, contains(bullet));
      }
      for (final language in languages) {
        expect(text, contains(language.name));
        expect(text, contains(language.level));
      }
    });

    test('CV: the download link, the roles, the degree, the skills', () {
      final html = _files['cv/index.html']!;
      final text = _text(html);
      expect(html, contains('href="${site.cvFile}">${CvCopy.download}</a>'));
      expect(text, contains(CvCopy.lede));
      for (final role in experience) {
        expect(text, contains(role.role));
        expect(text, contains(role.company));
      }
      expect(text, contains(education.degree));
      for (final skill in skills) {
        expect(text, contains(skill.area));
      }
    });

    test('Contact: the ways to reach me, with no form', () {
      final html = _files['contact/index.html']!;
      expect(html, contains('href="mailto:${site.email}"'));
      expect(html, contains('href="${site.whatsappUrl}"'));
      expect(html, isNot(contains('<form')));
      expect(_text(html), contains(ContactCopy.lede));
    });
  });

  group('404.html', () {
    test('is not indexed, has no canonical page, and links home', () {
      final html = _files['404.html']!;
      expect(html, contains('<meta name="robots" content="noindex">'));
      expect(html, isNot(contains('rel="canonical"')));
      expect(html, isNot(contains('og:url')));
      expect(html, contains('<title>${escapeHtml(notFoundTitle)}</title>'));
      expect(_text(html), contains(NotFoundCopy.line));
      expect(html, contains('href="/">${NotFoundCopy.home}</a>'));
      expect(_jsonLd(html), isEmpty);
    });
  });

  group('sitemap.xml and robots.txt', () {
    test('the sitemap lists every route once and nothing else', () {
      final xml = _files['sitemap.xml']!;
      expect(xml, startsWith('<?xml version="1.0" encoding="UTF-8"?>'));
      final locations = RegExp(r'<loc>([^<]*)</loc>')
          .allMatches(xml)
          .map((m) => m.group(1))
          .toList();
      expect(locations, <String>[
        for (final route in siteRoutes) '${site.url}${route.path}',
      ]);
      expect(xml, isNot(contains('404')));
    });

    test('robots.txt allows everything and names the sitemap', () {
      expect(
        _files['robots.txt'],
        'User-agent: *\nAllow: /\n\nSitemap: ${site.url}/sitemap.xml\n',
      );
    });
  });

  group('escapeHtml', () {
    test('escapes the five characters that matter', () {
      expect(escapeHtml('a & b'), 'a &amp; b');
      expect(escapeHtml('<b>'), '&lt;b&gt;');
      expect(escapeHtml('say "hi"'), 'say &quot;hi&quot;');
      expect(escapeHtml("it's"), 'it&#39;s');
    });

    test('leaves the typographic apostrophe alone', () {
      expect(escapeHtml('Nepal’s'), 'Nepal’s');
    });
  });
}
