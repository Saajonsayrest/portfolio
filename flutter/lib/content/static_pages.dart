// The static pages: what `tool/prerender.dart` writes into build/web, one file per route.
// PURE DART: no Flutter import, so the tool runs with `dart run` and a test can read every byte.
//
// A static page has two parts that fill the markers in web/index.html:
//   HEAD  title, description, canonical, Open Graph, Twitter card, theme colour, JSON-LD.
//   SHELL the page itself: headings, text, pictures and links as plain HTML. This is what a
//         visitor, a search engine and a link preview get. Flutter runs in one place of it, on
//         the phone of /services/ (web/demo.js).
//
// The pages take their words from copy.dart and profile.dart and never add a sentence of their
// own, so the voice rules and the humanize meter already cover them. Only names used as labels
// for assistive technology (`aria-label`) are written here.
import 'dart:convert';
import 'dart:math' as math;

import 'brief.dart';
import 'copy.dart';
import 'profile.dart';
import 'routes.dart';
import 'site.dart';
import 'static_parts.dart';

/// Where the head tags go in `web/index.html`.
const String headMarker = '<!--HEAD-->';

/// Where the page body goes in `web/index.html`.
const String shellMarker = '<!--SHELL-->';

/// Size of every share image, in pixels. The two big link previews both read this ratio.
const int ogWidth = 1200;
const int ogHeight = 630;

// ---------------------------------------------------------------------------------------------
// COLOURS. The app has them in lib/design/, which needs Flutter, so they are written again here.
// `test/web_shell_test.dart` compares every one.

/// The page itself, the same values as `SiteColors.bg`.
const String darkBackground = '#070B13';
const String lightBackground = '#F3F8FC';

/// The hero of Home, the same as `SiteColors.heroGround`. The dark one is also the footer, in both
/// themes.
const String heroLight = '#54C5F8';
const String heroDark = '#01579B';

/// The ground of each project, the same as `projectGroundOf`.
const Map<String, String> projectGrounds = <String, String>{
  'wipray': '#00786D',
  'we-preach': '#C8193D',
  'classic-tech': '#0B5F31',
  'smartsikshya': '#D3EE9B',
  'luminate': '#4E36A1',
  'jeewit-bachan': '#0A6A8C',
  'ncash': '#1E2A43',
};

/// The same blocks in the dark theme, the same as `nightOf`: a ground that is nearly black, and the
/// light of the app's own colour that shines on it. The words on them are always white.
const Map<String, ({String ground, String glow})> nights =
    <String, ({String ground, String glow})>{
      heroDark: (ground: '#09141D', glow: '#1664A2'),
      '#00786D': (ground: '#091D1B', glow: '#0F6C63'),
      '#C8193D': (ground: '#1D090D', glow: '#BC1A3B'),
      '#0B5F31': (ground: '#091D12', glow: '#0F6C39'),
      '#D3EE9B': (ground: '#171D09', glow: '#4A670E'),
      '#4E36A1': (ground: '#0E091D', glow: '#4F2FBB'),
      '#0A6A8C': (ground: '#09181D', glow: '#126887'),
      '#1E2A43': (ground: '#09101D', glow: '#3A5DA6'),
    };

/// The words on a deep ground and on a bright one, the same as `SiteColors.on`.
const String wordsOnDeep = '#FFFFFF';
const String wordsOnBright = '#06182A';

/// Red, green or blue of `#RRGGBB`, 0 to 255. [from] is the place of its first digit.
int _channel(String hex, int from) =>
    int.parse(hex.substring(from, from + 2), radix: 16);

