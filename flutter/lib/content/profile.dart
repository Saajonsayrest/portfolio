// Every fact on the site, ported field by field from ../src/data/profile.ts.
// PURE DART: no Flutter import, so tool/*.dart can read it with `dart run`.
//
// Fact strings are VERBATIM. test/content_test.dart compares each one with profile.ts and fails
// on any difference. Change a fact in profile.ts first, then here, never the other way round.
// Fields marked "site only" (tags, briefType, proof, stack words) are new for this site.
import 'site.dart';

const List<String> summary = <String>[
  'Mobile engineer since 2022, Flutter first, with React Native and native Kotlin when a project needs them. Ten products across seventeen Google Play listings, one past 100,000 installs.',
  'I lead mobile delivery for US clients out of Kathmandu, inside a twenty person team, across a twelve hour gap. Client meetings and demos happen on video, in English.',
  'I own the parts teams usually outsource. A forked native video player, subscription billing and the release pipeline itself. Before that, a national internet provider, where a bad release once stopped the support line. That is where the release discipline comes from.',
];

class Experience {
  const Experience({
    required this.role,
    required this.company,
    required this.place,
    required this.period,
    required this.bullets,
    this.companyUrl,
  });

  final String role;
  final String company;
  final String? companyUrl;
  final String place;
  final String period;
  final List<String> bullets;
}

const List<Experience> experience = <Experience>[
  Experience(
    role: 'Software Engineer, Flutter',
    company: 'Webpoint Solutions',
    companyUrl: 'https://webpoint.io',
    place: 'Kathmandu, Nepal (US parent company)',
    period: 'Mar 2026 to present',
    bullets: <String>[
      'Leads mobile delivery for the media and social products built for US clients. Reviews the team’s mobile code.',
      'Owns the media playback layer two Flutter apps share, a forked native player plugin kept working on Android and iOS, Kotlin and ExoPlayer underneath. The hard part is not playing a file, it is adaptive HLS switching and playback state that survives a lifecycle change.',
      'Owns release engineering end to end, CI/CD and code signing through to store rollout. Crash monitoring catches a regression first.',
    ],
  ),
  Experience(
    role: 'Mobile App Developer',
    company: 'Classic Tech',
    companyUrl: 'https://classic.com.np',
    place: 'Kathmandu, Nepal',
    period: 'Nov 2023 to Feb 2026',
    bullets: <String>[
      'Sole mobile developer for the whole app portfolio of Nepal’s fifth largest internet provider. The regulator counts 280,000 fixed broadband connections.',
      'Built and maintained four apps past 110,000 installs on Google Play. Classic Tech (100,000+), Classic Engine (10,000+), Dealer Partner (1,000+) and Caro TV Nepal (1,000+).',
      'Emergency hotfixes and store compliance updates shipped inside the deadline they were given. None slipped.',
    ],
  ),
  Experience(
    role: 'Flutter Developer',
    company: 'Sulav Pay Pvt. Ltd.',
    place: 'Kathmandu, Nepal',
    period: 'Nov 2022 to Oct 2023',
    bullets: <String>[
      'Carried a year of features and fixes on NCash, a live consumer wallet, inside a Flutter team under a senior lead.',
      'Worked the paths money travels on. QR payments, the transaction flow, biometric login and home screen balance widgets. Most users had never held a banking app. A flow had to survive a wrong tap.',
    ],
  ),
  Experience(
    role: 'App Developer Intern',
    company: 'EKbana Solutions',
    companyUrl: 'https://ekbana.com',
    place: 'Lalitpur, Nepal',
    period: 'Aug 2022 to Nov 2022',
    bullets: <String>[
      'Built Flutter interface components under senior review.',
    ],
  ),
];

class ProjectLink {
  const ProjectLink(this.label, this.url);

  final String label;
  final String url;
}

class Project {
  const Project({
    required this.slug,
    required this.name,
    required this.headline,
    required this.context,
    required this.stack,
    required this.period,
    required this.bullets,
    required this.tags,
    required this.briefType,
    this.link,
    this.installs,
    this.status,
    this.featured = false,
    this.icon,
    this.color,
    this.screenshots = const <String>[],
    this.cover = const <String>[],
    this.posterShots = const <String>[],
    this.shotSize = (9, 16),
    this.posters = false,
  });

  final String slug;
  final String name;
  final String headline;
  final String context;
  final List<String> stack;
  final String period;
  final List<String> bullets;

  /// Site only. Lower case terms the Work filter matches, next to `stack`.
  final List<String> tags;

  /// Site only. The Contact brief type the case study's "Need something like this?" opens.
  final String briefType;
  final ProjectLink? link;
  final String? installs;
  final String? status;
  final bool featured;

  /// Asset path of the real launcher icon.
  final String? icon;

  /// The app's own primary colour, as 0xAARRGGBB, read from its theme file, not invented.
  final int? color;

