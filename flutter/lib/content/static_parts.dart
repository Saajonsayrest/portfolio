// The parts of the static pages that are more than text: the bars, the phones and the first screen
// of Home. PURE DART, like static_pages.dart, which puts them on the pages.
//
// The bars are not part of the page under them. web/site.js moves them.
import 'copy.dart';
import 'bright.dart';
import 'mark.dart';
import 'profile.dart';
import 'routes.dart';
import 'site.dart';
import 'static_pages.dart';

// ---------------------------------------------------------------------------------------------
// PICTURES

/// Address of a small picture of [asset], made by tool/shots.sh.
/// `assets/screenshots/wipray/home.webp` at 400 is `/shots/wipray-home-400.webp`.
String shotUrl(String asset, int width) {
  final parts = asset.split('/');
  final folder = parts[parts.length - 2];
  final name = parts.last.substring(0, parts.last.lastIndexOf('.'));
  return '/shots/$folder-$name-$width.webp';
}

/// Address of a small app icon. `assets/icons/ncash.png` is `/shots/icon-ncash.webp`.
String iconUrl(String asset) {
  final file = asset.split('/').last;
  return '/shots/icon-${file.substring(0, file.lastIndexOf('.'))}.webp';
}

/// A picture of a screen. [sizes] says how wide it is shown, so a phone gets the small file. A browser
/// fetches it when it comes near the window. One that is hidden until it moves in has to be there
/// [ahead], or it would come in empty. An empty [alt] is for one that only decorates.
String _picture(
  String asset, {
  required (int, int) shape,
  required String sizes,
  String alt = '',
  bool ahead = false,
}) =>
    '<img src="${shotUrl(asset, 400)}" '
    'srcset="${shotUrl(asset, 400)} 400w, ${shotUrl(asset, 720)} 720w" '
    'sizes="$sizes" width="${shape.$1}" height="${shape.$2}" '
    'alt="${escapeHtml(alt)}" decoding="async" ${ahead ? 'fetchpriority="low"' : 'loading="lazy"'}>';

String appIcon(String asset) =>
    '<img class="sh-icon" src="${iconUrl(asset)}" width="72" height="72" alt="" '
    'decoding="async" loading="lazy">';

/// One screen of [project] in a phone, or one of its store posters, which hold a phone already.
String phoneShot(
  Project project,
  String asset, {
  required String sizes,
  String alt = '',
}) {
  final picture = _picture(
    asset,
    shape: project.shotSize,
    sizes: sizes,
    alt: alt,
  );
  return '<span class="${project.posters ? 'sh-poster' : 'sh-phone'}">$picture</span>';
}

/// Up to three phones behind one another at the foot of a block, the best one in front. The first
/// in the page stands at the back.
String projectPhones(Project project) {
  final shots = <String>{
    ...project.cardShots,
    ...project.screenshots,
  }.take(3).toList();
  if (shots.isEmpty) {
    return '';
  }
  return [
    '<div class="sh-phones" data-count="${shots.length}" aria-hidden="true">',
    for (final shot in shots.reversed)
      phoneShot(project, shot, sizes: '(min-width: 1024px) 340px, 62vw'),
    '</div>',
  ].join('\n');
}

/// Every screen of [project] side by side, cut by the lower edge of the first block.
String projectStrip(Project project) => [
  '<div class="sh-strip">',
  for (final shot in project.screenshots)
    phoneShot(
      project,
      shot,
      sizes: '(min-width: 1024px) 300px, 56vw',
      alt: 'A screen of ${project.name}',
    ),
  '</div>',
].join('\n');

/// The real icons of a project, each with its installs. They open Google Play.
String storeIcons(Project project) {
  final listings = listingsOf(project);
  if (listings.isEmpty) {
    return '<p class="sh-stores"><span class="sh-store">${appIcon(project.icon!)}'
        '<span>${escapeHtml(HomeCopy.notReleased)}</span></span></p>';
  }
  final links = <String>[
    for (final listing in listings)
      '<a class="sh-store" href="${escapeHtml(listing.url)}" rel="noopener">'
          '${appIcon(listing.icon)}'
          '<span class="sh-said">${escapeHtml(listing.name)}</span> '
          '<span>${escapeHtml(listings.length > 1 ? listing.installs : HomeCopy.onPlay)}</span></a>',
  ];
  return '<p class="sh-stores">${links.join(' ')}</p>';
}

