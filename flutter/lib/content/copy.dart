// Every sentence the site says that is not a verbatim fact from profile.dart.
// PURE DART: no Flutter import. Voice rules are in plan/05-copy.md and run in test/content_test.dart.
//
// First person "I". Talk to the client as "you" on Home, Services and Contact. Facts only from
// profile.dart. A section whose facts are missing stays hidden: `process`, `faq` and `replyTime`
// are empty until Sajon answers plan/07-questions.md.
import 'profile.dart';

class QaItem {
  const QaItem(this.question, this.answer);

  final String question;
  final String answer;
}

class ProcessStep {
  const ProcessStep(this.title, this.body);

  final String title;
  final String body;
}

/// The words on a Home project card. Shorter than the facts in profile.dart, and every claim in
/// them is one of those facts. Site only.
class CardCopy {
  const CardCopy({required this.name, required this.line, required this.fact});

  final String name;
  final String line;

  /// The tag: installs, listings or the status of an app that is not out yet.
  final String fact;
}

/// One service row on Home: a short title and two or three plain sentences. The full text is
/// on the Services page. Site only.
class ServiceCopy {
  const ServiceCopy(this.title, this.body);

  final String title;
  final String body;
}

/// One app a visitor can put on the phone in the hero. The name and the fact are the ones on its
/// project card, the screen is a real screenshot. Site only.
class HeroApp {
  const HeroApp(this.slug, this.screen, {this.lead, this.light = false});

  final String slug;

  /// Asset path of the screen on the phone, and whether its lower part is light.
  final String screen;
  final bool light;

  /// Words before the fact, when the fact alone would say too much about the one app shown.
  final String? lead;

  /// Only a project with a block of its own on Home has one.
  CardCopy? get _card => HomeCopy.cards[slug];
  Project get _project =>
      slug == familyHome.slug ? familyHome : projectBySlug(slug)!;

  /// Where a tap leads, and the words of the button for it.
  String get href => blockHref(_project);
  String get linkWords =>
      slug == familyHome.slug ? HomeCopy.appLink : HomeCopy.chapterLink;

  String get name => _card?.name ?? _project.name;

  // An app without an install count says what it is.
  String get _fact {
    final installs = _project.installs;
    return _card?.fact ??
        (installs == null ? _project.headline : '$installs installs');
  }

  String get fact => lead == null ? _fact : '$lead, $_fact';

  String get icon => _project.icon!;

  /// What the app is, in a few words. It stands under the name on the first screen.
  String get about => _project.headline;

  /// The line under [about]. Null when it would only say the same again.
  String? get proof => _fact == about ? null : _fact;

  /// Read out for the icon that brings the app onto the phone, and for the way to its story.
  String get show => 'Show $name on the phone';
  String get link => '$linkWords, $name';

  /// Read out for the button and for the picture on the phone.
  String get label => '$name, $fact';
  String get screenLabel => 'A screen of $name';
}

/// The apps on the phone of the first screen, the best looking screens first (Sajon, 2026-12-30).
/// Two neighbours never have the same colour, because the whole block takes it.
///
/// An app that has only posters in the stores, with a phone drawn into them, has its screen in
/// assets/reel/: cut out of a poster, or the home page of Luminate from its own website.
const List<HeroApp> heroApps = <HeroApp>[
  HeroApp('wipray', 'assets/screenshots/wipray/home.webp'),
  HeroApp('we-preach', 'assets/screenshots/we-preach/home.webp', light: true),
  HeroApp('luminate', 'assets/reel/luminate.webp'),
  HeroApp('smartsikshya', 'assets/reel/smartsikshya-home.webp', light: true),
  HeroApp(
    'classic-tech',
    'assets/screenshots/classic-tech/customer-home.webp',
    light: true,
  ),
  HeroApp('jeewit-bachan', 'assets/reel/jeewit-bachan.webp'),
  HeroApp('ncash', 'assets/reel/ncash.webp', light: true),
  HeroApp('family-home', 'assets/reel/family-home.webp', light: true),
];

abstract final class HomeCopy {
  static const String hello = 'Hi, I’m Sajon';

  // Three short lines. The marker stroke goes behind the last words.
  static const String heroLine1 = 'I build your app,';
  static const String heroLine2 = 'from first call';
  static const String heroLine3 = 'to ';
  static const String heroAccent = 'app store.';
  static const String headline = '$heroLine1 $heroLine2 $heroLine3$heroAccent';