/// True when the words on [hex] (`#RRGGBB`) are white. The rule of `SiteColors.on`.
bool isDeep(String hex) {
  double light(int from) {
    final value = _channel(hex, from) / 255;
    return value <= 0.03928
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * light(1) + 0.7152 * light(3) + 0.0722 * light(5) < 0.24;
}

/// The far end of the soft light on a block of [hex]. The rule of `groundLight`: a deep ground
/// gets a little deeper, a bright one a little brighter.
String lightEnd(String hex) =>
    isDeep(hex) ? _mix(hex, '#020C16', 0.26) : _mix(hex, '#FFFFFF', 0.42);

/// The colour between the light and the ground of a block in the dark theme.
String dusk(({String ground, String glow}) night) =>
    _mix(night.glow, night.ground, 0.52);

String _mix(String from, String to, double share) {
  final mixed = <int>[
    for (final at in <int>[1, 3, 5])
      (_channel(from, at) * (1 - share) + _channel(to, at) * share).round(),
  ];
  return '#${mixed.map((v) => v.toRadixString(16).padLeft(2, '0')).join().toUpperCase()}';
}

/// The colour of the block a page starts with. [dark] is the key of its [nights]. The app starts with
/// the same block, so it fades in with no jump of colour. A null [path] is the page for a wrong
/// address. The result is null for an opening without a block.
/// The app has the same list in router/page_ground.dart, and a test compares the two.
({String light, String dark})? topBlock(String? path) {
  if (path == '') {
    return null;
  }
  for (final project in projects) {
    if (project.path == path) {
      final ground = projectGrounds[project.slug]!;
      return (light: ground, dark: ground);
    }
  }
  return (light: heroLight, dark: heroDark);
}

// ---------------------------------------------------------------------------------------------
// TITLES THAT FIT. The app measures each line and sets the width of its letters (see
// lib/widgets/stretch_title.dart). A plain page cannot measure, but it does not have to: the font
// size is a fixed share of the line, so one letter width fits at every window size. The numbers
// come from the real font, and `test/web_shell_test.dart` measures them again.

/// One line of a title and the width of its letters, 50 to 150 (`font-stretch` in per cent).
typedef FitLine = (String text, double stretch);

/// A title split for a wide window and for a narrow one. Each wide line is one or more of the
/// narrow lines, so the words stand in the page once.
class FitTitle {
  const FitTitle({
    required this.wide,
    required this.narrow,
    this.wideGrowth = 1,
    this.narrowGrowth = 1,
  });

  final List<FitLine> wide;
  final List<FitLine> narrow;

  /// A title of one short word does not fill the line with its widest letters. Then it is set up
  /// to 22 per cent larger, the same as in the app (`kMostGrowth`).
  final double wideGrowth;
  final double narrowGrowth;
}

/// How many times the font size goes into a full line. The same numbers are in web/index.html.
const double narrowEms = 4.55;
const double wideEms = 9.2;
const double appEms = 5.15;

/// The page titles, by their text. A title that is not here is set as ordinary text.
const Map<String, FitTitle> fitTitles = <String, FitTitle>{
  HomeCopy.headline: FitTitle(
    wide: <FitLine>[
      ('I build your app,', 107.2),
      ('from first call to app store.', 61.7),
    ],
    narrow: <FitLine>[
      ('I build', 144.4),
      ('your app,', 87.9),
      ('from first call', 58.9),
      ('to app store.', 65.2),
    ],
  ),
  HomeCopy.ctaTitle: FitTitle(
    wide: <FitLine>[('Tell me about your app.', 74)],
    narrow: <FitLine>[('Tell me about', 64.7), ('your app.', 88.9)],
  ),
  WorkCopy.title: FitTitle(
    wide: <FitLine>[('Work', 150)],
    narrow: <FitLine>[('Work', 150)],
    wideGrowth: 1.22,
    narrowGrowth: 1.015,
  ),
  ServicesCopy.title: FitTitle(
    wide: <FitLine>[('Services', 150)],
    narrow: <FitLine>[('Services', 92.5)],
    wideGrowth: 1.22,
  ),
  AboutCopy.title: FitTitle(
    wide: <FitLine>[('Sajon Shrestha', 109)],
    narrow: <FitLine>[('Sajon', 150), ('Shrestha', 88.3)],
  ),
  CvCopy.title: FitTitle(
    wide: <FitLine>[('CV', 150)],
    narrow: <FitLine>[('CV', 150)],
    wideGrowth: 1.22,
    narrowGrowth: 1.22,
  ),
  ContactCopy.title: FitTitle(
    wide: <FitLine>[('Start a project', 109.6)],
    narrow: <FitLine>[('Start', 145.8), ('a project', 90.4)],
  ),
  _notFound: FitTitle(
    wide: <FitLine>[(_notFound, 150)],
    narrow: <FitLine>[(_notFound, 150)],
    wideGrowth: 1.22,
    narrowGrowth: 1.22,
  ),
  'WiPray': FitTitle(
    wide: <FitLine>[('WiPray', 150)],
    narrow: <FitLine>[('WiPray', 116.7)],
    wideGrowth: 1.22,
  ),
  'We Preach': FitTitle(
    wide: <FitLine>[('We Preach', 150)],
    narrow: <FitLine>[('We Preach', 77.7)],
    wideGrowth: 1.035,
  ),
  'Classic Tech app portfolio': FitTitle(
    wide: <FitLine>[('Classic Tech app portfolio', 65.9)],
    narrow: <FitLine>[('Classic Tech', 68.4), ('app portfolio', 64.2)],
  ),
  'SmartSikshya': FitTitle(
    wide: <FitLine>[('SmartSikshya', 119.1)],
    narrow: <FitLine>[('SmartSikshya', 59.4)],
  ),
  'Luminate': FitTitle(
    wide: <FitLine>[('Luminate', 150)],
    narrow: <FitLine>[('Luminate', 91.9)],
    wideGrowth: 1.22,
  ),
  'Jeewit Bachan': FitTitle(
    wide: <FitLine>[('Jeewit Bachan', 114.5)],
    narrow: <FitLine>[('Jeewit', 120.6), ('Bachan', 113.5)],
  ),
  'NCash': FitTitle(
    wide: <FitLine>[('NCash', 150)],
    narrow: <FitLine>[('NCash', 130.5)],
    wideGrowth: 1.22,
  ),
};

/// The names on the full colour project blocks, the same lines at every window size.
const Map<String, List<FitLine>> fitNames = <String, List<FitLine>>{
  'WiPray': <FitLine>[('WiPray', 132.5)],
  'We Preach': <FitLine>[('We Preach', 87.8)],
  'Classic Tech': <FitLine>[('Classic Tech', 77.2)],
  'Classic Tech app portfolio': <FitLine>[
    ('Classic Tech', 77.2),
    ('app portfolio', 72.2),
  ],
  'SmartSikshya': <FitLine>[('SmartSikshya', 67.1)],
  'Luminate': <FitLine>[('Luminate', 103.7)],
  'Jeewit Bachan': <FitLine>[('Jeewit Bachan', 64.6)],
  'NCash': <FitLine>[('NCash', 147.4)],
};

const String _notFound = '404';

/// Space between the letters at one letter width, in em. The rule of `displayStyle`.
double letterSpacingEm(double stretch) => 0.004 - 0.034 * (stretch - 50) / 100;

String _spacing(double stretch) =>
    '${letterSpacingEm(stretch).toStringAsFixed(4)}em';

// ---------------------------------------------------------------------------------------------
// FILES

/// Escapes text for HTML, in text and in a double or single quoted attribute.
String escapeHtml(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

/// `/work/` to `https://sajon.com.np/work/`.
String absoluteUrl(String path) => '${site.url}$path';

/// Fills the two markers of the page template. Fails loudly if a marker is missing, so a changed
/// template can never produce pages without content.
String fillTemplate(
  String template, {
  required String head,
  required String shell,
}) {
  if (!template.contains(headMarker) || !template.contains(shellMarker)) {
    throw StateError(
      'The template needs both $headMarker and $shellMarker, once each.',
    );
  }
  // Notes to the next developer stay in web/index.html and do not ship in every page. Only
  // the two markers survive until they are replaced.
  final clean = template.replaceAll(
    RegExp(r'<!--(?!(?:HEAD|SHELL)-->)[\s\S]*?-->'),
    '',
  );
  return clean.replaceFirst(headMarker, head).replaceFirst(shellMarker, shell);
}

/// Every file the prerender writes, as a path under `build/web` and its text.
/// `index.html` (home) overwrites the template's own file, which is intended.
Map<String, String> buildStaticFiles(String template) {
  final files = <String, String>{};
  for (final route in siteRoutes) {
    files[routeFile(route)] = fillTemplate(
      template,
      head: renderHead(route),
      shell: renderShell(route),
    );
  }
  files['404.html'] = fillTemplate(
    template,
    head: renderNotFoundHead(),
    shell: renderNotFoundShell(),
  );
  files['sitemap.xml'] = renderSitemap();
  files['robots.txt'] = renderRobots();
  return files;
}

/// File of a route under `build/web`: `/` is `index.html`, `/work/` is `work/index.html`.
String routeFile(RouteMeta route) =>
    route.path == '/' ? 'index.html' : '${route.path.substring(1)}index.html';

// ---------------------------------------------------------------------------------------------
// HEAD

/// Head tags of one route.
String renderHead(RouteMeta route) {
  final project = _projectOf(route);
  return _head(
    title: route.title,
    shareTitle: route.shareTitle,
    description: route.description,
    path: route.path,
    ogImage: route.ogImage,
    jsonLd: <Map<String, Object?>>[
      _personJsonLd(),
      if (project != null) _breadcrumbJsonLd(project),
    ],
  );
}

/// Head tags of `404.html`. The page is not indexed.
String renderNotFoundHead() => _head(
  title: notFoundTitle,
  shareTitle: notFoundTitle,
  description: NotFoundCopy.line,
  path: null,
  ogImage: '/og/home.png',
  jsonLd: const <Map<String, Object?>>[],
);

String _head({
  required String title,
  required String shareTitle,
  required String description,
  required String? path,
  required String ogImage,
  required List<Map<String, Object?>> jsonLd,
}) {
  final url = path == null ? null : absoluteUrl(path);
  final image = absoluteUrl(ogImage);
  final t = escapeHtml(shareTitle);
  final d = escapeHtml(description);
  final top = topBlock(path);
  final lines = <String>[
    '<title>${escapeHtml(title)}</title>',
    '<meta name="description" content="$d">',
    if (path == null)
      '<meta name="robots" content="noindex">'
    else
      '<link rel="canonical" href="${escapeHtml(url!)}">',
    '<meta property="og:type" content="website">',
    '<meta property="og:site_name" content="${escapeHtml(site.name)}">',
    '<meta property="og:title" content="$t">',
    '<meta property="og:description" content="$d">',
    if (url != null) '<meta property="og:url" content="${escapeHtml(url)}">',
    '<meta property="og:image" content="${escapeHtml(image)}">',
    '<meta property="og:image:width" content="$ogWidth">',
    '<meta property="og:image:height" content="$ogHeight">',
    '<meta property="og:image:alt" content="$t">',
    '<meta name="twitter:card" content="summary_large_image">',
    '<meta name="twitter:title" content="$t">',
    '<meta name="twitter:description" content="$d">',
    '<meta name="twitter:image" content="${escapeHtml(image)}">',
    // Paper is at the very top of every page. The site is light until the visitor picks dark, and
    // then the inline script in the template puts the dark colour here before the first paint.
    '<meta name="theme-color" content="$lightBackground">',
    // Read by the first block of the page (.sh-first in web/index.html).
    if (top != null) '<style>:root{${_topVariables(top)}}</style>',
    // The two pages with a script of their own.
    if (path == contactPath) '<script src="brief.js" defer></script>',
    if (path == '/services/') '<script src="demo.js" defer></script>',
    for (final data in jsonLd)
      '<script type="application/ld+json">${jsonForScript(data)}</script>',
  ];
  return lines.join('\n    ');
}

String _topVariables(({String light, String dark}) top) {
  final night = nights[top.dark]!;
  return '--top:${top.light};--top-end:${lightEnd(top.light)};'
      '--top-words:${isDeep(top.light) ? wordsOnDeep : wordsOnBright};'
      '--top-night:${night.ground};--top-dusk:${dusk(night)};--top-glow:${night.glow};'
      '--top-edge:rgba(255,255,255,.08)';
}

/// JSON that is safe inside a script tag: no `<` can end the tag early.
String jsonForScript(Object? data) =>
    jsonEncode(data).replaceAll('<', r'\u003c');

Map<String, Object?> _personJsonLd() {
  final place = site.location.split(',').map((part) => part.trim()).toList();
  final job = experience.first;
  return <String, Object?>{
    '@context': 'https://schema.org',
    '@type': 'Person',
    '@id': '${site.url}/#person',
    'name': site.name,
    'url': site.url,
    'jobTitle': job.role,
    'description': site.description,
    'email': site.email,
    'address': <String, Object?>{
      '@type': 'PostalAddress',
      'addressLocality': place.first,
      'addressCountry': place.last,
    },
    'worksFor': <String, Object?>{
      '@type': 'Organization',
      'name': job.company,
      if (job.companyUrl != null) 'url': job.companyUrl,
    },
    'alumniOf': <String, Object?>{
      '@type': 'CollegeOrUniversity',
      'name': education.university,
      'url': education.universityUrl,
    },
    'sameAs': <String>[for (final link in profileLinks) link.url],
  };
}

Map<String, Object?> _breadcrumbJsonLd(Project project) {
  final steps = <(String, String)>[
    (site.name, '/'),
    (WorkCopy.title, '/work/'),
    (project.name, project.path),
  ];
  return <String, Object?>{
    '@context': 'https://schema.org',
    '@type': 'BreadcrumbList',
    'itemListElement': <Map<String, Object?>>[
      for (var i = 0; i < steps.length; i++)
        <String, Object?>{
          '@type': 'ListItem',
          'position': i + 1,
          'name': steps[i].$1,
          'item': absoluteUrl(steps[i].$2),
        },
    ],
  };
}

Project? _projectOf(RouteMeta route) {
  for (final project in projects) {
    if (project.path == route.path) {
      return project;
    }
  }
  return null;
}

// ---------------------------------------------------------------------------------------------
// sitemap.xml and robots.txt

/// One `<url>` per route. No dates: nothing here knows when a page last changed, and a wrong
/// date is worse than none.
String renderSitemap() {
  final urls = <String>[
    for (final route in siteRoutes)
      '  <url><loc>${escapeHtml(absoluteUrl(route.path))}</loc></url>',
  ];
  return '<?xml version="1.0" encoding="UTF-8"?>\n'
      '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
      '${urls.join('\n')}\n'
      '</urlset>\n';
}

String renderRobots() =>
    'User-agent: *\nAllow: /\n\nSitemap: ${absoluteUrl('/sitemap.xml')}\n';

// ---------------------------------------------------------------------------------------------
// SHELL

/// The visible page for one route: header, content, footer.
String renderShell(RouteMeta route) {
  final project = _projectOf(route);
  final String main;
  if (project != null) {
    main = _caseStudy(project);
  } else {
    main = switch (route.path) {
      '/' => _home(),
      '/work/' => _work(),
      '/services/' => _services(),
      '/about/' => _about(),
      '/cv/' => _cv(),
      '/contact/' => _contact(),
      _ => throw StateError('No static page is written for ${route.path}.'),
    };
  }
  return _frame(
    main,
    path: route.path,
    last: route.path == '/' ? _callToAction() : null,
  );
}

/// The 404 page: the same words as the app's not found page.
String renderNotFoundShell() => _frame(
  _opening(
    title: _notFound,
    lede: NotFoundCopy.line,
    actions:
        '${_a('/', NotFoundCopy.home, cls: 'sh-btn')} '
        '${_a('/work/', NotFoundCopy.work, cls: 'sh-ghost')}',
    path: null,
  ),
  path: '',
);

/// The class of the first block. Empty on a page that starts on the plain paper.
String _topClass(String? path) {
  final top = topBlock(path);
  return top == null ? '' : ' sh-block sh-first ${_wordsClass(top.light)}';
}

String _wordsClass(String ground) => isDeep(ground) ? 'sh-deep' : 'sh-bright';

/// The class and the style of a round block in one colour. [cls] says what the block is.
String _ground(String ground, {String cls = ''}) {
  final night = nights[ground]!;
  return 'class="${cls.isEmpty ? '' : '$cls '}sh-block ${_wordsClass(ground)}" '
      'style="--ground:$ground;--ground-end:${lightEnd(ground)};'
      '--night:${night.ground};--dusk:${dusk(night)};--glow:${night.glow}"';
}

/// The page around [main]: the bars over it and the footer below. [last] goes into the
/// footer's own block, above the links.
String _frame(String main, {required String path, String? last}) {
  final pages = <String>[
    for (final item in mainNav) _a(item.path, item.label),
    _a(contactPath, ShellCopy.start),
  ];
  final elsewhere = <String>[
    for (final link in profileLinks) _a(link.url, link.label, external: true),
    _a('mailto:${site.email}', site.email),
  ];
  return '''
${renderBars(path)}
<div id="shell">
  <main class="sh-main">
$main
  </main>
  <footer class="sh-foot">${last == null ? '' : '\n$last'}
    <div class="sh-wrap sh-links">
    <div>
      <p class="sh-name">${escapeHtml(site.name)}</p>
      <p>${escapeHtml(site.tagline)}</p>
    </div>
    <nav aria-label="${escapeHtml(FooterCopy.pages)}">
      <p class="sh-label">${escapeHtml(FooterCopy.pages)}</p>
${_lines(pages)}
    </nav>
    <nav aria-label="${escapeHtml(FooterCopy.elsewhere)}">
      <p class="sh-label">${escapeHtml(FooterCopy.elsewhere)}</p>
${_lines(elsewhere)}
    </nav>
    <div class="sh-made">${escapeHtml(FooterCopy.madeWith)}<svg viewBox="0 0 24 24" role="img" aria-label="love"><path d="M12 21.35l-1.45-1.32C5.400 15.360 2 12.280 2 8.500 2 5.420 4.420 3 7.500 3c1.740 0 3.410.810 4.500 2.090C13.090 3.810 14.760 3 16.500 3 19.580 3 22 5.420 22 8.500c0 3.780-3.400 6.860-8.550 11.540z"></path></svg>${escapeHtml(FooterCopy.andFlutter)}
      ${_p(FooterCopy.builtNote)}
      ${path == '/services/' ? _p(FooterCopy.liveNote) : _a('/services/', FooterCopy.liveNote)}
    </div>
    </div>
  </footer>
</div>''';
}

String _lines(List<String> items) =>
    items.map((item) => '      $item').join('\n');

// Small builders. A plain `String` argument is escaped. A parameter named `html` is trusted
// markup made by these builders.

/// [spoken] is the name for a screen reader, for a link whose own words do not say where it goes.
/// It starts with the words that can be seen.
String _a(
  String href,
  String label, {
  String? cls,
  String? spoken,
  bool external = false,
}) {
  final c = cls == null ? '' : ' class="$cls"';
  final name = spoken == null ? '' : ' aria-label="${escapeHtml(spoken)}"';
  final rel = external ? ' rel="noopener"' : '';
  return '<a$c$name href="${escapeHtml(href)}"$rel>${escapeHtml(label)}</a>';
}

String _p(String text, {String? cls, String? html}) {
  final c = cls == null ? '' : ' class="$cls"';
  return '<p$c>${html ?? escapeHtml(text)}</p>';
}

String _h(int level, String text, {String? html, String? cls}) {
  final c = cls == null ? '' : ' class="$cls"';
  return '<h$level$c>${html ?? escapeHtml(text)}</h$level>';
}

/// A title of a page or of the last block of Home, with its lines stretched to one width.
String _title(int level, String text) {
  final fit = fitTitles[text];
  if (fit == null) {
    return _h(level, text, cls: 'sh-plain');
  }
  final cells = List<FitLine>.of(fit.narrow);
  final rows = <String>[];
  for (final (line, stretch) in fit.wide) {
    final spans = <String>[];
    final words = <String>[];
    while (words.join(' ') != line) {
      if (cells.isEmpty) {
        throw StateError('The narrow lines of "$text" do not add up to it.');
      }
      final (word, narrow) = cells.removeAt(0);
      words.add(word);
      spans.add(
        '<span style="--n:$narrow%;--ns:${_spacing(narrow)}">'
        '${escapeHtml(word)}</span>',
      );
    }
    rows.add(
      '<span style="--w:$stretch%;--ws:${_spacing(stretch)}">'
      '${spans.join(' ')}</span>',
    );
  }
  final growth = <String>[
    if (fit.wideGrowth != 1) '--gw:${fit.wideGrowth}',
    if (fit.narrowGrowth != 1) '--gn:${fit.narrowGrowth}',
  ].join(';');
  final style = growth.isEmpty ? '' : ' style="$growth"';
  return '<h$level class="sh-fit"$style>${rows.join(' ')}</h$level>';
}

/// The name on a project block, as one link.
String _blockName(int level, Project project, String name) {
  final lines = fitNames[name]!;
  String style((String, double) line) =>
      'style="--n:${line.$2}%;--ns:${_spacing(line.$2)}"';
  if (lines.length == 1) {
    return '<h$level class="sh-app-name" ${style(lines.single)}>'
        '${_a(project.path, name)}</h$level>';
  }
  final spans = <String>[
    for (final line in lines)
      '<span ${style(line)}>${escapeHtml(line.$1)}</span>',
  ];
  return '<h$level class="sh-app-name">'
      '<a href="${escapeHtml(project.path)}">${spans.join(' ')}</a></h$level>';
}

/// A full block in the colour of one project: its name very large, then [text].
String _block(
  int level,
  Project project, {
  required String name,
  required List<String> text,
}) {
  final ground = projectGrounds[project.slug]!;
  return [
    '<article ${_ground(ground, cls: 'sh-app')}>',
    '<div class="sh-wrap">',
    '<div class="sh-app-title">',
    storeIcons(project),
    _blockName(level, project, name),
    '</div>',
    '<div class="sh-app-text">',
    ...text,
    _p(
      '',
      html: _a(
        project.path,
        HomeCopy.chapterLink,
        cls: 'sh-ghost',
        spoken: '${HomeCopy.chapterLink}, $name',
      ),
    ),
    '</div>',
    '</div>',
    projectPhones(project),
    '</article>',
  ].join('\n');
}

/// Period, then installs or status, as the case study facts say them.
String _projectMeta(Project project) => <String>[
  project.period,
  if (project.installs != null) '${WorkCopy.installs}: ${project.installs}',
  if (project.status != null) project.status!,
].join('. ');

String _ul(Iterable<String> itemsHtml, {required String cls}) =>
    '<ul class="$cls">\n${itemsHtml.map((item) => '<li>$item</li>').join('\n')}\n</ul>';

List<String> _escaped(Iterable<String> items) => items.map(escapeHtml).toList();

/// Pairs of a name and what it is. The second value is trusted markup.
String _defs(Iterable<(String, String)> pairs, {String cls = 'sh-defs'}) => [
  '<dl class="$cls">',
  for (final (name, html) in pairs)
    '<div><dt>${escapeHtml(name)}</dt><dd>$html</dd></div>',
  '</dl>',
].join('\n');

/// The first block of a page: its title as the one `h1`, the lede with the buttons beside it on
/// a wide window, then [body]. [path] gives it the colour of [topBlock]; without one it stands on
/// the paper. [foot] stands on the lower edge of the block, over its whole width.
String _opening({
  required String title,
  String? before,
  String? lede,
  String? actions,
  String body = '',
  String foot = '',
  String? path = '',
}) {
  return [
    '<section class="sh-open${_topClass(path)}">',
    '<div class="sh-wrap">',
    ?before,
    _title(1, title),
    if (lede != null || actions != null) ...<String>[
      '<div class="sh-intro">',
      '<div>',
      if (lede != null) _p(lede, cls: 'sh-lede'),
      '</div>',
      if (actions != null) _p('', cls: 'sh-actions', html: actions),
      '</div>',
    ],
    if (body.isNotEmpty) body,
    '</div>',
    if (foot.isNotEmpty) foot,
    '</section>',
  ].join('\n');
}

/// A section on the page itself. On a wide window the title stands at the left and [body] beside
/// it, or above it when the body needs the [full] width.
String _section(
  String title, {
  required String body,
  String? lede,
  String? link,
  bool full = false,
}) {
  return [
    '<section class="sh-section">',
    '<div class="sh-wrap ${full ? 'sh-full' : 'sh-split'}">',
    '<div class="sh-side">',
    _h(2, title),
    if (lede != null) _p(lede),
    if (link != null) _p('', html: link),
    '</div>',
    '<div class="sh-body">',
    body,
    '</div>',
    '</div>',
    '</section>',
  ].join('\n');
}

String _projectLink(Project project) =>
    '<a class="sh-chip" href="${escapeHtml(project.path)}">'
    '${appIcon(project.icon!)}${escapeHtml(project.name)}</a>';

/// The projects where a service was done, as links.
String _proof(Service service) => [
  for (final slug in service.proof)
    if (projectBySlug(slug) != null) _projectLink(projectBySlug(slug)!),
].join(' ');

// ----- Home

String _home() {
  final work = [
    '<section class="sh-apps">',
    '<div class="sh-wrap sh-bar">',
    _h(2, HomeCopy.workTitle),
    _p('', html: _a('/work/', HomeCopy.workAll, cls: 'sh-more')),
    '</div>',
    for (final project in featuredProjects) _homeBlock(project),
    '</section>',
  ].join('\n');

  final servicesSection = _section(
    HomeCopy.servicesTitle,
    lede: ServicesCopy.lede,
    link: _a('/services/', HomeCopy.servicesAll, cls: 'sh-more'),
    body: _ul(<String>[
      for (final service in services) _homeService(service),
    ], cls: 'sh-do'),
  );

  final about = _section(
    HomeCopy.aboutTitle,
    body: [
      for (final paragraph in HomeCopy.about) _p(paragraph, cls: 'sh-lede'),
      _p('', html: _a('/about/', HomeCopy.aboutLink, cls: 'sh-more')),
    ].join('\n'),
  );

  return [
    heroReel(),
    work,
    servicesSection,
    about,
    if (ProcessCopy.steps.isNotEmpty) _process(),
    if (FaqCopy.items.isNotEmpty) _faq(),
  ].join('\n');
}

/// The last words of Home. They stand in the footer's block, over the links.
String _callToAction() {
  final platforms = profileLinks
      .where((link) => link.label == 'Upwork' || link.label == 'Fiverr')
      .map((link) => _a(link.url, link.label, external: true))
      .join(' ');
  return [
    '<section class="sh-cta">',
    '<div class="sh-wrap">',
    _title(2, HomeCopy.ctaTitle),
    '<div class="sh-intro">',
    '<div>',
    _p(HomeCopy.ctaLede, cls: 'sh-lede'),
    _p('', html: '${escapeHtml(HomeCopy.ctaPlatformLine)} $platforms'),
    _p(
      '',
      html:
          '${escapeHtml(HomeCopy.ctaEmailLine)} ${_a('mailto:${site.email}', site.email)}',
    ),
    '</div>',
    _p(
      '',
      cls: 'sh-actions',
      html: _a(contactPath, HomeCopy.primaryCta, cls: 'sh-btn'),
    ),
    '</div>',
    '</div>',
    '</section>',
  ].join('\n');
}

/// A project on Home: the short words of its card, not the full facts.
String _homeBlock(Project project) {
  final card = HomeCopy.cards[project.slug]!;
  return _block(
    3,
    project,
    name: card.name,
    text: <String>[
      _p(card.line),
      _p(card.fact, cls: 'sh-fact'),
    ],
  );
}

/// A service on Home: its name very large, the short text, and the real icons of the apps where he
/// did it. The icons are what separates one service from the next, so there is no line.
String _homeService(Service service) {
  final copy = HomeCopy.services[service.id]!;
  return [_h(3, copy.title), _p(copy.body), _where(service)].join('\n');
}

/// The store listings: name, installs, then what the app is.
String _listings() => _ul(<String>[
  for (final listing in playListings)
    '${_a(listing.url, listing.name, external: true)} '
        '<span class="sh-count">${escapeHtml(listing.installs)}</span> '
        '<span class="sh-meta">${escapeHtml(listing.note)}</span>',
], cls: 'sh-listings');

String _process() => _section(
  ProcessCopy.title,
  body: _ul(<String>[
    for (final step in ProcessCopy.steps)
      '${_h(3, step.title)}\n${_p(step.body)}',
  ], cls: 'sh-rows'),
);

String _faq() => _section(
  FaqCopy.title,
  body: _ul(<String>[
    for (final item in FaqCopy.items)
      '${_h(3, item.question)}\n${_p(item.answer)}',
  ], cls: 'sh-rows'),
);

// ----- Work

String _work() {
  return [
    _opening(
      title: WorkCopy.title,
      lede: WorkCopy.lede,
      body: _p('${projects.length} ${WorkCopy.countLabel}', cls: 'sh-meta'),
      path: '/work/',
    ),
    '<div class="sh-apps">',
    for (final project in projects)
      _block(
        2,
        project,
        name: project.name,
        text: <String>[
          _p(project.headline, cls: 'sh-fact'),
          _p(project.context),
          _p(_projectMeta(project)),
        ],
      ),
    '</div>',
    _section(
      WorkCopy.listingsTitle,
      lede: WorkCopy.listingsLede,
      body: _listings(),
      full: true,
    ),
  ].join('\n');
}

// ----- Case study

String _caseStudy(Project project) {
  final link = project.link;
  final installs = project.installs;
  final status = project.status;
  final index = projects.indexOf(project);
  final previous = projects[(index - 1 + projects.length) % projects.length];
  final next = projects[(index + 1) % projects.length];
  final need = CaseCopy.needLines[project.slug];

  final facts = _defs(<(String, String)>[
    (CaseCopy.context, escapeHtml(project.context)),
    (CaseCopy.period, escapeHtml(project.period)),
    if (installs != null) (CaseCopy.installs, escapeHtml(installs)),
    if (status != null) (CaseCopy.status, escapeHtml(status)),
  ], cls: 'sh-facts');

  return [
    _opening(
      before:
          '<nav class="sh-crumb" aria-label="Breadcrumb">${_a('/work/', CaseCopy.back)}</nav>',
      title: project.name,
      lede: project.headline,
      actions: link == null
          ? null
          : _a(link.url, link.label, cls: 'sh-ghost', external: true),
      body: facts,
      foot: project.screenshots.isEmpty ? '' : projectStrip(project),
      path: project.path,
    ),
    _section(
      CaseCopy.did,
      body: [
        _ul(_escaped(project.bullets), cls: 'sh-rows'),
        if (project.screenshots.isEmpty) _p(CaseCopy.noScreens, cls: 'sh-meta'),
      ].join('\n'),
    ),
    _section(
      CaseCopy.builtWith,
      body: _ul(_escaped(project.stack), cls: 'sh-words'),
    ),
    _section(
      CaseCopy.needTitle,
      body: [
        if (need != null) _p(need, cls: 'sh-lede'),
        _p(
          '',
          cls: 'sh-actions',
          html: _a(
            '$contactPath?type=${project.briefType}',
            CaseCopy.needButton,
            cls: 'sh-btn',
          ),
        ),
      ].join('\n'),
    ),
    '<nav class="sh-pair" aria-label="${escapeHtml(WorkCopy.title)}">',
    _neighbour(CaseCopy.previous, previous),
    _neighbour(CaseCopy.next, next),
    '</nav>',
  ].join('\n');
}

/// The project before or after, in its own colour.
String _neighbour(String label, Project project) {
  final ground = projectGrounds[project.slug]!;
  return '<a ${_ground(ground)} href="${escapeHtml(project.path)}">'
      '<span>${escapeHtml(label)}</span> '
      '<strong>${escapeHtml(project.name)}</strong></a>';
}

// ----- Services

/// The phone with the six demos, and then every service in full.
String _services() => [
  servicesReel(),
  _section(
    ServicesCopy.title,
    lede: ServicesCopy.lede,
    body: [
      '<ul class="sh-do">',
      for (final service in services)
        // An icon of the phone leads here where the phone cannot show its demo.
        '<li id="${service.id}">${_service(service)}</li>',
      '</ul>',
    ].join('\n'),
  ),
  if (ProcessCopy.steps.isNotEmpty) _process(),
  if (FaqCopy.items.isNotEmpty) _faq(),
].join('\n');

String _service(Service service) => [
  _h(3, service.title),
  _p(service.body),
  _p('${ServicesCopy.stack}: ${service.stack.join(', ')}', cls: 'sh-meta'),
  if (_proof(service).isNotEmpty) _where(service),
  _p(
    '',
    html: _a(
      '$contactPath?type=${service.briefType}',
      ServicesCopy.start,
      cls: 'sh-more',
      spoken: '${ServicesCopy.start}, ${service.title}',
    ),
  ),
].join('\n');

/// The real icons of the apps where he did it.
String _where(Service service) => _p(
  '',
  cls: 'sh-where',
  html:
      '<span class="sh-said">${escapeHtml(HomeCopy.proofLabel)}:</span> '
      '${_proof(service)}',
);

// ----- About

String _about() {
  final project = research.project;
  final researchBody = [
    _ul(_escaped(research.interests), cls: 'sh-rows'),
    _h(3, project.name),
    _p('${AboutCopy.finalYear}. ${project.context}', cls: 'sh-meta'),
    _p('${CaseCopy.builtWith}: ${project.stack.join(', ')}', cls: 'sh-meta'),
    _ul(_escaped(project.bullets), cls: 'sh-points'),
    _p('${AboutCopy.supervisor}. ${project.supervisor}', cls: 'sh-meta'),
  ].join('\n');

  final elsewhere = _ul(<String>[
    for (final link in profileLinks)
      if (link.label == 'LinkedIn' || link.label == 'GitHub')
        _a(link.url, link.label, external: true),
  ], cls: 'sh-words');

  return [
    _opening(
      title: AboutCopy.title,
      lede: summary.first,
      body: [
        for (final paragraph in summary.skip(1)) _p(paragraph),
        _p(site.location, cls: 'sh-meta'),
      ].join('\n'),
      foot: aboutFan(),
      path: '/about/',
    ),
    _section(AboutCopy.experience, body: _roles()),
    _section(AboutCopy.skills, body: _skills()),
    _section(AboutCopy.education, body: _educationBlock()),
    _section(AboutCopy.research, body: researchBody),
    _section(
      AboutCopy.languages,
      body: _defs(<(String, String)>[
        for (final language in languages)
          (language.name, escapeHtml(language.level)),
      ]),
    ),
    _section(AboutCopy.elsewhere, body: elsewhere),
  ].join('\n');
}

String _skills() => _defs(<(String, String)>[
  for (final skill in skills) (skill.area, escapeHtml(skill.items)),
]);

String _roles() =>
    '<div class="sh-roles">\n${experience.map(_role).join('\n')}\n</div>';

String _role(Experience role) {
  final company = role.companyUrl == null
      ? escapeHtml(role.company)
      : _a(role.companyUrl!, role.company, external: true);
  return [
    '<article>',
    _h(3, role.role),
    _p('', html: company),
    _p('${role.place}. ${role.period}', cls: 'sh-meta'),
    _ul(_escaped(role.bullets), cls: 'sh-points'),
    '</article>',
  ].join('\n');
}

String _educationBlock() => [
  _h(3, education.degree),
  _p(
    '',
    html:
        '${_a(education.schoolUrl, education.school, external: true)}, '
        '${_a(education.universityUrl, education.university, external: true)}',
  ),
  _p('${education.place}. ${education.period}', cls: 'sh-meta'),
  _p(education.note),
].join('\n');

// ----- CV

String _cv() {
  final linkedin = profileLinks.firstWhere((link) => link.label == 'LinkedIn');
  return [
    _opening(
      title: CvCopy.title,
      lede: CvCopy.lede,
      actions:
          '${_a(site.cvFile, CvCopy.download, cls: 'sh-btn')} '
          '${_a(linkedin.url, CvCopy.linkedin, cls: 'sh-ghost', external: true)}',
      path: '/cv/',
    ),
    _section(CvCopy.roles, body: _roles()),
    _section(CvCopy.education, body: _educationBlock()),
    _section(CvCopy.topSkills, body: _skills()),
  ].join('\n');
}

// ----- Contact

/// The form on one page. web/brief.js writes the brief beside it while the visitor answers, and hands
/// it to their mail app or to WhatsApp. Without scripts the page asks for a message instead.
String _contact() {
  return [
    _opening(
      title: ContactCopy.title,
      body: [
        _p(ContactCopy.lede, cls: 'sh-lede sh-scripted'),
        _p(ContactCopy.withoutForm, cls: 'sh-lede sh-unscripted'),
      ].join('\n'),
      path: '/contact/',
    ),
    '<section class="sh-section sh-scripted">',
    '<div class="sh-wrap">',
    '<form class="sh-form" novalidate data-words="${escapeHtml(jsonEncode(briefForScript))}">',
    '<div class="sh-asks">',
    _choices(
      'types',
      ContactCopy.typeQuestion,
      help: ContactCopy.typeHelp,
      several: true,
      options: ContactCopy.types,
    ),
    _choices(
      'platform',
      ContactCopy.platformQuestion,
      options: _same(ContactCopy.platforms),
    ),
    _choices(
      'timeline',
      ContactCopy.timelineQuestion,
      options: _same(ContactCopy.timelines),
    ),
    _choices(
      'budget',
      ContactCopy.budgetQuestion,
      help: ContactCopy.budgetHelp,
      options: _same(ContactCopy.budgets),
    ),
    '<div class="sh-ask" data-ask="message">',
    _h(
      2,
      '',
      html:
          '<label for="message">${escapeHtml(ContactCopy.messageLabel)}</label>',
    ),
    '<p class="sh-help" id="message-help">${escapeHtml(ContactCopy.messageHelp)}</p>',
    '<textarea class="sh-field" id="message" name="message" rows="5" '
        'aria-describedby="message-help message-wrong"></textarea>',
    '<p class="sh-count" aria-hidden="true"></p>',
    _wrong('message'),
    '</div>',
    '<div class="sh-two">',
    _field('name', ContactCopy.nameLabel, extra: 'autocomplete="name"'),
    _field(
      'link',
      ContactCopy.linkLabel,
      extra: 'inputmode="url" autocomplete="url" autocapitalize="none" spellcheck="false"',
    ),
    '</div>',
    '</div>',
    _sheet(),
    '</form>',
    '</div>',
    '</section>',
    _section(
      ContactCopy.sideTitle,
      body: [
        '<p class="sh-way">${_a('mailto:${site.email}', site.email)}'
            '<button class="sh-copy" type="button" data-copy="${escapeHtml(site.email)}">'
            '${escapeHtml(HomeCopy.copyEmail)}</button></p>',
        '<p class="sh-way">'
            '<a href="${escapeHtml(site.whatsappUrl)}" rel="noopener">'
            '${escapeHtml(ContactCopy.whatsappLabel)} ${escapeHtml(site.whatsappNumber)}</a></p>',
        _ul(<String>[
          for (final link in profileLinks)
            _a(link.url, link.label, external: true),
        ], cls: 'sh-words'),
      ].join('\n'),
      full: true,
    ),
  ].join('\n');
}

List<(String, String)> _same(List<String> options) => <(String, String)>[
  for (final option in options) (option, option),
];

/// The place under a question where web/brief.js says what is missing.
String _wrong(String key) =>
    '<p class="sh-wrong" id="$key-wrong" role="alert"></p>';

/// One question with its answers. [options] are a value and the words for it.
String _choices(
  String key,
  String question, {
  required List<(String, String)> options,
  String? help,
  bool several = false,
}) => [
  '<fieldset class="sh-ask" data-ask="$key" aria-describedby="$key-wrong">',
  '<legend>${_h(2, question)}</legend>',
  if (help != null) _p(help, cls: 'sh-help'),
  '<p class="sh-pills">',
  for (final (value, label) in options)
    '<label class="sh-pill"><input type="${several ? 'checkbox' : 'radio'}" '
        'name="$key" value="${escapeHtml(value)}"><i aria-hidden="true"></i>'
        '<span>${escapeHtml(label)}</span></label>',
  '</p>',
  _wrong(key),
  '</fieldset>',
].join('\n');

String _field(String key, String label, {required String extra}) => [
  '<div class="sh-ask" data-ask="$key">',
  '<label class="sh-ask-name" for="$key">${escapeHtml(label)}</label>',
  '<input class="sh-field" id="$key" name="$key" type="text" $extra aria-describedby="$key-wrong">',
  _wrong(key),
  '</div>',
].join('\n');

/// The brief as it will be sent. It fills itself while the visitor answers.
String _sheet() => [
  '<div class="sh-sheet sh-deep">',
  _h(2, ContactCopy.yourBrief),
  '<dl>',
  for (final (key, label) in <(String, String)>[
    ('types', ContactCopy.briefNeeds),
    ('platform', ContactCopy.briefPlatform),
    ('timeline', ContactCopy.briefTimeline),
    ('budget', ContactCopy.briefBudget),
    ('name', ContactCopy.briefName),
    ('message', ContactCopy.briefAbout),
  ])
    '<div><dt>${escapeHtml(label)}</dt>'
        '<dd class="blank" data-say="$key">${escapeHtml(ContactCopy.reviewNotYet)}</dd></div>',
  '</dl>',
  '<p class="sh-send">',
  '<a class="sh-btn" data-send="email" href="mailto:${site.email}">${escapeHtml(ContactCopy.sendEmail)}</a>',
  '<a class="sh-ghost" data-send="whatsapp" href="${escapeHtml(site.whatsappUrl)}" target="_blank" rel="noopener">${escapeHtml(ContactCopy.sendWhatsapp)}</a>',
  '<button class="sh-copy" type="button" data-send="copy">${escapeHtml(ContactCopy.copyBrief)}</button>',
  '</p>',
  _p(ContactCopy.sentNote),
  '<p class="sh-long" role="status" hidden>${escapeHtml(ContactCopy.longNote)}</p>',
  '</div>',
].join('\n');