// ---------------------------------------------------------------------------------------------
// THE BARS

/// The icon of each page in lines. On a phone the open page shows it filled.
const Map<String, String> _icons = <String, String>{
  '/work/':
      '<rect x="3.5" y="3.5" width="7" height="7" rx="2.4"></rect>'
      '<rect x="13.5" y="3.5" width="7" height="7" rx="2.4"></rect>'
      '<rect x="3.5" y="13.5" width="7" height="7" rx="2.4"></rect>'
      '<rect x="13.5" y="13.5" width="7" height="7" rx="2.4"></rect>',
  '/services/': '<path d="M14.8 3.1a5.9 5.9 0 0 0-5.3 8.1l-5.7 5.7a2.4 2.4 0 0 0 3.4 3.4l5.7-5.7a5.9 5.9 0 0 0 7.8-6.9l-3.4 3.4-3.3-.9-.9-3.3 3.4-3.4a5.9 5.9 0 0 0-1.7-.4z"></path>',
  '/about/':
      '<circle cx="12" cy="7.6" r="4.1"></circle>'
      '<path d="M4.4 20.4c0-3.8 3.2-5.5 7.6-5.5s7.6 1.7 7.6 5.5z"></path>',
  '/cv/':
      '<rect x="4.8" y="3.2" width="14.4" height="17.6" rx="3.4"></rect>'
      '<path d="M9 8.6h6M9 12.4h6M9 16.2h3.2"></path>',
};

/// The filled CV keeps its lines: they are holes in the page. Filled like the others it would be a
/// plain dark block.
const String _fullCv =
    '<path class="bar-full" fill-rule="evenodd" stroke="none" d="M8.2 2.200h7.600a4.400 4.400 0 0 1 4.400 4.400v10.800a4.400 4.400 0 0 1-4.400 4.400H8.200a4.400 4.400 0 0 1-4.400-4.400V6.600a4.400 4.400 0 0 1 4.400-4.400z'
    'M9 7.500a1.100 1.100 0 0 0 0 2.200h6a1.100 1.100 0 0 0 0-2.200z'
    'M9 11.300a1.100 1.100 0 0 0 0 2.200h6a1.100 1.100 0 0 0 0-2.200z'
    'M9 15.100a1.100 1.100 0 0 0 0 2.200h3.200a1.100 1.100 0 0 0 0-2.200z"></path>';

String _icon(String path) {
  final lines = _icons[path]!;
  final full = path == '/cv/' ? _fullCv : '<g class="bar-full">$lines</g>';
  return '<svg viewBox="0 0 24 24" aria-hidden="true">$lines$full</svg>';
}

/// A second pane around the edge of a bar, the thick rim of the glass (web/index.html).
const String _lip = '<i class="bar-lip" aria-hidden="true"></i>';

/// His mark and name, the pages with "Start", and the theme switch: three pieces of
/// glass and nothing between them. [path] is empty on the page for a wrong address.
String renderBars(String path) {
  final top = topBlock(path);
  final on = top == null || !isDeep(top.light) ? 'bright' : 'deep';
  final links = <String>[
    for (final item in mainNav)
      '<a${isInSection(path, item.path) ? ' aria-current="page"' : ''} href="${item.path}">'
          '${_icon(item.path)}'
          '<span>${escapeHtml(item.label)}</span></a>',
  ];
  return '''
<header id="bars" data-on="$on">
  <a class="bar-me glass" href="/" aria-label="${escapeHtml(site.name)}, home">$_lip<svg class="bar-mark" viewBox="0 0 30 30" aria-hidden="true"><path d="$markPath"></path></svg><svg class="bar-way" aria-hidden="true"><rect pathLength="1"></rect></svg><span>${escapeHtml(ShellCopy.name)}</span></a>
  <nav class="bar-pages glass" aria-label="${escapeHtml(ShellCopy.pages)}">$_lip<span class="bar-drop" aria-hidden="true"></span>
    ${links.join('\n    ')}
    <a class="bar-start" href="$contactPath" aria-label="${escapeHtml(ShellCopy.start)}"><span class="bar-long">${escapeHtml(ShellCopy.start)}</span><span class="bar-short">${escapeHtml(ShellCopy.startShort)}</span></a>
  </nav>
  <button class="bar-theme glass" type="button" aria-label="${escapeHtml(ShellCopy.theme)}">$_lip<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 14.2A8.4 8.4 0 0 1 9.8 4a8.4 8.4 0 1 0 10.2 10.2z"></path></svg></button>
</header>''';
}