  /// Asset paths of real screenshots, in the order of the case study. They come from the public
  /// store listings, except We Preach, which is not released: the client said yes to showing
  /// those (2026-12-10).
  final List<String> screenshots;

  /// Site only. The [screenshots] that lead the project card, the front phone first. Empty when
  /// they are simply the first ones.
  final List<String> cover;

  /// Site only. The poster cards of the Work page, the front one first: a title over a real screen.
  /// Empty when the [screenshots] are store posters already.
  final List<String> posterShots;

  /// Site only. Width and height in pixels of every picture in [screenshots], so a frame takes
  /// the exact shape of the picture and never shows it larger than its pixels allow.
  final (int, int) shotSize;

  /// Site only. The pictures are store posters that already hold a phone, so they get no second
  /// phone around them.
  final bool posters;

  String get path => '/work/$slug/';

  /// The pictures for a card or a tile, the best one first.
  List<String> get cardShots => cover.isEmpty ? screenshots : cover;

  /// This project with its titled poster cards in place of the bare screens, so its own page shows
  /// pictures the same way as the Work page. Itself where the screens are posters already.
  Project get boards => posters || posterShots.isEmpty
      ? this
      : Project(
          slug: slug,
          name: name,
          headline: headline,
          context: context,
          stack: stack,
          period: period,
          bullets: bullets,
          tags: tags,
          briefType: briefType,
          link: link,
          installs: installs,
          status: status,
          featured: featured,
          icon: icon,
          color: color,
          screenshots: posterShots,
          posterShots: posterShots,
          shotSize: (900, 1600),
          posters: true,
        );
}

