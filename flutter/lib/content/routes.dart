// One list of routes, used by the router AND by tool/prerender.dart, so they cannot drift.
// PURE DART: no Flutter import.
import 'copy.dart';
import 'profile.dart';
import 'site.dart';

class RouteMeta {
  const RouteMeta({
    required this.path,
    required this.title,
    String? shareTitle,
    this.description = '',
    this.ogImage = '/og/home.png',
  }) : shareTitle = shareTitle ?? title;

  /// Canonical path with a trailing slash, for example `/work/`.
  final String path;

  /// Browser tab title. Short, because a tab shows about 25 characters and cuts the rest.
  final String title;

  /// Title in a link preview, where there is room for more. The same as [title] when nothing else is
  /// given.
  final String shareTitle;

  /// Meta description, 155 characters at most. Written in `copy.dart`.
  final String description;

  /// Share image path on the live site.
  final String ogImage;

  /// Path as go_router stores it: no trailing slash except for `/`.
  String get routerPath =>
      path == '/' ? '/' : path.substring(0, path.length - 1);
}

class NavItem {
  const NavItem(this.label, this.path);

  final String label;
  final String path;
}

/// The pages in the top bar, the menu and the footer. Contact is the "Start a project" button.
const List<NavItem> mainNav = <NavItem>[
  NavItem('Work', '/work/'),
  NavItem('Services', '/services/'),
  NavItem('About', '/about/'),
  NavItem('CV', '/cv/'),
];

/// True when [location] (`/work`, `/work/`, `/work/wipray`) is the page [navPath] or sits under it.
/// So the Work link stays marked while a case study is open.
bool isInSection(String location, String navPath) {
  final base = navPath.endsWith('/')
      ? navPath.substring(0, navPath.length - 1)
      : navPath;
  return location == base ||
      location == navPath ||
      location.startsWith('$base/');
}

/// Where "Start a project" goes.
const String contactPath = '/contact/';

/// Slugs of the case studies, in the order of `projects`.
List<String> get projectSlugs =>
    projects.map((project) => project.slug).toList();

String _tab(String page) => '$page | ${site.name}';

String _description(String path) => routeDescriptions[path] ?? '';

/// Home first, then the pages in menu order, then the case studies.
final List<RouteMeta> siteRoutes = <RouteMeta>[
  RouteMeta(
    path: '/',
    title: '${site.name} | Flutter',
    shareTitle: 'Sajon Shrestha, Flutter and mobile engineer, Kathmandu',
    description: _description('/'),
  ),
  RouteMeta(
    path: '/work/',
    title: _tab('Work'),
    description: _description('/work/'),
    ogImage: '/og/work.png',
  ),
  RouteMeta(
    path: '/services/',
    title: _tab('Services'),
    description: _description('/services/'),
    ogImage: '/og/services.png',
  ),
  RouteMeta(
    path: '/about/',
    title: _tab('About'),
    description: _description('/about/'),
    ogImage: '/og/about.png',
  ),
  RouteMeta(
    path: '/cv/',
    title: _tab('CV'),
    description: _description('/cv/'),
    ogImage: '/og/cv.png',
  ),
  RouteMeta(
    path: '/contact/',
    title: _tab('Contact'),
    shareTitle: _tab('Start a project'),
    description: _description('/contact/'),
    ogImage: '/og/contact.png',
  ),
  for (final project in projects)
    RouteMeta(
      path: project.path,
      title: _tab(project.name),
      description: caseStudyDescription(project),
      ogImage: '/og/${project.slug}.png',
    ),
];

/// Title shown on the 404 page's browser tab.
String get notFoundTitle => _tab('Page not found');

/// Finds the meta for a router location such as `/work` or `/work/`. Null for an unknown path.
RouteMeta? metaForPath(String path) {
  final normal = path.endsWith('/') ? path : '$path/';
  for (final route in siteRoutes) {
    if (route.path == normal) {
      return route;
    }
  }
  return null;
}