// ---------------------------------------------------------------------------------------------
// THE FIRST SCREEN OF HOME

/// The headline in three lines, each with the letter width that fills the line. The font size is the
/// line divided by [heroEms], and test/web_shell_test.dart measures them.
const double heroEms = 5.55;
const List<FitLine> heroFit = <FitLine>[
  ('I build your app,', 65.4),
  ('from first call', 71.5),
  ('to app store.', 78.7),
];

String _fit(double stretch) =>
    '--n:$stretch%;--ns:${letterSpacingEm(stretch).toStringAsFixed(4)}em';

/// The words of the first screen, the phone with a call from Sajon and the best apps, and the row of
/// icons. The scroll brings one app after the other onto the phone, and the browser does all of that
/// by itself (`.sh-hero` in web/index.html).
String heroReel() => _reel(
  title: _heroTitle(heroFit),
  words: [
    '<p class="sh-hello sh-said">${escapeHtml(HomeCopy.hello)}</p>',
    '<p class="sh-lede">${escapeHtml(HomeCopy.lede)}</p>',
    '<p class="sh-actions"><a class="sh-btn" href="$contactPath">${escapeHtml(HomeCopy.primaryCta)}</a> '
        '<a class="sh-ghost" href="/work/">${escapeHtml(HomeCopy.secondaryCta)}</a></p>',
  ],
  first: _callScreen(),
  hint: HomeCopy.reelTitle,
  stops: [
    // An app without a fitted name has no place on the HTML pages (Family Home, until the client
    // says yes).
    for (final (index, app)
        in heroApps.where((a) => fitNames.containsKey(a.name)).indexed)
      _appStop(index + 1, app),
  ],
);

/// One app of the first screen of Home.
_Stop _appStop(int i, HeroApp app) {
  final path = app.href;
  return (
    colour: projectGrounds[app.slug]!,
    light: app.light,
    screen:
        '<a class="sh-scr" style="--i:$i" href="$path" tabindex="-1" aria-hidden="true">'
        '${_picture(app.screen, shape: (800, 1738), sizes: '(min-width: 1024px) 350px, 260px', ahead: true)}</a>',
    tale: [
      '<h2 class="sh-tale-name" style="${_fit(fitNames[app.name]!.single.$2)}">${escapeHtml(app.name)}</h2>',
      '<p class="sh-about">${escapeHtml(app.about)}</p>',
      if (app.proof case final proof?)
        '<p class="sh-proof">${escapeHtml(proof)}</p>',
      '<p class="sh-go"><a class="sh-ghost" href="$path" aria-label="${escapeHtml(app.link)}">'
          '${escapeHtml(HomeCopy.chapterLink)}</a></p>',
    ].join('\n'),
    icon:
        '<a href="$path" data-step="$i" aria-label="${escapeHtml(app.show)}">'
        '<img src="${iconUrl(app.icon)}" width="72" height="72" alt="" decoding="async"></a>',
  );
}

/// One stop of the scroll over a first screen: the colour of the block, the screen on the phone, the
/// words beside it, and the icon that brings it there. All but the colours are trusted markup.
/// [light] says that the lower part of the screen is light, for the glass that lies on it.
typedef _Stop = ({
  String colour,
  bool light,
  String screen,
  String tale,
  String icon,
});

String _heroTitle(List<FitLine> lines, {double ems = heroEms}) {
  final style = ems == heroEms ? '' : ' style="--ems:$ems"';
  final spans = lines
      .map(
        (line) =>
            '<span style="${_fit(line.$2)}">${escapeHtml(line.$1)}</span>',
      )
      .join(' ');
  return '<h1 class="sh-lines"$style>$spans</h1>';
}