  static const String lede =
      'I am a Flutter engineer in Kathmandu, with React Native and native Kotlin when a project needs them. You talk to me, and I write the code.';
  static const String primaryCta = 'Start a project';
  static const String secondaryCta = 'See my work';

  /// The headline split for a laptop and a phone, and for a window with little height. Each line is
  /// stretched to the same width (lib/widgets/stretch_title.dart), so the breaks are part of the
  /// design.
  static const List<String> heroLines = <String>[
    'I build your app,',
    'from first call',
    'to app store.',
  ];
  static const List<String> heroWide = <String>[
    'I build your app,',
    'from first call to app store.',
  ];

  // The first screen of the phone is a call from Sajon: the "first call" of the headline.
  static const String callRole = 'Mobile engineer, Kathmandu';
  static const String callWork = 'My work';
  static const String callStart = 'Start';
  static const String callLabel =
      'A phone that shows a call from Sajon Shrestha';

  /// The card with the app icons while the call is on the phone.
  static const String reelTitle = 'Tap an app to see it';
  static const String reelHint = 'Luminate, WiPray, NCash and more';
  static const String reelNext = 'Next app';
  static const String reelPrevious = 'Previous app';

  /// The link on each full colour project block.
  static const String chapterLink = 'See how I built it';

  /// On the block of a project that has no page of its own yet.
  static const String storeLink = 'See it on Google Play';
  static const String appLink = 'See the app';

  static const String workTitleLead = 'The work ';
  static const String workTitleAccent = 'behind the apps';
  static const String workTitle = '$workTitleLead$workTitleAccent';
  static const String workAll = 'See all my work';

  /// Under the icon of an app that is in the store, and of one that is not there yet.
  static const String onPlay = 'On Google Play';
  static const String notReleased = 'In development';

  static const Map<String, CardCopy> cards = <String, CardCopy>{
    'wipray': CardCopy(
      name: 'WiPray',
      line: 'A faith and media app. I moved it from React Native to Flutter while new features kept shipping.',
      fact: '1,000+ installs',
    ),
    'we-preach': CardCopy(
      name: 'We Preach',
      line: 'Video and audio streaming, built from zero.',
      // "In development" stands under its icon already.
      fact: 'Not released yet',
    ),
    'classic-tech': CardCopy(
      name: 'Classic Tech',
      line: 'The customer app of Nepal’s fifth largest internet provider, in native Kotlin. NNET is the same app under a second brand.',
      fact: '100,000+ installs',
    ),
    'classic-engine': CardCopy(
      name: 'Classic Engine',
      line: 'The staff app of Classic Tech. I moved it from React Native to Flutter as the only developer.',
      fact: '10,000+ installs',
    ),
    'caro-tv-nepal': CardCopy(
      name: 'Caro TV',
      line: 'Live TV in Flutter: the phone app, and a second app inside the set-top box.',
      fact: '1,000+ installs',
    ),
    'dealer-partner': CardCopy(
      name: 'Dealer Partner',
      line: 'A Flutter app where sales leads go in and referrals get paid, each with the customer’s house on the map.',
      fact: '1,000+ installs',
    ),
    'smartsikshya': CardCopy(
      name: 'SmartSikshya',
      line: 'A multi-tenant school app used by many schools. Six schools also ship it under their own name.',
      fact: 'Seven Play listings',
    ),
    'luminate': CardCopy(
      name: 'Luminate',
      line: 'Audiobooks, podcasts and listening plans that go on with the screen locked.',
      fact: '1,000+ installs',
    ),
    'jeewit-bachan': CardCopy(
      name: 'Jeewit Bachan',
      line: 'Bible lessons, books and videos for people who read and listen in Nepali.',
      fact: '1,000+ installs',
    ),
    'family-home': CardCopy(
      name: 'Family Home',
      line: 'In FHCB Affiliate POS, affiliates search or scan a book and take the order face to face.',
      fact: 'New on Google Play',
    ),
    'ncash': CardCopy(
      name: 'NCash',
      line: 'A digital wallet for Nepal with QR payments. I built new features on it for a year.',
      fact: '5,000+ installs',
    ),
  };