const List<Project> projects = <Project>[
  Project(
    slug: 'wipray',
    name: 'WiPray',
    headline: 'Faith social and media platform',
    context: 'Advent Hub, US client through Webpoint Solutions',
    stack: <String>[
      'Flutter',
      'Kotlin and ExoPlayer',
      'StoreKit',
      'Play Billing',
    ],
    period: '2026',
    featured: true,
    installs: '1,000+',
    icon: 'assets/icons/wipray.png',
    color: 0xFF00988A,
    // From the App Store on 2026-12-26. The pictures on Google Play show the older app, before the
    // move to Flutter, and the prayer wall shows real people, so neither is used.
    screenshots: <String>[
      'assets/screenshots/wipray/home.webp',
      'assets/screenshots/wipray/explore.webp',
    ],
    posterShots: <String>[
      'assets/posters/wipray-home.webp',
      'assets/posters/wipray-explore.webp',
    ],
    shotSize: (1080, 2346),
    link: ProjectLink(
      'Google Play',
      'https://play.google.com/store/apps/details?id=com.wipray.mobile',
    ),
    bullets: <String>[
      'Ported a live React Native product to Flutter without pausing the feature roadmap. Every media type the client publishes runs through one feed, with a prayer and praise wall beside it.',
      'Built the in-app subscription layer, StoreKit on iOS and Play Billing on Android. Entitlement is account bound and checked server side, so a paid user keeps access on a new device.',
      'Posted content is screened against the client’s guidelines before it reaches the feed.',
    ],
    tags: <String>['flutter', 'media', 'payments'],
    briefType: 'migration',
  ),
  Project(
    slug: 'we-preach',
    name: 'We Preach',
    headline: 'Media streaming platform',
    context: 'US client through Webpoint Solutions',
    stack: <String>[
      'Flutter',
      'Kotlin and ExoPlayer',
      'Platform channels',
      'HLS',
    ],
    period: '2026',
    status: 'In development, not released yet',
    featured: true,
    icon: 'assets/icons/we-preach.png',
    color: 0xFFEE264F,
    screenshots: <String>[
      'assets/screenshots/we-preach/home.webp',
      'assets/screenshots/we-preach/topics.webp',
    ],
    posterShots: <String>[
      'assets/posters/we-preach-home.webp',
      'assets/posters/we-preach-topics.webp',
    ],
    shotSize: (472, 1024),
    bullets: <String>[
      'Flutter from scratch rather than a port. Scoped and designed before a line was written. Christian media for a worldwide audience, and the whole product turns on playback.',
      'Background and Picture-in-Picture playback on both platforms. Quality follows the connection, and on a weak network the player drops from video to audio rather than sit and buffer.',
      'Uploads resume in the background and survive the app being killed. Over 40 unit and widget test files, with integration suites over playback, upload and the realtime feed.',
    ],
    tags: <String>['flutter', 'media'],
    briefType: 'media',
  ),
  Project(
    slug: 'classic-tech',
    name: 'Classic Tech app portfolio',
    headline: 'Four apps for a national internet provider',
    context: 'Classic Tech, Nepal’s fifth largest ISP',
    stack: <String>[
      'Kotlin',
      'Flutter',
      'Bloc',
      'Riverpod',
      'Android on TV boxes',
    ],
    period: '2023 to 2026',
    featured: true,
    installs: '110,000+ across four listings',
    icon: 'assets/icons/classic-tech.png',
    color: 0xFF13753D,
    // The first three stand beside the three bullets of the case study, each one the app that the
    // bullet is about. Taken from the store listings on 2026-12-10. The name of a person is
    // painted out of the customer app.
    screenshots: <String>[
      'assets/screenshots/classic-tech/customer-home.webp',
      'assets/screenshots/classic-tech/caro-tv-player.webp',
      'assets/screenshots/classic-tech/classic-engine-ticket.webp',
      'assets/screenshots/classic-tech/caro-tv-home.webp',
    ],
    cover: <String>[
      'assets/screenshots/classic-tech/caro-tv-home.webp',
      'assets/screenshots/classic-tech/customer-home.webp',
    ],
    posterShots: <String>[
      'assets/posters/classic-customer.webp',
      'assets/posters/classic-carotv.webp',
      'assets/posters/classic-engine-customer.webp',
    ],
    shotSize: (800, 1731),
    link: ProjectLink(
      'Classic Tech on Google Play',
      'https://play.google.com/store/apps/details?id=com.classic.np.app',
    ),
    bullets: <String>[
      'One native Kotlin customer app covering bill payment, router settings, IPTV controls, a complaints channel and referrals. Split it across two internet brands with build flavours, so each ships as its own signed app rather than a forked copy.',
      'Built Caro TV, the Flutter mobile app for the company’s live channels, and a second Flutter app inside the set-top box, which answers to a remote and to touch. Tested on real boxes.',
      'Moved Classic Engine, the staff app, from React Native to Flutter as sole developer. Dealer Partner feeds sales leads in and pays out converted referrals, each with the customer’s house on Google Maps.',
    ],
    tags: <String>['kotlin', 'flutter'],
    briefType: 'release',
  ),
  Project(
    slug: 'smartsikshya',
    name: 'SmartSikshya',
    headline: 'Multi-tenant school platform',
    context: 'Independent work, paid, live in schools today',
    stack: <String>['Flutter', 'Riverpod', 'WebSockets'],
    period: '2025 to 2026',
    featured: true,
    icon: 'assets/icons/smartsikshya.png',
    color: 0xFF355C0D,
    // From Google Play on 2026-12-26. All seven listings have the same seven posters. The ones
    // with names of teachers or pupils, or with children in the picture, are left out. The home
    // screen comes first: it is cut from a poster, with the names on it covered.
    screenshots: <String>[
      'assets/screenshots/smartsikshya/home.webp',
      'assets/screenshots/smartsikshya/tasks.webp',
      'assets/screenshots/smartsikshya/exam-result.webp',
    ],
    posterShots: <String>[
      'assets/screenshots/smartsikshya/home.webp',
      'assets/screenshots/smartsikshya/tasks.webp',
      'assets/screenshots/smartsikshya/exam-result.webp',
    ],
    shotSize: (900, 1600),
    posters: true,
    link: ProjectLink(
      'Seven listings on Google Play',
      'https://play.google.com/store/apps/developer?id=SmartSoft+Network',
    ),
    bullets: <String>[
      'Five roles from one codebase. Parent, student, teacher, school admin and a cross-school super admin, which is the multi-tenant control plane.',
      'Live GPS vehicle tracking over WebSockets and role-based access control.',
      'Automated the white-label flavour scripts, so a new school brand becomes a signed, store-ready build with nobody editing the project by hand. Six school brands ship from that one codebase as their own listings, seven with the SmartSikshya base app beside them.',
    ],
    tags: <String>['flutter'],
    briefType: 'new-app',
  ),
  Project(
    slug: 'luminate',
    name: 'Luminate',
    headline: 'Audiobooks, podcasts and listening plans',
    context: 'Faith audio app, through Webpoint Solutions',
    stack: <String>[
      'React Native',
      'TypeScript',
      'Background audio',
      'Offline caching',
    ],
    period: '2026',
    installs: '1,000+',
    icon: 'assets/icons/luminate.png',
    color: 0xFFAB95F5,
    // From the App Store on 2026-12-26.
    screenshots: <String>[
      'assets/screenshots/luminate/discover.webp',
      'assets/screenshots/luminate/offline.webp',
      'assets/screenshots/luminate/plan.webp',
    ],
    shotSize: (1080, 1920),
    posters: true,
    link: ProjectLink(
      'Luminate on Google Play',
      'https://play.google.com/store/apps/details?id=com.luminate',
    ),
    bullets: <String>[
      'Carried the feature work on a live React Native app of roughly 70 screens. Books, stories, podcasts and listening plans.',
      'Background playback with the screen locked. Offline caching and push notifications.',
    ],
    tags: <String>['react-native', 'media'],
    briefType: 'media',
  ),
  Project(
    slug: 'jeewit-bachan',
    name: 'Jeewit Bachan',
    headline: 'Bible lessons, books and videos in Nepali',
    context: 'Devotional app, through Webpoint Solutions',
    stack: <String>[
      'React Native',
      'TypeScript',
      'Background audio',
      'Push notifications',
    ],
    period: '2026',
    installs: '1,000+',
    icon: 'assets/icons/jeewit-bachan.png',
    color: 0xFF1CA3D3,
    // From the App Store on 2026-12-26.
    screenshots: <String>[
      'assets/screenshots/jeewit-bachan/home.webp',
      'assets/screenshots/jeewit-bachan/chapter.webp',
      'assets/screenshots/jeewit-bachan/library.webp',
    ],
    posterShots: <String>[
      'assets/posters/jeewit-home.webp',
      'assets/posters/jeewit-chapter.webp',
      'assets/posters/jeewit-library.webp',
    ],
    shotSize: (1080, 1920),
    posters: true,
    link: ProjectLink(
      'Jeewit Bachan on Google Play',
      'https://play.google.com/store/apps/details?id=com.jeewit.bachan',
    ),
    bullets: <String>[
      'Carried the feature work on a live React Native app of roughly 70 screens, for people who read and listen in Nepali.',
      'Audio that keeps playing with the screen locked, and push notifications.',
    ],
    tags: <String>['react-native', 'media'],
    briefType: 'media',
  ),
  Project(
    slug: 'ncash',
    name: 'NCash',
    headline: 'Digital wallet and payments',
    context: 'Sulav Pay, consumer fintech, Nepal',
    stack: <String>['Flutter', 'Riverpod', 'LocalAuth', 'AES'],
    period: '2022 to 2023',
    installs: '5,000+',
    icon: 'assets/icons/ncash.png',
    color: 0xFF102340,
    // From the N-Cash Wallet (Nepal) store listing on 2026-12-26. The leftover of a person's name
    // beside the logo is painted over.
    screenshots: <String>[
      'assets/screenshots/ncash/home.webp',
      'assets/screenshots/ncash/transaction.webp',
      'assets/screenshots/ncash/scan.webp',
    ],
    shotSize: (1080, 1920),
    posters: true,
    link: ProjectLink(
      'NCash on Google Play',
      'https://play.google.com/store/apps/details?id=np.com.ncash',
    ),
    bullets: <String>[
      'A year of new features and fixes on a live wallet. QR payments and the transaction flow, for a market where most users had never held a banking app before.',
      'AES encrypted payloads over a typed Retrofit layer, credentials held behind device authentication. Build configuration and asset work brought the app size down far enough to run on cheap hardware.',
    ],
    tags: <String>['flutter', 'payments'],
    briefType: 'payments',
  ),
];

