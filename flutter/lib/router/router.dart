import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../content/profile.dart';
import '../content/routes.dart';
import '../design/tokens.dart';
import '../pages/about/about_page.dart';
import '../pages/apps/app_page.dart';
import '../pages/case_study/case_study_page.dart';
import '../pages/contact/contact_page.dart';
import '../pages/cv/cv_page.dart';
import '../pages/home/home_page.dart';
import '../pages/not_found/not_found_page.dart';
import '../pages/services/services_page.dart';
import '../pages/work/work_page.dart';
import '../shell/site_shell.dart';
import '../widgets/pop_from.dart';
import 'transitions.dart';

/// The page of a route. Query values (`?f=` on Work, `?type=` on Contact) are read here, so the
/// pages themselves only take plain arguments and tests can build them without a router.
Widget _body(RouteMeta meta, GoRouterState state) {
  final query = state.uri.queryParameters;
  return switch (meta.path) {
    '/' => const HomePage(),
    '/work/' => WorkPage(filter: query['f']),
    '/services/' => const ServicesPage(),
    '/about/' => const AboutPage(),
    '/cv/' => const CvPage(),
    '/contact/' => ContactPage(typeParam: query['type']),
    _ => CaseStudyPage(project: projectBySlug(meta.path.split('/')[2])!),
  };
}

Widget _page(RouteMeta meta, GoRouterState state) {
  return Title(
    title: meta.title,
    color: SiteColors.dark.bg,
    child: _body(meta, state),
  );
}

/// Builds the router from the single route list in `lib/content/routes.dart`.
///
/// go_router 18 matches `/work` and `/work/` as the same route and reports the location
/// without the trailing slash. Links in the app still use the canonical `/work/` form, which
/// is what the static pages and the sitemap use.
GoRouter buildRouter({String initialLocation = '/'}) {
  // A new page grows out of the button that opened it.
  LastPressed.followTouches();
  return GoRouter(
    initialLocation: initialLocation,
    // A new page must not grab the keyboard focus. If it did, the page's own focus scope would
    // hold it, and Tab would walk the whole page and the footer before it reached the top bar.
    // Left to the shell, the first Tab goes to the top bar, then the page, in reading order.
    requestFocus: false,
    // Any path no route matches. It is drawn inside the shell, so the bar and footer stay.
    errorBuilder: (context, state) => Title(
      title: notFoundTitle,
      color: SiteColors.dark.bg,
      child: SiteShell(location: state.uri.path, child: const NotFoundPage()),
    ),
    routes: <RouteBase>[
      // The old research page now lives inside About. Firebase sends a real 301 as well.
      GoRoute(path: '/research', redirect: (context, state) => '/about/'),
      // Luminate and Jeewit Bachan once shared this page. Now each has its own.
      GoRoute(
        path: '/work/audiobooks',
        redirect: (context, state) => '/work/luminate/',
      ),
      ShellRoute(
        builder: (context, state, child) =>
            SiteShell(location: state.uri.path, child: child),
        routes: <RouteBase>[
          // The screen of one app, with the ways to its stores.
          GoRoute(
            path: '/apps/:id',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id'];
              final app = playListings.where((a) => a.id == id).firstOrNull;
              return CoveredPage(
                state: state,
                child: Title(
                  title: app == null
                      ? notFoundTitle
                      : '${app.name} | Sajon Shrestha',
                  color: SiteColors.dark.bg,
                  child: app == null ? const NotFoundPage() : AppPage(app: app),
                ),
              );
            },
          ),
          for (final meta in siteRoutes)
            GoRoute(
              path: meta.routerPath,
              pageBuilder: (context, state) =>
                  CoveredPage(state: state, child: _page(meta, state)),
            ),
        ],
      ),
    ],
  );
}