  static const String servicesTitleLead = 'What I can ';
  static const String servicesTitleAccent = 'do for you';
  static const String servicesTitle = '$servicesTitleLead$servicesTitleAccent';
  static const String servicesLede =
      'Six kinds of work, each with the apps where I did it.';
  static const String servicesAll = 'More about each service';
  static const String proofLabel = 'Where I did it';

  /// Keyed by the id of the service in profile.dart.
  static const Map<String, ServiceCopy> services = <String, ServiceCopy>{
    'flutter-apps': ServiceCopy(
      'A new Flutter app',
      'One codebase for iPhone and Android, from your first brief to both stores. I have done this for schools, for media and for an internet provider.',
    ),
    'migration': ServiceCopy(
      'Move React Native to Flutter',
      'I have done two full moves on live apps, one of them alone. I go feature by feature, so your users never wait for one big switch.',
    ),
    'playback': ServiceCopy(
      'Video and audio',
      'Playback that keeps going with the screen locked, in a small window or on a weak network. Under the Flutter screens there is native Kotlin player code, and I look after that too.',
    ),
    'payments': ServiceCopy(
      'Payments and subscriptions',
      'Subscriptions on the App Store and Google Play, checked on the server, so a paid user keeps access on a new phone. I have also worked on QR payments in a wallet app.',
    ),
    'release': ServiceCopy(
      'Store releases',
      'Signing, test builds and staged rollouts, run by GitHub Actions and Fastlane. Crash reports tell me early when something breaks.',
    ),
    'white-label': ServiceCopy(
      'One app, many brands',
      'One codebase, many signed apps. Six school brands and two internet brands ship this way today, and a script does the work for each new one.',
    ),
  };

  static const String aboutTitleLead = 'Who you will ';
  static const String aboutTitleAccent = 'work with';
  static const String aboutTitle = '$aboutTitleLead$aboutTitleAccent';
  static const List<String> about = <String>[
    'I have built mobile apps since 2022. I spent a year on a digital wallet, then more than two years as the only mobile developer at a national internet provider.',
    'A bad release there once stopped the support line, so I take releases seriously. Today I lead mobile delivery for US clients, from Kathmandu.',
  ];
  static const String aboutLink = 'More about me';

  /// Read out for the portrait.
  static const String photoLabel = 'Portrait of Sajon Shrestha';

  static const String ctaTitleLead = 'Tell me about ';
  static const String ctaTitleAccent = 'your app.';
  static const String ctaTitle = '$ctaTitleLead$ctaTitleAccent';
  static const List<String> ctaWide = <String>['Tell me about', 'your app.'];
  static const List<String> ctaNarrow = <String>[
    'Tell me',
    'about',
    'your app.',
  ];
  static const String ctaLede = 'A few short questions, straight to me.';
  static const String ctaPlatformLine =
      'Prefer a platform with payment protection?';
  static const String ctaEmailLine = 'Or write to';
  static const String copyEmail = 'Copy email';
  static const String emailCopied = 'Copied';
}

/// The demo phone on the Services page. Every claim comes from profile.dart.
abstract final class PhoneCopy {
  static const String brandsLabel = 'Brand';
  static const String demoLabel = 'a demo app built for this site';
  static const List<String> brandNames = <String>[
    'Orbit',
    'Fern',
    'Ember',
    'Tide',
  ];
}

/// The words inside the live phone, "Studio". It is a demo app made for this site.
abstract final class StudioCopy {
  static const String appName = 'Studio';
  static const String watch = 'Watch';
  static const String pay = 'Pay';
  static const String chat = 'Chat';

  // Build: a sketch that becomes an app, part by part.
  static const String sameApp = 'Same app, iPhone and Android';
  static const String message = 'New message';
  static const String messageText = 'See you at six';
  static const String reminder = 'Reminder';
  static const String reminderTime = '07:00';
  static const String buildNext = 'Build the next part';
  static const String buildAgain = 'Start again from the sketch';
  static const String buildReady = 'The app is ready';

  /// How far the app is, for a screen reader.
  static String buildParts(int ready, int all) => switch (ready) {
    0 => 'This is a sketch with $all parts',
    1 => '1 of $all parts is ready',
    _ => '$ready of $all parts are ready',
  };