/// Family Home has a block on the Work page and no page of its own yet, so it is not in [projects].
/// Only what its public store listing says, read on 2026-12-30. A page of its own needs the client's
/// yes and Sajon's words on what they did.
const Project familyHome = Project(
  slug: 'family-home',
  name: 'FHCB Affiliate POS',
  headline: 'Book orders for affiliates',
  context: 'Family Home Christian Books',
  stack: <String>['Flutter'],
  period: '2026',
  icon: 'assets/icons/fhcb-affiliate-pos.png',
  color: 0xFF2449B8,
  screenshots: <String>[
    'assets/screenshots/family-home/order.webp',
    'assets/screenshots/family-home/orders.webp',
    'assets/screenshots/family-home/items.webp',
  ],
  posterShots: <String>[
    'assets/posters/family-order.webp',
    'assets/posters/family-orders.webp',
    'assets/posters/family-items.webp',
  ],
  shotSize: (1080, 1920),
  posters: true,
  link: ProjectLink(
    'FHCB Affiliate POS on Google Play',
    'https://play.google.com/store/apps/details?id=com.familyhome.mobile',
  ),
  bullets: <String>[],
  tags: <String>['flutter'],
  briefType: 'new-app',
);

/// The Work page shows each Classic Tech product on a block of its own. Classic Tech and NNET are
/// two flavours of one native Kotlin app and share one. The other three are separate Flutter apps
/// (Sajon, 2026-12-30). The case study of the job still shows all of them together.
const List<Project> classicBlocks = <Project>[
  Project(
    slug: 'classic-tech',
    name: 'Classic Tech',
    headline: 'Customer app of a national internet provider',
    context: 'Classic Tech, Nepal’s fifth largest ISP',
    stack: <String>['Kotlin'],
    period: '2023 to 2026',
    icon: 'assets/icons/classic-tech.png',
    color: 0xFF13753D,
    screenshots: <String>['assets/screenshots/classic-tech/customer-home.webp'],
    posterShots: <String>[
      'assets/posters/classic-customer.webp',
      'assets/posters/classic-payment.webp',
    ],
    shotSize: (800, 1731),
    bullets: <String>[],
    tags: <String>['kotlin'],
    briefType: 'release',
  ),
  Project(
    slug: 'classic-engine',
    name: 'Classic Engine',
    headline: 'Staff app of a national internet provider',
    context: 'Classic Tech',
    stack: <String>['Flutter'],
    period: '2023 to 2026',
    icon: 'assets/icons/classic-engine.png',
    color: 0xFF23402F,
    screenshots: <String>[
      'assets/screenshots/classic-tech/classic-engine-ticket.webp',
    ],
    posterShots: <String>[
      'assets/posters/classic-engine-customer.webp',
      'assets/posters/classic-engine-close.webp',
    ],
    shotSize: (800, 1731),
    bullets: <String>[],
    tags: <String>['flutter'],
    briefType: 'release',
  ),
  Project(
    slug: 'caro-tv-nepal',
    name: 'Caro TV',
    headline: 'Live TV on phones and set-top boxes',
    context: 'Classic Tech',
    stack: <String>['Flutter'],
    period: '2023 to 2026',
    icon: 'assets/icons/caro-tv.png',
    color: 0xFF17552C,
    screenshots: <String>['assets/screenshots/classic-tech/caro-tv-home.webp'],
    posterShots: <String>[
      'assets/posters/classic-carotv.webp',
      'assets/posters/classic-player.webp',
    ],
    shotSize: (800, 1731),
    bullets: <String>[],
    tags: <String>['flutter'],
    briefType: 'release',
  ),
  Project(
    slug: 'dealer-partner',
    name: 'Dealer Partner',
    headline: 'Referral and commission app',
    context: 'Classic Tech',
    stack: <String>['Flutter'],
    period: '2023 to 2026',
    icon: 'assets/icons/dealer-partner.png',
    color: 0xFF1C6E46,
    screenshots: <String>['assets/posters/classic-dealer-home.webp'],
    posterShots: <String>[
      'assets/posters/classic-dealer-home.webp',
      'assets/posters/classic-dealer-rewards.webp',
    ],
    shotSize: (800, 1731),
    bullets: <String>[],
    tags: <String>['flutter'],
    briefType: 'release',
  ),
];

