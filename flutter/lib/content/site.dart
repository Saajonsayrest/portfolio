// Site-wide facts. PURE DART: no Flutter import, so tool/*.dart can read it with `dart run`.
//
// Ported verbatim from ../src/data/profile.ts (`site`). Phase 2 adds the rest of profile.ts
// beside this file. Change a fact in profile.ts first, then here, never the other way round.

class SiteInfo {
  const SiteInfo({
    required this.name,
    required this.title,
    required this.tagline,
    required this.description,
    required this.url,
    required this.email,
    required this.whatsappNumber,
    required this.whatsappUrl,
    required this.location,
    required this.cvFile,
  });

  final String name;
  final String title;
  final String tagline;
  final String description;
  final String url;
  final String email;
  final String whatsappNumber;
  final String whatsappUrl;
  final String location;

  /// Path of the CV PDF on the live site. Same URL as the current site.
  final String cvFile;
}

const SiteInfo site = SiteInfo(
  name: 'Sajon Shrestha',
  title: 'Sajon Shrestha, Flutter and mobile engineer, Kathmandu',
  tagline: 'Mobile engineer. Flutter first, React Native and native Kotlin when a project needs them.',
  description: 'Sajon Shrestha is a Flutter and mobile engineer in Kathmandu, Nepal. Ten products across seventeen Google Play listings, one past 100,000 installs. Media playback, subscriptions, release engineering.',
  url: 'https://sajon.com.np',
  email: 'sajonshrestha5@gmail.com',
  whatsappNumber: '+977 9867232534',
  whatsappUrl: 'https://wa.me/9779867232534',
  location: 'Kathmandu, Nepal',
  cvFile: '/Sajon-Shrestha-CV.pdf',
);

class SiteLinks {
  const SiteLinks._();

  static const String linkedin = 'https://linkedin.com/in/sajonshrestha';
  static const String github = 'https://github.com/Saajonsayrest';

  /// Live since 2026-10-10 (his notes in plan/03-architecture.md).
  static const String upwork =
      'https://www.upwork.com/freelancers/~0191fa7ea0748d599e';

  /// Derived from his seller edit link, not yet confirmed (plan/07-questions.md, Q12).
  static const String fiverr = 'https://www.fiverr.com/sajonshrestha';

  /// The Fiverr link stays hidden on every page until he answers Q12.
  static const bool fiverrConfirmed = false;
}

/// One outside profile or platform link, as shown in the footer and on the contact page.
class ProfileLink {
  const ProfileLink(this.label, this.url);

  final String label;
  final String url;
}

/// Every outside link that may be shown, in display order. Hidden ones are already left out. ORCID
/// comes back once something is published there: an empty record does him no good.
const List<ProfileLink> profileLinks = <ProfileLink>[
  ProfileLink('LinkedIn', SiteLinks.linkedin),
  ProfileLink('GitHub', SiteLinks.github),
  if (SiteLinks.fiverrConfirmed) ProfileLink('Fiverr', SiteLinks.fiverr),
  ProfileLink('Upwork', SiteLinks.upwork),
];