  // Watch
  static const String title = 'Morning session';
  static const List<String> sessions = <String>[
    title,
    'Midday session',
    'Evening session',
  ];
  static const List<int> sessionSeconds = <int>[222, 310, 245];
  static const String subtitle = 'Demo stream';
  static const List<String> qualities = <String>['Auto', '1080p', '480p'];
  static const String weakNetwork = 'Weak network';
  static const String audioOnly = 'Audio only';
  static const String buffering = 'Buffering';
  static const String play = 'Play';
  static const String pause = 'Pause';
  static const String minimise = 'Minimise the player';
  static const String openPlayer = 'Open the player';
  static const String seek = 'Seek';

  // Pay
  static const String scanHint = 'Tap the code to pay';
  static const String store = 'Demo Store';
  static const String amount = 'Amount';
  static const String continueLabel = 'Continue';
  static const String confirmHint = 'Confirm with your fingerprint';
  static const String fingerprint = 'Confirm with fingerprint';
  static const String paid = 'Paid';
  static const String done = 'Done';
  static const String delete = 'Delete';
  static const String reference = 'Ref D-4821';

  // Move: the same app twice, with a handle between the two.
  static const String reactNative = 'React Native';
  static const String flutter = 'Flutter';
  static const String moveHandle = 'Drag from React Native to Flutter';

  // Release
  static const String version = '2.4';
  static const String release = 'Release';
  static const String goOn = 'Go on';
  static const String again = 'Start again';
  static const String signed = 'Signed and ready';
  static const String rollingOut = 'Going out in steps';
  static const String onHold = 'On hold';
  static const String everyone = 'Everyone has it';
  static const String users = 'of users have the update';
  static const String crashFree = 'Crash free';
  static const List<String> rollout = <String>[
    'Signed',
    '1%',
    '10%',
    '50%',
    '100%',
  ];

  // The pieces of these apps that stand outside the phone.
  static const String plan = 'Monthly plan';
  static const String renews = 'Renews by itself';
  static const String update = 'Update';
}

abstract final class WorkCopy {
  static const String title = 'Work';
  static const String lede =
      'From a wallet in Nepal to the apps of an internet provider and media platforms for US clients. Open one to see more.';
  static const String listingsTitle = 'On Google Play';
  static const String listingsLede =
      'Apps you can install today. Each name opens its page, with the store links.';
  static const String countLabel = 'projects';

  /// Beside the filter chips: "3 projects".
  static String count(int shown) =>
      shown == 1 ? '1 project' : '$shown $countLabel';
  static const String installs = 'Installs';
  static const String status = 'Status';
  static const String inDevelopment = 'In development';
  static const String openCaseStudy = 'Open the case study.';

  /// Filter label, then the term it matches in a project's stack or tags.
  static const List<(String, String)> filters = <(String, String)>[
    ('All', ''),
    ('Flutter', 'flutter'),
    ('Kotlin', 'kotlin'),
    ('React Native', 'react-native'),
    ('Media', 'media'),
    ('Payments', 'payments'),
  ];
  static const String emptyFilter = 'No project matches that filter.';
  static const String tableName = 'App';
  static const String tableInstalls = 'Installs';
  static const String tableNote = 'What it is';
}

abstract final class CaseCopy {
  static const String did = 'What I did';
  static const String builtWith = 'Built with';
  static const String screens = 'Screens';
  static const String context = 'Context';
  static const String period = 'Period';
  static const String installs = 'Installs';
  static const String status = 'Status';
  static const String back = 'All work';
  static const String previous = 'Previous project';
  static const String next = 'Next project';

  /// Read by a screen reader after the name of the screen on the phone beside the words.
  static const String nextScreen = 'Show the next screen';
  static const String needTitle = 'Need something like this?';
  static const String needButton = 'Start a project like this';
  static const String noScreens = 'Screenshots of this app are not public.';
  static const String screenNote = 'Screens from the public store listing.';
  static const String screenNoteUnreleased =
      'Screens from the app as it is being built.';

  /// The line under a project's screens, true for that project.
  static String screenNoteFor(Project project) =>
      project.status == null ? screenNote : screenNoteUnreleased;

  /// One line per project under "Need something like this?". Facts from the project text.
  static const Map<String, String> needLines = <String, String>{
    'wipray': 'A live React Native app moved to Flutter while the roadmap keeps moving.',
    'we-preach': 'A media app where playback has to hold up on a weak network.',
    'classic-tech':
        'One developer, several apps, each one signed as its own brand.',
    'smartsikshya':
        'One codebase that ships many branded apps, with the build scripted.',
    'luminate': 'Background audio and offline listening in a live app.',
    'jeewit-bachan':
        'A reading and listening app in the language of its readers.',
    'ncash': 'A payments flow that has to survive a wrong tap.',
  };
}