/// The apps whose icons stand on a block of the Work page.
List<PlayListing> blockListings(Project project) => <PlayListing>[
  for (final listing in playListings)
    if (switch (project.slug) {
      'classic-tech' => listing.id == 'classic-tech' || listing.id == 'nnet',
      'classic-engine' ||
      'caro-tv-nepal' ||
      'dealer-partner' => listing.id == project.slug,
      _ => listing.project == project.slug,
    })
      listing,
];

/// One school's listing of SmartSikshya on Google Play.
class SchoolApp {
  const SchoolApp(this.name, this.package, this.icon);

  final String name;
  final String package;
  final String icon;

  String get url => 'https://play.google.com/store/apps/details?id=$package';
}

/// The seven listings, by their names on Google Play, read on 2026-12-30. The first is the shared
/// app, which many schools use. The other six carry the school's own name.
const List<SchoolApp> schoolApps = <SchoolApp>[
  SchoolApp(
    'SmartSikshya',
    'com.smartsikshyav2.app',
    'assets/icons/school-smartsikshya.webp',
  ),
  SchoolApp(
    'Dibya Deep Jyoti Kinderworld',
    'com.smartsoft.smartsikshya.dibya_deep_jyoti',
    'assets/icons/school-dibyadeep.webp',
  ),
  SchoolApp(
    'Genius English School',
    'com.smartsoft.smartsikshya.genius_english_school',
    'assets/icons/school-geniusenglish.webp',
  ),
  SchoolApp(
    'Kanchan Secondary Eng. School',
    'com.smartsoft.smartsikshya.kanchan',
    'assets/icons/school-kanchan.webp',
  ),
  SchoolApp(
    'Mount Everest School',
    'com.smartsoft.smartsikshya.mount_everest',
    'assets/icons/school-mteverest.webp',
  ),
  SchoolApp(
    'Vidhyananda Public School',
    'com.smartsoft.smartsikshya.vidhyananda_public_school',
    'assets/icons/school-vidhyananda.webp',
  ),
  SchoolApp(
    'Vidhyodaya Eng. Sec. School',
    'com.smartsoft.smartsikshya.vidhyodaya_school',
    'assets/icons/school-vidhyodaya.webp',
  ),
];

/// Where the block of [project] leads: its own page, or its store page when it has none.
String blockHref(Project project) => switch (project.slug) {
  'family-home' => '/apps/fhcb-affiliate-pos/',
  'classic-engine' ||
  'caro-tv-nepal' ||
  'dealer-partner' => '/apps/${project.slug}/',
  _ => project.path,
};

/// The project with this slug, or null.
Project? projectBySlug(String slug) {
  for (final project in projects) {
    if (project.slug == slug) {
      return project;
    }
  }
  return null;
}

/// The projects shown on Home, in order.
List<Project> get featuredProjects =>
    projects.where((project) => project.featured).toList();

/// The store pages that belong to [project], in the order of [playListings].
List<PlayListing> listingsOf(Project project) => <PlayListing>[
  for (final listing in playListings)
    if (listing.project == project.slug) listing,
];

class PlayListing {
  const PlayListing({
    required this.name,
    required this.installs,
    required this.url,
    required this.note,
    required this.icon,
    required this.project,
    this.appStore,
  });

