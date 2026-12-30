// The screen of each app behind its icon: what it shows and what to say about it. PURE DART.
import 'profile.dart';

/// The project of an app, Family Home included, which has no page of its own yet.
Project projectOf(PlayListing app) =>
    app.project == familyHome.slug ? familyHome : projectBySlug(app.project)!;

const String _posters = 'assets/posters';

/// The pictures of one app, where its project has several apps.
const Map<String, List<String>> _screens = <String, List<String>>{
  // The same screens as Classic Tech under another brand, so none are repeated here.
  'nnet': <String>[],
  'classic-tech': <String>[
    '$_posters/classic-customer.webp',
    '$_posters/classic-payment.webp',
  ],
  'classic-engine': <String>[
    '$_posters/classic-engine-customer.webp',
    '$_posters/classic-engine-close.webp',
  ],
  'caro-tv-nepal': <String>[
    '$_posters/classic-carotv.webp',
    '$_posters/classic-player.webp',
  ],
  'dealer-partner': <String>[
    '$_posters/classic-dealer-home.webp',
    '$_posters/classic-dealer-rewards.webp',
  ],
};

/// What to say about one app, where its project has several. Each line is from the profile.
const Map<String, List<String>> _did = <String, List<String>>{
  'nnet': <String>[
    'The same native Kotlin customer app, built with build flavours as a second internet brand, with its own name, look and signed listing.',
  ],
  'classic-tech': <String>[
    'One native Kotlin customer app for bill payment, router settings, IPTV controls, complaints and referrals.',
    'Split across two internet brands with build flavours, so each ships as its own signed app.',
  ],
  'classic-engine': <String>[
    'Moved the staff app from React Native to Flutter as the only developer.',
  ],
  'caro-tv-nepal': <String>[
    'Built the Flutter mobile app for the company’s live channels.',
    'Built a second Flutter app inside the set-top box, for a remote and for touch, and tested it on real boxes.',
  ],
  'dealer-partner': <String>[
    'Sales leads go in and converted referrals are paid out, each with the customer’s house on Google Maps.',
  ],
  // Only what the public store listing says. Sajon has not said yet what they did on it.
  'fhcb-affiliate-pos': <String>[
    'Affiliates search the catalogue or scan a book’s ISBN barcode.',
    'They review the order with the customer and check out on the phone.',
  ],
};

List<String> screensOf(PlayListing app) {
  final project = projectOf(app);
  return _screens[app.id] ??
      (project.posterShots.isEmpty ? project.screenshots : project.posterShots);
}

List<String> didOf(PlayListing app) => _did[app.id] ?? projectOf(app).bullets;

/// What is on each screen, in the words of the screen. Keyed by the picture without its folder, so
/// a screen and the poster card made from it say the same.
const Map<String, String> screenText = <String, String>{
  'ncash/home': 'Main and bonus balance, load, transfer, withdraw and remittance, then bills from top-up to government payments.',
  'ncash/transaction': 'A successful payment with its amount, cashback, transaction ID and the service it paid for.',
  'ncash/scan':
      'The camera reads a QR code to pay, with a torch and a gallery button.',
  'luminate/discover': 'New releases, stories, podcasts and books.',
  'luminate/offline': 'Downloads with their size and progress, and how many hours can still be saved.',
  'luminate/plan':
      'A 42 day listening plan through one book, with a play button.',
  'jeewit-home': 'The book being read now, the sections under it and the day’s devotion, all in Nepali.',
  'jeewit-chapter': 'A chapter with its picture, large Nepali text and a button for the text size.',
  'jeewit-library':
      'Videos, sermons and lessons, filtered by the chips on top.',
  'wipray-home': 'The daily quote, then quick actions for prayer requests, the prayer wall, shorts and audiobooks.',
  'wipray-explore': 'Search, a chip for each media type, today’s featured item and recent blogs.',
  'we-preach-home':
      'A featured video with a watch button, then the videos trending today.',
  'we-preach-topics':
      'Popular topics with their item counts, then curated playlists.',
  'classic-customer': 'Internet, TV, router, payment, support and referral, with the renewal button under them.',
  'classic-carotv': 'A banner, a search box and live channels grouped by type.',
  'classic-player': 'The player on top, the channel list under it.',
  'classic-payment':
      'The bill being paid, with card, ConnectIPS and eSewa to choose from.',
  'classic-engine-customer': 'A ticket with its problem and branch, the customer’s plan and the button to proceed.',
  'classic-engine-close':
      'Closing a ticket with the problem, a note and the accessories used.',
  'classic-dealer-home':
      'The balance and reward points, then lead details and adding a new lead.',
  'classic-dealer-rewards': 'The reward points of each sales lead.',
  'smartsikshya/home': 'Shortcuts for homework, to-do, bus route, payments, exam routine and activities, then today’s classes.',
  'smartsikshya/tasks': 'Each task with its note, its attachments to view or download, and the due date.',
  'smartsikshya/exam-result': 'Marks and grades by subject, with a summary of GPA, rank and attendance.',
  'family-order':
      'Search or scan an ISBN, add books and see the running total.',
  'family-orders':
      'This month’s commission, order search, status filters and every order.',
  'family-items': 'The books, their quantities and prices and the subtotal, before the customer step.',
};

/// The line of [asset] in [screenText], or null.
String? screenTextOf(String asset) {
  final parts = asset.split('/');
  final name = parts.last.split('.').first;
  return screenText[name] ?? screenText['${parts[parts.length - 2]}/$name'];
}