abstract final class ServicesCopy {
  static const String title = 'Services';
  static const String lede =
      'I do six kinds of work. Each one links to a project where I did it, so you can check it against real work and not only my word.';
  static const String proof = 'Proof';
  static const String stack = 'Built with';

  /// Under each service. It opens the brief with this kind of work picked.
  static const String start = 'Start a project like this';

  /// The button that stops the stage when it goes to the next service by itself, and starts it again.
  static const String pauseTour = 'Pause the tour of the services';
  static const String playTour = 'Play the tour of the services';

  /// The title over the live phone, in two lines and in one (lib/widgets/stretch_title.dart).
  static const String demoTitle = 'Try what I build';
  static const List<String> demoLines = <String>['Try what', 'I build'];
  static const String demoLede =
      'Each kind of work has a small demo on the phone. I built them in Flutter for this site, so tap and try.';

  /// On the phone before the first demo, and read out for an icon.
  static const String demoHint = 'Tap an app to try it';
  static String openDemo(String name) => 'Open the demo, $name';

  /// The names under the icons on the phone.
  static const Map<String, String> demoNames = <String, String>{
    'flutter-apps': 'Build',
    'migration': 'Move',
    'playback': 'Play',
    'payments': 'Pay',
    'release': 'Release',
    'white-label': 'Brands',
  };

  /// The same on a small screen.
  static const String demoNote = 'Small demos I built for this site.';

  /// Under the name of the picked service, keyed by its id in profile.dart. A screen reader also
  /// gets the full text from there.
  static const Map<String, String> short = <String, String>{
    'flutter-apps':
        'One codebase for iPhone and Android, from brief to both stores.',
    'migration':
        'I go feature by feature, so your users never wait for one big switch.',
    'playback': 'Playback that keeps going with the screen locked or on a weak network.',
    'payments':
        'Subscriptions in both stores, and QR payments in a wallet app.',
    'release': 'Signed builds and staged rollouts, with crash reports that warn me early.',
    'white-label':
        'One codebase, many signed apps. A script sets up each new brand.',
  };
}

abstract final class AboutCopy {
  // The couple app. Facts from its own notes.
  static const String giftLabel = 'Off the clock';
  static const String giftTitle = 'A gift I made';
  static const String giftBody =
      'Not client work. I made this one for my girlfriend, for a special day. It counts our days together on the home screen, keeps a timeline of memories and has small games for two. It works with no internet, and what we put in it stays on our phones.';
  static const List<String> giftStack = <String>[
    'Flutter',
    'Home screen widget',
    'Games for two',
    'Works offline',
  ];

  /// His name, not "About": an employer or a university reads it first, beside the portrait.
  static const String title = 'Sajon Shrestha';

  /// The one sentence of the cover. The second paragraph of `summary` in plain words.
  static const String cover =
      'I build mobile apps in Kathmandu for clients in the US.';
  static const String cta = 'Start a project';
  static const String cv = 'See my CV';

  /// On the three panes of glass. All of it is in the first paragraph of `summary`.
  static const List<({String value, String label})> facts =
      <({String value, String label})>[
        (value: 'Since 2022', label: 'Mobile engineer'),
        (value: '100,000+', label: 'Installs on one app'),
        (value: '13', label: 'Google Play listings'),
      ];

  static const String experience = 'Experience';
  static const String skills = 'Skills';
  static const String education = 'Education';
  static const String research = 'Research interests';
  static const String finalYear = 'Final year project';
  static const String languages = 'Languages';
  static const String elsewhere = 'Elsewhere';
  static const String supervisor = 'Supervisor';
}

abstract final class CvCopy {
  static const String title = 'CV';
  static const String lede =
      'The short version is here. The PDF has the full one.';
  static const String download = 'Download CV (PDF)';
  static const String linkedin = 'LinkedIn';
  static const String roles = 'Roles';
  static const String education = 'Education';
  static const String topSkills = 'Main skills';
}

abstract final class ContactCopy {
  static const String title = 'Start a project';
  static const String lede =
      'Answer a few short questions and the brief goes to me by email or WhatsApp. This site does not keep what you type.';

  /// In a browser that cannot run the form.
  static const String withoutForm =
      'Send me an email or a WhatsApp message. Tell me what the app should do and when you need it.';