  /// Site only. Its page on the App Store, found with Apple's search on 2026-12-30.
  final String? appStore;

  /// Site only. The screen of this app, with the ways to its stores.
  String get path => '/apps/$id/';
  String get id => name.toLowerCase().replaceAll(' ', '-');

  /// Site only. The slug of the project it belongs to.
  final String project;

  final String name;
  final String installs;
  final String url;
  final String note;
  final String icon;
}

const List<PlayListing> playListings = <PlayListing>[
  PlayListing(
    name: 'Classic Tech',
    installs: '100,000+',
    url: 'https://play.google.com/store/apps/details?id=com.classic.np.app',
    note: 'Customer support app, native Kotlin',
    icon: 'assets/icons/classic-tech.png',
    project: 'classic-tech',
  ),
  // The same customer app built for the second internet brand. Read on Google Play on 2026-12-30.
  PlayListing(
    name: 'NNET',
    installs: '50+',
    url: 'https://play.google.com/store/apps/details?id=com.nnet.np.app',
    note: 'The customer app as a second internet brand, native Kotlin',
    icon: 'assets/icons/nnet.png',
    project: 'classic-tech',
  ),
  PlayListing(
    name: 'Classic Engine',
    installs: '10,000+',
    url: 'https://play.google.com/store/apps/details?id=com.classic.np.engine',
    note: 'Staff app, Flutter, migrated from React Native',
    icon: 'assets/icons/classic-engine.png',
    project: 'classic-tech',
  ),
  // NCash, Luminate and FHCB Affiliate POS are not in the CV. Read on Google Play on 2026-12-30.
  PlayListing(
    name: 'NCash',
    installs: '5,000+',
    url: 'https://play.google.com/store/apps/details?id=np.com.ncash',
    note: 'Digital wallet, Flutter',
    icon: 'assets/icons/ncash.png',
    project: 'ncash',
  ),
  PlayListing(
    name: 'Luminate',
    installs: '1,000+',
    url: 'https://play.google.com/store/apps/details?id=com.luminate',
    note: 'Audiobooks and podcasts, React Native',
    icon: 'assets/icons/luminate.png',
    project: 'luminate',
    appStore: 'https://apps.apple.com/us/app/luminate-world/id6444903225',
  ),
  PlayListing(
    name: 'Caro TV Nepal',
    installs: '1,000+',
    url: 'https://play.google.com/store/apps/details?id=com.classic.np.app.carotv',
    note: 'Live TV, Flutter',
    icon: 'assets/icons/caro-tv.png',
    project: 'classic-tech',
    appStore: 'https://apps.apple.com/us/app/caro-tv-nepal/id6775728087',
  ),
  PlayListing(
    name: 'Dealer Partner',
    installs: '1,000+',
    url: 'https://play.google.com/store/apps/details?id=com.classic.partner.np.app',
    note: 'Referral and commission app, Flutter',
    icon: 'assets/icons/dealer-partner.png',
    project: 'classic-tech',
    appStore: 'https://apps.apple.com/us/app/dealer-partner/id6451312686',
  ),
  PlayListing(
    name: 'WiPray',
    installs: '1,000+',
    url: 'https://play.google.com/store/apps/details?id=com.wipray.mobile',
    note: 'Faith social platform, Flutter',
    icon: 'assets/icons/wipray.png',
    project: 'wipray',
    appStore: 'https://apps.apple.com/us/app/wipray/id6751246750',
  ),
  PlayListing(
    name: 'Jeewit Bachan',
    installs: '1,000+',
    url: 'https://play.google.com/store/apps/details?id=com.jeewit.bachan',
    note: 'Devotional audiobooks, React Native',
    icon: 'assets/icons/jeewit-bachan.png',
    project: 'jeewit-bachan',
    appStore: 'https://apps.apple.com/us/app/jeewit-bachan/id1535324959',
  ),
  PlayListing(
    name: 'SmartSikshya',
    installs: 'seven listings',
    url: 'https://play.google.com/store/apps/developer?id=SmartSoft+Network',
    note: 'School platform, six school brands plus the base app, Flutter',
    icon: 'assets/icons/smartsikshya.png',
    project: 'smartsikshya',
  ),
  PlayListing(
    name: 'FHCB Affiliate POS',
    // The store still says "1+", so no number yet.
    installs: 'new in 2026',
    url: 'https://play.google.com/store/apps/details?id=com.familyhome.mobile',
    note: 'Book orders for affiliates, Flutter',
    icon: 'assets/icons/fhcb-affiliate-pos.png',
    // No page of its own yet.
    project: 'family-home',
  ),
];

class Service {
  const Service({
    required this.id,
    required this.title,
    required this.body,
    required this.briefType,
    required this.proof,
    required this.apps,
    required this.stack,
  });

  /// Site only.
  final String id;
  final String title;
  final String body;

  /// Site only. The Contact brief type this service starts.
  final String briefType;