/// A first screen with one large phone. Its first picture is [first], and the scroll brings the
/// [stops] over it. Home and Services both start like this.
String _reel({
  required String title,
  required List<String> words,
  required String first,
  required String hint,
  required List<_Stop> stops,
  String cls = '',
  String style = '',
  String live = '',
}) {
  String ground(String colour) {
    final night = nights[colour]!;
    return '--ground:$colour;--ground-end:${lightEnd(colour)};'
        '--night:${night.ground};--dusk:${dusk(night)};--glow:${night.glow}';
  }

  String tone(String colour) => isDeep(colour) ? 'sh-deep' : 'sh-bright';
  return [
    '<section class="sh-open sh-block sh-first sh-bright sh-hero${cls.isEmpty ? '' : ' $cls'}"${style.isEmpty ? '' : ' style="$style"'}>',
    '<div class="sh-grounds" aria-hidden="true">',
    // The blue of the first picture. Its colours are the ones of the page (see _topVariables).
    '<i style="--i:0;--ground:var(--top);--ground-end:var(--top-end);'
        '--night:var(--top-night);--dusk:var(--top-dusk);--glow:var(--top-glow)"></i>',
    for (final (i, stop) in stops.indexed)
      '<i style="--i:${i + 1};${ground(stop.colour)}"></i>',
    '</div>',
    '<div class="sh-stage">',
    '<div class="sh-call">',
    title,
    ...words,
    '</div>',
    '<div class="sh-hold">',
    '<div class="sh-device">',
    '<div class="sh-screen">',
    '<div class="sh-scr" style="--i:0">$first</div>',
    for (final stop in stops) stop.screen,
    '</div>',
    if (live.isNotEmpty) live,
    '</div>',
    '<div class="sh-tray">',
    '<div class="sh-tales">',
    for (final (i, stop) in stops.indexed)
      '<div class="sh-tale ${tone(stop.colour)}" style="--i:${i + 1}" data-screen="${stop.light ? 'light' : 'deep'}">\n${stop.tale}\n</div>',
    '</div>',
    '<nav class="sh-dock" aria-label="${escapeHtml(hint)}">',
    '<p>${escapeHtml(hint)}</p>',
    '<p class="sh-dock-row">${stops.map((stop) => stop.icon).join(' ')}</p>',
    '</nav>',
    '</div>',
    '</div>',
    '</div>',
    '</section>',
  ].join('\n');
}

// ---------------------------------------------------------------------------------------------
// THE FIRST SCREEN OF SERVICES

/// The title and the names of the demos, each line with the letter width that fills it. The title is
/// set larger than the one of Home, because its lines are short. The names have the size of the names
/// on Home ([appEms]). test/web_shell_test.dart measures them.
const double demoEms = 4.55;
const List<FitLine> demoFit = <FitLine>[('Try what', 91.9), ('I build', 144.4)];

/// A demo of the live phone: its name in lib/showcase/studio_phone.dart (`DemoScene`), the project
/// whose colour it brings, its name in lines, and its icon in lines on a square of 24.
const Map<
  String,
  ({String scene, String colour, List<FitLine> name, String icon})
>
demos =
    <String, ({String scene, String colour, List<FitLine> name, String icon})>{
      'flutter-apps': (
        scene: 'build',
        colour: 'luminate',
        name: <FitLine>[('A new', 150), ('Flutter app', 84.8)],
        icon: '<rect x="6.5" y="2.800" width="11" height="18.400" rx="3"></rect><path d="M12 9v6M9 12h6"></path>',
      ),
      'migration': (
        scene: 'move',
        colour: 'wipray',
        name: <FitLine>[('Move React Native', 51.1), ('to Flutter', 97.1)],
        icon: '<path d="M4 8.500h15M15.200 4.700 19 8.500l-3.800 3.800M20 15.500H5M8.800 11.700 5 15.500l3.800 3.800"></path>',
      ),
      'playback': (
        scene: 'player',
        colour: 'we-preach',
        name: <FitLine>[('Video', 150), ('and audio', 98.5)],
        icon: '<path fill="currentColor" d="M8.200 5.400v13.200a.9.9 0 0 0 1.400.8l10-6.600a.9.9 0 0 0 0-1.600l-10-6.600a.9.9 0 0 0-1.400.8z"></path>',
      ),
      'payments': (
        scene: 'pay',
        colour: 'ncash',
        name: <FitLine>[('Payments and', 67.7), ('subscriptions', 67.1)],
        icon: '<rect x="3" y="5.300" width="18" height="13.400" rx="3.200"></rect><path d="M3 10h18M7 14.700h3.600"></path>',
      ),
      'release': (
        scene: 'release',
        colour: 'classic-tech',
        name: <FitLine>[('Store', 150), ('releases', 104)],
        icon: '<path d="M12 15.200V4M7.700 8.200 12 3.900l4.300 4.300M4.500 14.800v2.700a3 3 0 0 0 3 3h9a3 3 0 0 0 3-3v-2.700"></path>',
      ),
      'white-label': (
        scene: 'brands',
        colour: 'smartsikshya',
        name: <FitLine>[('One app,', 111.2), ('many brands', 72.4)],
        icon: '<path d="M12 3.200 20.800 8 12 12.800 3.200 8zM3.700 12.400 12 16.900l8.300-4.500M3.700 16.500 12 21l8.300-4.500"></path>',
      ),
    };