  static const String stepOf = 'Step';
  static const String next = 'Next';
  static const String back = 'Back';
  static const String review = 'Review';

  /// Under the title of the review.
  static const String allDone = 'All four done';
  static const String reviewTitle = 'Ready to send';

  /// Beside each answer of the review. It goes back to that question.
  static const String change = 'Change';
  static const String privacyNote = 'This site does not keep what you type.';
  static const String yourBrief = 'Your brief';

  static const String typeQuestion = 'What do you need?';
  static const String typeHelp = 'Pick all that apply.';
  static const String platformQuestion = 'Which platforms?';
  static const String timelineQuestion = 'When should it be live?';
  static const String budgetQuestion = 'What is your budget?';
  static const String budgetHelp = 'A rough range in US dollars is fine.';

  static const String nameLabel = 'Your name';
  static const String messageLabel = 'Tell me about it';
  static const String messageHelp =
      'What the app does, who uses it, what is broken or missing.';
  static const String linkLabel = 'A link to your app or design (optional)';

  static const String errorType = 'Pick at least one.';
  static const String errorPlatform = 'Pick one.';
  static const String errorTimeline = 'Pick one.';
  static const String errorBudget = 'Pick one.';
  static const String errorName = 'Add your name.';
  static const String errorMessageShort =
      'Tell me a little more, at least 20 characters.';
  static const String errorMessageLong = 'Keep it under 600 characters.';
  static const String errorLink = 'That does not look like a web address.';

  static const String sendEmail = 'Send by email';
  static const String sendWhatsapp = 'Send on WhatsApp';
  static const String copyBrief = 'Copy brief';
  static const String copied = 'Copied';
  static const String sentNote =
      'Your email app or WhatsApp opens with the brief filled in. You press send.';

  static const String sideTitle = 'Or reach me directly';
  static const String emailLabel = 'Email';
  static const String whatsappLabel = 'WhatsApp';
  static const String linksLabel = 'Elsewhere';

  /// Step 1. The ids match `briefType` on the projects and the services.
  static const List<(String, String)> types = <(String, String)>[
    ('new-app', 'New app'),
    ('migration', 'Move my app to Flutter'),
    ('fix', 'Fix or take over an app'),
    ('media', 'Video or audio features'),
    ('payments', 'Payments or subscriptions'),
    ('release', 'Store release and automation'),
    ('other', 'Something else'),
  ];

  /// Step 2.
  static const List<String> platforms = <String>[
    'Android',
    'iOS',
    'Both',
    'Web too',
    'Not sure',
  ];

  /// Step 3.
  static const List<String> timelines = <String>[
    'Within a month',
    '1 to 3 months',
    '3 to 6 months',
    'No fixed date',
  ];

  /// Step 4, in US dollars.
  static const List<String> budgets = <String>[
    'Under 500',
    '500 to 2,000',
    '2,000 to 5,000',
    '5,000 to 15,000',
    'Over 15,000',
    'Not sure yet',
  ];

  // Words in the message that is sent. The builder adds the colon after each label.
  static const String subjectPrefix = 'Project brief';
  static const String briefNeeds = 'Needs';
  static const String briefPlatform = 'Platform';
  static const String briefTimeline = 'Timeline';
  static const String briefBudget = 'Budget (USD)';
  static const String briefAbout = 'About the project';
  static const String briefName = 'Name';
  static const String briefLink = 'Link';

  /// Said inside a message that is too long for a link. The full brief is copied instead.
  static const String briefLongBody =
      'My brief is long, so I copied it. I will paste it here.';
  static const String longNote =
      'Your brief is long. It was copied, so paste it into the message.';

  static const String reviewEmpty = 'Your answers show up here as you go.';
  static const String reviewNotYet = 'Not answered yet';
  static const String startOver = 'Start over';

  /// Empty until Sajon answers Q6 in plan/07-questions.md. The line stays hidden while it is empty.
  static const String replyTime = '';
}

abstract final class NotFoundCopy {
  static const String line = 'That page does not exist.';
  static const String home = 'Home';
  static const String work = 'See my work';
}

abstract final class FooterCopy {
  static const String pages = 'Pages';
  static const String elsewhere = 'Elsewhere';
  static const String madeWith = 'Made with ';
  static const String andFlutter = ' and Flutter';