  /// Site only. Slugs of the projects where the work was done, in the order they are shown.
  final List<String> proof;

  /// Site only. Every app where the work was done, as `PlayListing.id`, or the slug of a project
  /// that is not in a store yet.
  final List<String> apps;

  /// Site only. Words that already appear in this service's text or in `skills`.
  final List<String> stack;
}

const List<Service> services = <Service>[
  Service(
    id: 'flutter-apps',
    title: 'Flutter apps, iOS and Android from one codebase',
    body: 'From a scoped brief to two store listings. Riverpod or Bloc, clean architecture, tested. Ten products I worked on are public on Google Play, seventeen listings in all.',
    briefType: 'new-app',
    proof: <String>['smartsikshya', 'we-preach'],
    apps: <String>[
      'smartsikshya',
      'we-preach',
      'wipray',
      'ncash',
      'classic-engine',
      'caro-tv-nepal',
      'dealer-partner',
      'fhcb-affiliate-pos',
    ],
    stack: <String>['Flutter', 'Riverpod', 'Bloc', 'Clean architecture'],
  ),
  Service(
    id: 'migration',
    title: 'React Native to Flutter migration',
    body: 'Two full migrations shipped, one of them alone, on live apps with no quiet release window. Feature by feature, never a big-bang switch.',
    briefType: 'migration',
    proof: <String>['wipray', 'classic-tech'],
    apps: <String>['wipray', 'classic-engine'],
    stack: <String>['React Native', 'Flutter'],
  ),
  Service(
    id: 'playback',
    title: 'Video and audio playback',
    body: 'Native player modules behind Flutter platform channels. Adaptive HLS, background audio, Picture-in-Picture, media session controls, playback state that survives a lifecycle change.',
    briefType: 'media',
    proof: <String>['we-preach', 'wipray'],
    apps: <String>[
      'we-preach',
      'wipray',
      'caro-tv-nepal',
      'luminate',
      'jeewit-bachan',
    ],
    stack: <String>[
      'Kotlin',
      'ExoPlayer',
      'HLS',
      'Picture-in-Picture',
      'Platform channels',
    ],
  ),
  Service(
    id: 'payments',
    title: 'Subscriptions and payments',
    body: 'StoreKit and Play Billing with account bound entitlement checked server side. QR payments and wallet flows built for users who had never held a banking app.',
    briefType: 'payments',
    proof: <String>['wipray', 'ncash'],
    apps: <String>['wipray', 'ncash', 'classic-tech'],
    stack: <String>['StoreKit', 'Play Billing', 'QR payments'],
  ),
  Service(
    id: 'release',
    title: 'Release engineering',
    body: 'GitHub Actions, Fastlane, code signing, TestFlight and Play Console, staged rollouts, Crashlytics. The pipeline is owned, not borrowed.',
    briefType: 'release',
    // Two, so the block of the Services page still fits a phone.
    proof: <String>['classic-tech', 'smartsikshya'],
    apps: <String>[
      'classic-tech',
      'nnet',
      'classic-engine',
      'caro-tv-nepal',
      'dealer-partner',
      'smartsikshya',
      'wipray',
      'luminate',
      'jeewit-bachan',
      'fhcb-affiliate-pos',
    ],
    stack: <String>[
      'GitHub Actions',
      'Fastlane',
      'TestFlight',
      'Play Console',
      'Crashlytics',
    ],
  ),
  Service(
    id: 'white-label',
    title: 'White-label and multi-brand builds',
    body: 'One codebase, many signed apps. Six school brands and two ISP brands ship this way today, with a script instead of a hand edit per brand.',
    briefType: 'new-app',
    proof: <String>['smartsikshya', 'classic-tech'],
    apps: <String>['smartsikshya', 'classic-tech', 'nnet'],
    stack: <String>['Build flavours', 'Flutter', 'Kotlin'],
  ),
];

class Skill {
  const Skill(this.area, this.items);

  final String area;
  final String items;
}

const List<Skill> skills = <Skill>[
  Skill(
    'Cross-platform',
    'Flutter (primary), iOS and Android from one codebase, Android TV with D-pad and touch, Riverpod, Bloc, Clean Architecture, MVVM',
  ),
  Skill(
    'React Native',
    'Feature work in live codebases of roughly 70 screens, plus two full migrations to Flutter',
  ),
  Skill('Languages', 'Dart, Kotlin, TypeScript, JavaScript, Python'),
  Skill(
    'Native and media',
    'Kotlin and ExoPlayer on Android, Flutter platform channels, HLS, Picture-in-Picture, background audio, media session and notification controls',
  ),
  Skill(
    'Networking and data',
    'REST, Dio, Retrofit, Firebase (Auth, Firestore), OAuth, JWT, OTP, SQLite, offline-first sync',
  ),
  Skill(
    'Monetisation',
    'StoreKit, Play Billing, in-app subscriptions, QR payments, digital wallets',
  ),
  Skill(
    'Release and quality',
    'GitHub Actions, Fastlane, TestFlight, Play Console, Crashlytics, code signing, staged rollouts, unit, widget and integration testing, app-size tuning',
  ),
];