/// The first screen of Services: the phone with the six demos. The scroll brings their pictures over
/// it, and where the page stands still, the live one runs in `.sh-live` (web/demo.js).
String servicesReel() => _reel(
  cls: 'sh-demos',
  // Six stops, and more room for each to stand still in, because the visitor uses it there.
  style: '--part:.42;--move:.4;--steps:6.3',
  title: _heroTitle(demoFit, ems: demoEms),
  words: ['<p class="sh-lede">${escapeHtml(ServicesCopy.demoLede)}</p>'],
  first: _demoHome(),
  hint: ServicesCopy.demoHint,
  live: '<div class="sh-live" inert></div>',
  stops: [
    for (final (index, service) in services.indexed)
      _demoStop(index + 1, service),
  ],
);

_Stop _demoStop(int i, Service service) {
  final demo = demos[service.id]!;
  final name = HomeCopy.services[service.id]!.title;
  final lines = demo.name
      .map(
        (line) =>
            '<span style="${_fit(line.$2)}">${escapeHtml(line.$1)}</span>',
      )
      .join(' ');
  return (
    colour: projectGrounds[demo.colour]!,
    // Only the demo that pays has a deep one.
    light: demo.scene != 'pay',
    screen:
        '<div class="sh-scr" style="--i:$i"><picture>'
        '<source media="$_wideWindow" srcset="/shots/demo-${demo.scene}-full.webp">'
        '<img src="/shots/demo-${demo.scene}.webp" width="720" height="1564" alt="" '
        'decoding="async"></picture></div>',
    tale: [
      '<p class="sh-promise">${escapeHtml(ServicesCopy.demoTitle)}</p>',
      '<h2 class="sh-tale-name">$lines</h2>',
      '<p class="sh-about">${escapeHtml(ServicesCopy.short[service.id]!)}</p>',
      '<p class="sh-go"><a class="sh-ghost" href="$contactPath?type=${service.briefType}" '
          'aria-label="${escapeHtml('${ServicesCopy.start}, $name')}">'
          '${escapeHtml(ServicesCopy.start)}</a></p>',
    ].join('\n'),
    icon:
        '<a href="#${service.id}" data-step="$i" aria-label="${escapeHtml(ServicesCopy.openDemo(name))}">'
        '${_tile(service)}</a>',
  );
}

/// The same question as the wide layout in web/index.html and `wide` in web/site.js.
const String _wideWindow =
    '(min-width: 1024px) and (min-height: 560px) and (min-aspect-ratio: 11/10)';

String _tile(Service service) {
  final demo = demos[service.id]!;
  return '<i class="sh-tile" style="--tile:${brightColours[demo.colour]}">'
      '<svg viewBox="0 0 24 24" aria-hidden="true">${demo.icon}</svg></i>';
}

/// The phone before the first demo: its own home screen with the six of them. The dock has the same
/// links, so the Tab key and a screen reader skip these.
String _demoHome() => [
  '<svg class="sh-wall" viewBox="0 0 300 652" preserveAspectRatio="xMidYMax slice" aria-hidden="true">'
      '<circle cx="208" cy="372" r="64"></circle><circle cx="208" cy="372" r="40"></circle>'
      '<path d="M0 436c50-34 96-30 150-6s104 20 150-18v240H0z"></path>'
      '<path d="M0 492c60 26 110-26 170-20s90 34 130 12v168H0z"></path>'
      '<path d="M0 560c44-30 100-22 152 2s108 14 148-10v100H0z"></path></svg>',
  _statusBar,
  '<p class="sh-launch">',
  for (final (i, service) in services.indexed)
    '<a href="#${service.id}" data-step="${i + 1}" tabindex="-1" aria-hidden="true">'
        '${_tile(service)}<span>${escapeHtml(ServicesCopy.demoNames[service.id]!)}</span></a>',
  '</p>',
].join('\n');