  /// Under it on the HTML pages, for everyone who looks inside one: how they are made, and a link
  /// to the one part that is a running Flutter app.
  static const String builtNote =
      'Pages built from Dart, sent as HTML so they open fast.';
  static const String liveNote = 'The phone on Services is a live Flutter app.';
  static const String xray = 'See how this page is built';
}

/// The command palette (Cmd or Ctrl and K). Entries for pages and projects come from the
/// routes and the profile, so only the labels of the actions are written here.
abstract final class PaletteCopy {
  static const String openLabel = 'Search the site';
  static const String shortcutHint = 'Search, Cmd or Ctrl and K';
  static const String placeholder = 'Search pages, projects and actions';
  static const String empty = 'Nothing matches that. Try another word.';
  static const String keysHint =
      'Up and down to move, Enter to open, Escape to close';
  static const String copied = 'Email copied';

  static const String kindPage = 'Page';
  static const String kindProject = 'Case study';
  static const String kindAction = 'Action';

  static const String home = 'Home';
  static const String startProject = 'Start a project';
  static const String startProjectHint = 'Open the brief';
  static const String copyEmail = 'Copy email';
  static const String copyEmailHint = 'Copy the address';
  static const String switchTheme = 'Switch theme';
  static const String switchThemeHint = 'Dark or light';
  static const String xray = 'X-ray mode';
  static const String xrayHint = FooterCopy.xray;
  static const String downloadCv = 'Download CV';
  static const String downloadCvHint = 'Open the PDF';
}

abstract final class ShellCopy {
  /// The name beside the mark. The full name stands on About, on the CV and in the footer.
  static const String name = 'Sajon';

  static const String start = 'Start a project';

  /// The same button where there is little room. A screen reader still says [start].
  static const String startShort = 'Start';

  /// What a screen reader calls the group of page links.
  static const String pages = 'Pages';

  /// What a screen reader calls the button with the moon.
  static const String theme = 'Switch between the light and the dark theme';
}

// Hidden blocks. Both stay empty until the answers to plan/07-questions.md Q1 to Q10 are in.
// While they are empty, the Home and Services pages do not show them.

abstract final class ProcessCopy {
  static const String eyebrow = 'How it runs';
  static const String title = 'How a project runs with me';
  static const List<ProcessStep> steps = <ProcessStep>[];
}

abstract final class FaqCopy {
  static const String eyebrow = 'Questions';
  static const String title = 'Questions clients ask';
  static const List<QaItem> items = <QaItem>[];
}

/// Meta description per route, 155 characters at most.
const Map<String, String> routeDescriptions = <String, String>{
  '/': 'I am a Flutter and mobile engineer in Kathmandu. I have worked on ten products across seventeen Google Play listings, and one is past 100,000 installs.',
  '/work/': 'Seven projects, from a wallet in Nepal to media platforms for US clients. Each page says what I did and what the app runs on.',
  '/services/': 'Flutter apps, React Native apps moved over to Flutter, and the release pipeline that ships them. Each service links to a project where I did it.',
  '/about/': 'Mobile engineer since 2022, across four roles. Computer Engineering at Tribhuvan University. The research questions I want to work on are here too.',
  '/cv/': 'My CV in short, with a link to the full PDF. It lists four roles, my degree and the skills I use most.',
  '/contact/': 'Answer a few short questions and the brief reaches me by email or WhatsApp. This site does not keep what you type.',
};

/// Meta description of a case study, built from the project's own facts.
String caseStudyDescription(Project project) =>
    '${project.headline}. ${project.context}. ${project.period}. What I built and what it runs on.';