class Education {
  const Education({
    required this.degree,
    required this.school,
    required this.schoolUrl,
    required this.university,
    required this.universityUrl,
    required this.place,
    required this.period,
    required this.note,
  });

  final String degree;
  final String school;
  final String schoolUrl;
  final String university;
  final String universityUrl;
  final String place;
  final String period;
  final String note;
}

const Education education = Education(
  degree: 'Bachelor of Engineering, Computer Engineering',
  school: 'Kantipur Engineering College',
  schoolUrl: 'https://kec.edu.np',
  university: 'Tribhuvan University',
  universityUrl: 'https://tu.edu.np',
  place: 'Lalitpur, Nepal',
  period: '2017 to 2022',
  note: 'Tribhuvan University First Division. Final year project RAGE, supervised by Prof. Dr. Subarna Shakya, IOE Pulchowk Campus.',
);

class ResearchProject {
  const ResearchProject({
    required this.name,
    required this.context,
    required this.stack,
    required this.bullets,
    required this.supervisor,
  });

  final String name;
  final String context;
  final List<String> stack;
  final List<String> bullets;
  final String supervisor;
}

class Research {
  const Research({
    required this.interests,
    required this.project,
    required this.english,
  });

  final List<String> interests;
  final ResearchProject project;
  final String english;
}

const Research research = Research(
  interests: <String>[
    'Whether code produced by a language model respects the lifecycle and threading contracts of the platform it runs on. A clean compile does not prove it. Neither does a passing test, because the test rarely puts the code in the state where the contract matters. Four years of writing that code by hand is where the question came from, and it is the direction I want for graduate work.',
    'Low latency audio and video playback on hardware with no performance headroom to spare.',
    'Offline first synchronisation, where the device rather than a server is the unit of correctness, which turns conflict resolution into the hard part.',
  ],
  project: ResearchProject(
    name: 'RAGE, real time age, gender and emotion detection',
    context: 'BE final year project, team of four, 2021 to 2022',
    stack: <String>['Python', 'TensorFlow', 'MTCNN', 'OpenCV'],
    bullets: <String>[
      'MTCNN aligns the face first. Three CNN heads then read the same cropped frame in parallel, so one webcam stream returns all three predictions at once. Alignment is what makes it work. It holds the predictions steady under poor light and a tilted head.',
      'Validation accuracy 79.0% on emotion (FER-2013, 16,175 images), 94.4% on gender (2,307 images), 62.9% on age (23,708 images). Live inference ran at roughly 4 to 5 frames per second on a laptop webcam.',
      'The report states its own limits. Age predictions pull toward the peak of the training distribution, the gender model skews male because the dataset does, and accuracy was capped by dataset size and camera quality.',
    ],
    supervisor:
        'Prof. Dr. Subarna Shakya, IOE Pulchowk Campus, Tribhuvan University',
  ),
  english: 'IELTS Academic, overall 7.0, CEFR C1.',
);

class Language {
  const Language(this.name, this.level);

  final String name;
  final String level;
}

const List<Language> languages = <Language>[
  Language('Nepali', 'Native'),
  Language('English', 'C1, IELTS 7.0'),
  Language('Hindi', 'Proficient'),
  Language('German', 'Basic'),
];

/// Every visible string of the profile data and of `site`, for tests and the copy export.
/// URLs, asset paths and colours are left out on purpose.
Iterable<String> allProfileStrings() sync* {
  yield site.name;
  yield site.title;
  yield site.tagline;
  yield site.description;
  yield site.email;
  yield site.whatsappNumber;
  yield site.location;
  yield* summary;
  for (final role in experience) {
    yield role.role;
    yield role.company;
    yield role.place;
    yield role.period;
    yield* role.bullets;
  }
  for (final project in projects) {
    yield project.name;
    yield project.headline;
    yield project.context;
    yield* project.stack;
    yield project.period;
    yield* project.bullets;
    final installs = project.installs;
    final status = project.status;
    final link = project.link;
    if (installs != null) {
      yield installs;
    }
    if (status != null) {
      yield status;
    }
    if (link != null) {
      yield link.label;
    }
  }
  for (final listing in playListings) {
    yield listing.name;
    yield listing.installs;
    yield listing.note;
  }
  for (final service in services) {
    yield service.title;
    yield service.body;
    yield* service.stack;
  }
  for (final skill in skills) {
    yield skill.area;
    yield skill.items;
  }
  yield education.degree;
  yield education.school;
  yield education.university;
  yield education.place;
  yield education.period;
  yield education.note;
  yield* research.interests;
  yield research.project.name;
  yield research.project.context;
  yield* research.project.stack;
  yield* research.project.bullets;
  yield research.project.supervisor;
  yield research.english;
  for (final language in languages) {
    yield language.name;
    yield language.level;
  }
}