/// Time, camera, signal and battery, at the top of a screen that is drawn here.
const String _statusBar =
    '<svg class="sh-status" viewBox="0 0 300 44" aria-hidden="true">'
    '<text x="32" y="32.5">9:41</text><circle cx="150" cy="27" r="9"></circle>'
    '<rect x="203" y="28.5" width="3.2" height="4.5" rx="1"></rect>'
    '<rect x="207.8" y="26" width="3.2" height="7" rx="1"></rect>'
    '<rect x="212.6" y="23.5" width="3.2" height="9.5" rx="1"></rect>'
    '<rect x="217.4" y="21" width="3.2" height="12" rx="1"></rect>'
    '<path class="sh-line" d="M231.3 27.9a5.2 5.2 0 0 1 7.4 0M228.4 25a9.4 9.4 0 0 1 13.2 0"></path>'
    '<circle cx="235" cy="31.6" r="1.6"></circle>'
    '<rect class="sh-line" x="250" y="21.5" width="20" height="11" rx="3.4"></rect>'
    '<rect x="252.2" y="23.7" width="15.6" height="6.6" rx="1.4"></rect>'
    '<rect x="271.6" y="25" width="1.8" height="4" rx="1"></rect></svg>';

/// A phone that rings, with Sajon calling. The first call of the headline. The same as `CallScreen` in
/// the app. Its two buttons repeat the links beside it, so the Tab key and a screen reader skip them.
String _callScreen() =>
    '<img class="sh-photo" src="/assets/assets/photo/cover.webp" width="968" height="1276" '
    'alt="${escapeHtml(HomeCopy.callLabel)}" fetchpriority="high">'
    '$_statusBar'
    '<div class="sh-caller"><strong>${escapeHtml(site.name)}</strong> <span>${escapeHtml(HomeCopy.callRole)}</span></div>'
    '<div class="sh-answer">'
    '<a href="/work/" tabindex="-1" aria-hidden="true"><i><svg viewBox="0 0 24 24">'
    '<rect x="3.4" y="3.4" width="7.4" height="7.4" rx="2.2"></rect><rect x="13.2" y="3.4" width="7.4" height="7.4" rx="2.2"></rect>'
    '<rect x="3.4" y="13.2" width="7.4" height="7.4" rx="2.2"></rect><rect x="13.2" y="13.2" width="7.4" height="7.4" rx="2.2"></rect>'
    '</svg></i><span>${escapeHtml(HomeCopy.callWork)}</span></a>'
    '<a href="$contactPath" tabindex="-1" aria-hidden="true"><i><svg viewBox="0 0 24 24">'
    '<path d="M6.6 3.2 9 3a1.6 1.6 0 0 1 1.6 1.1l.9 2.9a1.6 1.6 0 0 1-.5 1.7L9.6 9.9a11.6 11.6 0 0 0 4.5 4.5l1.2-1.4a1.6 1.6 0 0 1 1.7-.5l2.9.9A1.6 1.6 0 0 1 21 15l-.2 2.4a3 3 0 0 1-3.2 2.8C10.300 19.700 4.300 13.700 3.800 6.400a3 3 0 0 1 2.800-3.200z"></path>'
    '</svg></i><span>${escapeHtml(HomeCopy.callStart)}</span></a>'
    '</div>';

/// The phone of the first screen with real apps beside it, for About. All of them whole.
String aboutFan() {
  final shots = <(Project, String)>[
    for (final app in heroApps.take(4)) (projectBySlug(app.slug)!, app.screen),
  ];
  String side((Project, String) shot) =>
      '<span class="sh-phone">${_picture(shot.$2, shape: (800, 1738), sizes: '(min-width: 1024px) 260px, 44vw', alt: 'A screen of ${shot.$1.name}')}</span>';
  return [
    '<div class="sh-strip sh-fan">',
    side(shots[0]),
    side(shots[1]),
    '<div class="sh-device"><div class="sh-screen"><div class="sh-scr">${_callScreen()}</div></div></div>',
    side(shots[2]),
    side(shots[3]),
    '</div>',
  ].join('\n');
}