/// Every visible string in this file that is a sentence or a label, for tests and the copy export.
Iterable<String> allCopyStrings() sync* {
  yield HomeCopy.hello;
  yield HomeCopy.headline;
  yield HomeCopy.lede;
  yield HomeCopy.primaryCta;
  yield HomeCopy.secondaryCta;
  yield HomeCopy.callRole;
  yield HomeCopy.callWork;
  yield HomeCopy.callStart;
  yield HomeCopy.callLabel;
  yield HomeCopy.reelTitle;
  yield HomeCopy.reelHint;
  yield HomeCopy.reelNext;
  yield HomeCopy.reelPrevious;
  yield HomeCopy.chapterLink;
  for (final app in heroApps) {
    yield app.fact;
    yield app.about;
    yield app.show;
    yield app.link;
  }
  yield HomeCopy.workTitle;
  yield HomeCopy.onPlay;
  yield HomeCopy.notReleased;
  yield HomeCopy.workAll;
  for (final card in HomeCopy.cards.values) {
    yield card.name;
    yield card.line;
    yield card.fact;
  }
  yield HomeCopy.servicesTitle;
  yield HomeCopy.servicesLede;
  yield HomeCopy.servicesAll;
  yield HomeCopy.proofLabel;
  for (final service in HomeCopy.services.values) {
    yield service.title;
    yield service.body;
  }
  yield HomeCopy.aboutTitle;
  yield* HomeCopy.about;
  yield HomeCopy.aboutLink;
  yield HomeCopy.ctaTitle;
  yield HomeCopy.ctaLede;
  yield HomeCopy.ctaPlatformLine;
  yield* PhoneCopy.brandNames;
  yield StudioCopy.appName;
  yield* StudioCopy.sessions;
  yield StudioCopy.subtitle;
  yield* StudioCopy.qualities;
  yield StudioCopy.weakNetwork;
  yield StudioCopy.scanHint;
  yield StudioCopy.store;
  yield StudioCopy.confirmHint;
  yield StudioCopy.sameApp;
  yield StudioCopy.message;
  yield StudioCopy.messageText;
  yield StudioCopy.reminder;
  yield StudioCopy.buildNext;
  yield StudioCopy.buildAgain;
  yield StudioCopy.buildReady;
  yield StudioCopy.buildParts(0, 6);
  yield StudioCopy.buildParts(3, 6);
  yield StudioCopy.moveHandle;
  yield StudioCopy.signed;
  yield StudioCopy.rollingOut;
  yield StudioCopy.onHold;
  yield StudioCopy.everyone;
  yield StudioCopy.users;
  yield StudioCopy.crashFree;
  yield StudioCopy.plan;
  yield StudioCopy.renews;
  yield WorkCopy.lede;
  yield WorkCopy.listingsLede;
  yield WorkCopy.emptyFilter;
  yield CaseCopy.needTitle;
  yield CaseCopy.needButton;
  yield CaseCopy.noScreens;
  yield CaseCopy.screenNote;
  yield CaseCopy.screenNoteUnreleased;
  yield* CaseCopy.needLines.values;
  yield ServicesCopy.lede;
  yield ServicesCopy.start;
  yield ServicesCopy.demoTitle;
  yield ServicesCopy.demoLede;
  yield ServicesCopy.demoNote;
  yield ServicesCopy.pauseTour;
  yield ServicesCopy.playTour;
  yield* ServicesCopy.short.values;
  yield AboutCopy.cover;
  yield AboutCopy.cta;
  yield AboutCopy.cv;
  for (final fact in AboutCopy.facts) {
    yield fact.value;
    yield fact.label;
  }
  yield CvCopy.lede;
  yield ContactCopy.lede;
  yield ContactCopy.typeQuestion;
  yield ContactCopy.typeHelp;
  yield ContactCopy.platformQuestion;
  yield ContactCopy.timelineQuestion;
  yield ContactCopy.budgetQuestion;
  yield ContactCopy.budgetHelp;
  yield ContactCopy.messageHelp;
  yield ContactCopy.errorMessageShort;
  yield ContactCopy.errorMessageLong;
  yield ContactCopy.errorLink;
  yield ContactCopy.errorName;
  yield ContactCopy.sentNote;
  for (final (_, label) in ContactCopy.types) {
    yield label;
  }
  yield* ContactCopy.platforms;
  yield* ContactCopy.timelines;
  yield* ContactCopy.budgets;
  yield ContactCopy.longNote;
  yield ContactCopy.allDone;
  yield ContactCopy.reviewTitle;
  yield ContactCopy.privacyNote;
  yield ContactCopy.reviewEmpty;
  yield NotFoundCopy.line;
  yield FooterCopy.builtNote;
  yield FooterCopy.liveNote;
  yield PaletteCopy.placeholder;
  yield PaletteCopy.empty;
  yield PaletteCopy.keysHint;
  yield PaletteCopy.xrayHint;
  yield* routeDescriptions.values;
  for (final step in ProcessCopy.steps) {
    yield step.title;
    yield step.body;
  }
  for (final item in FaqCopy.items) {
    yield item.question;
    yield item.answer;
  }
}
