import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/content/site.dart';
import 'package:sajon_portfolio/pages/not_found/not_found_page.dart';
import 'package:url_launcher/link.dart';

import 'support/pump_site.dart';

void main() {
  group('route list', () {
    test('every path is canonical: starts and ends with a slash', () {
      for (final route in siteRoutes) {
        expect(route.path, startsWith('/'), reason: route.path);
        expect(route.path, endsWith('/'), reason: route.path);
      }
    });

    test('paths are unique', () {
      final paths = siteRoutes.map((route) => route.path).toList();
      expect(paths.toSet().length, paths.length);
    });

    test('has Home, the five pages and one case study per project slug', () {
      expect(siteRoutes.length, 6 + projectSlugs.length);
      for (final slug in projectSlugs) {
        expect(metaForPath('/work/$slug/'), isNotNull, reason: slug);
      }
    });

    test('titles stay within 60 characters', () {
      for (final route in siteRoutes) {
        expect(route.title.length, lessThanOrEqualTo(60), reason: route.title);
      }
    });

    test('metaForPath accepts a path with or without the trailing slash', () {
      expect(metaForPath('/work'), same(metaForPath('/work/')));
      expect(metaForPath('/'), isNotNull);
      expect(metaForPath('/nope'), isNull);
    });

    test('routerPath drops the trailing slash except for the home page', () {
      expect(metaForPath('/')!.routerPath, '/');
      expect(metaForPath('/work/wipray/')!.routerPath, '/work/wipray');
    });

    test('a section stays marked while one of its pages is open', () {
      expect(isInSection('/work', '/work/'), isTrue);
      expect(isInSection('/work/wipray', '/work/'), isTrue);
      expect(isInSection('/workshop', '/work/'), isFalse);
      expect(isInSection('/about', '/work/'), isFalse);
    });
  });

  group('router', () {
    testWidgets('opens a path with a trailing slash on the same page', (
      tester,
    ) async {
      final router = await pumpSite(
        tester,
        size: kSizes['1280']!,
        location: '/work/',
      );
      expect(locationOf(router), '/work');
      expect(find.text('Work'), findsWidgets);
      expect(find.byType(NotFoundPage), findsNothing);
    });

    testWidgets('shows the 404 page inside the shell for an unknown path', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!, location: '/no-such-page/');
      expect(find.byType(NotFoundPage), findsOneWidget);
      expect(find.text('404'), findsOneWidget);
      // The shell is still there: the top bar's nav links and the footer.
      expect(find.text('Services'), findsWidgets);
      await scrollToBottom(tester);
      expect(find.text('Made with '), findsOneWidget);
    });

    testWidgets('an unknown case study slug is a 404', (tester) async {
      await pumpSite(
        tester,
        size: kSizes['1280']!,
        location: '/work/not-a-project/',
      );
      expect(find.byType(NotFoundPage), findsOneWidget);
    });

    testWidgets('/research goes to /about', (tester) async {
      final router = await pumpSite(
        tester,
        size: kSizes['1280']!,
        location: '/research',
      );
      expect(locationOf(router), '/about');
    });

    testWidgets('the page two apps once shared goes to Luminate', (
      tester,
    ) async {
      final router = await pumpSite(
        tester,
        size: kSizes['1280']!,
        location: '/work/audiobooks/',
      );
      expect(locationOf(router), '/work/luminate');
    });

    testWidgets('a query string is kept', (tester) async {
      final router = await pumpSite(
        tester,
        size: kSizes['1280']!,
        location: '/contact/?type=media',
      );
      expect(locationOf(router), '/contact?type=media');
    });

    testWidgets('moving to another page swaps the page and keeps the shell', (
      tester,
    ) async {
      final router = await pumpSite(tester, size: kSizes['1280']!);
      router.go('/services/');
      await tester.pumpAndSettle();
      expect(locationOf(router), '/services');
      expect(find.text('Services'), findsWidgets);
      // The new page's own words, and the footer of the shell. The footer is far below the
      // window on this long page, so it counts as off screen.
      expect(find.text(ServicesCopy.demoLede), findsOneWidget);
      expect(find.text('Made with ', skipOffstage: false), findsOneWidget);
    });

    testWidgets(
      'every link in the top bar is a real anchor with the canonical address',
      (tester) async {
        await pumpSite(tester, size: kSizes['1280']!);
        final hrefs = tester
            .widgetList<Link>(find.byType(Link))
            .map((link) => link.uri.toString())
            .toSet();
        for (final path in <String>[
          '/',
          '/work/',
          '/services/',
          '/about/',
          '/cv/',
          '/contact/',
        ]) {
          expect(hrefs, contains(path));
        }
      },
    );

    testWidgets('outside links are anchors with the full https address', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!);
      // Home is long now, so the footer is only built once it is scrolled to.
      await scrollToBottom(tester);
      final hrefs = tester
          .widgetList<Link>(find.byType(Link))
          .map((link) => link.uri.toString())
          .toSet();
      expect(hrefs, contains('https://linkedin.com/in/sajonshrestha'));
      expect(hrefs, contains('mailto:sajonshrestha5@gmail.com'));
      expect(hrefs, contains('https://github.com/Saajonsayrest'));
    });

    testWidgets('the Fiverr link stays hidden until he confirms it', (
      tester,
    ) async {
      await pumpSite(tester, size: kSizes['1280']!);
      await scrollToBottom(tester);
      final hrefs = tester
          .widgetList<Link>(find.byType(Link))
          .map((link) => link.uri.toString());
      expect(hrefs.where((href) => href.contains('fiverr')), isEmpty);
      expect(SiteLinks.fiverrConfirmed, isFalse);
    });

    testWidgets('the tab title follows the page', (tester) async {
      await pumpSite(tester, size: kSizes['1280']!, location: '/about/');
      final title = tester.widget<Title>(find.byType(Title).last);
      expect(title.title, metaForPath('/about/')!.title);
    });
  });
}
