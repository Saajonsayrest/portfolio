import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/content/site.dart';
import 'package:sajon_portfolio/content/voice_rules.dart';

const Set<String> _briefTypes = <String>{
  'new-app',
  'migration',
  'fix',
  'media',
  'payments',
  'release',
  'other',
};
const Set<String> _tags = <String>{
  'flutter',
  'kotlin',
  'react-native',
  'media',
  'payments',
};

void main() {
  group('structure', () {
    test('has seven projects, eleven Play listings and six services', () {
      expect(projects.length, 7);
      // Seventeen listings with the seven of SmartSikshya.
      expect(playListings.length, 11);
      expect(services.length, 6);
    });

    test('every project slug is unique', () {
      final slugs = projects.map((project) => project.slug).toList();
      expect(slugs.toSet().length, slugs.length);
    });

    test('the four featured projects are WiPray, We Preach, Classic Tech and SmartSikshya, in that order', () {
      expect(featuredProjects.map((project) => project.slug).toList(), <String>[
        'wipray',
        'we-preach',
        'classic-tech',
        'smartsikshya',
      ]);
    });

    test('every service names real project slugs as proof', () {
      for (final service in services) {
        expect(service.proof, isNotEmpty, reason: service.id);
        for (final slug in service.proof) {
          expect(
            projectBySlug(slug),
            isNotNull,
            reason: '${service.id} points at $slug',
          );
        }
      }
    });

    test('service ids are unique and every brief type is one the Contact page knows', () {
      expect(
        services.map((service) => service.id).toSet().length,
        services.length,
      );
      for (final service in services) {
        expect(_briefTypes, contains(service.briefType), reason: service.id);
      }
      for (final project in projects) {
        expect(_briefTypes, contains(project.briefType), reason: project.slug);
      }
    });

    test('filter tags are from the known set', () {
      for (final project in projects) {
        expect(project.tags, isNotEmpty, reason: project.slug);
        for (final tag in project.tags) {
          expect(_tags, contains(tag), reason: '${project.slug} uses $tag');
        }
      }
    });

    test('the Work filter terms are in the plan: wipray is flutter, media and payments', () {
      expect(projectBySlug('wipray')!.tags, <String>[
        'flutter',
        'media',
        'payments',
      ]);
      expect(projectBySlug('luminate')!.tags, <String>[
        'react-native',
        'media',
      ]);
    });
  });

  group('assets', () {
    final paths = <String>{
      for (final project in projects) ...<String>[
        if (project.icon != null) project.icon!,
        ...project.screenshots,
      ],
      for (final listing in playListings) listing.icon,
    };

    test('every asset path points at a file on disk', () {
      expect(paths, isNotEmpty);
      for (final path in paths) {
        expect(File(path).existsSync(), isTrue, reason: '$path is missing');
      }
    });

    test('every screenshot has the size its project says', () async {
      for (final project in projects) {
        for (final path in project.screenshots) {
          final codec = await ui.instantiateImageCodec(
            File(path).readAsBytesSync(),
          );
          final image = (await codec.getNextFrame()).image;
          expect((image.width, image.height), project.shotSize, reason: path);
          image.dispose();
          codec.dispose();
        }
      }
    });

    test('a card leads with screens of its own project', () {
      for (final project in projects) {
        expect(project.screenshots, containsAll(project.cardShots));
        if (project.featured) {
          expect(project.cardShots.length, greaterThan(1));
        }
      }
    });

    test('every screenshot folder is declared in pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final path in paths.where(
        (path) => path.contains('/screenshots/'),
      )) {
        final folder = path.substring(0, path.lastIndexOf('/') + 1);
        expect(pubspec, contains(folder), reason: '$folder is not declared');
      }
    });

    test('the CV file the site links to is in web/', () {
      expect(File('web${site.cvFile}').existsSync(), isTrue);
    });
  });

  group('links', () {
    final urls = <String>[
      site.url,
      SiteLinks.linkedin,
      SiteLinks.github,
      SiteLinks.upwork,
      SiteLinks.fiverr,
      site.whatsappUrl,
      for (final role in experience)
        if (role.companyUrl != null) role.companyUrl!,
      for (final project in projects)
        if (project.link != null) project.link!.url,
      for (final listing in playListings) listing.url,
      education.schoolUrl,
      education.universityUrl,
    ];

    test('every address is https', () {
      for (final url in urls) {
        expect(Uri.parse(url).scheme, 'https', reason: url);
      }
    });

    test('the email is a plain address, shown as a mailto link in the app', () {
      expect(site.email, matches(RegExp(r'^[^@\s]+@[^@\s]+\.[a-z]+$')));
    });
  });

  group('voice rules (plan/05-copy.md)', () {
    test('no banned word or mark in any fact string', () {
      final problems = <String>[];
      for (final text in allProfileStrings()) {
        for (final problem in voiceProblems(text)) {
          problems.add('$problem in "$text"');
        }
      }
      expect(problems, isEmpty);
    });

    test('the checker itself catches what it should', () {
      expect(
        voiceProblems('We leverage a robust, seamless approach; truly!'),
        hasLength(5),
      );
      expect(voiceProblems('A long dash — here'), contains('em dash'));
      expect(voiceProblems('Range 2022 – 2023'), contains('en dash'));
      expect(voiceProblems('Note: this'), contains('colon inside a sentence'));
      expect(voiceProblems('Not just fast, but also cheap'), isNotEmpty);
      expect(voiceProblems('Webpoint Solutions in Kathmandu'), isEmpty);
      expect(
        voiceProblems('I build Flutter apps. Some are on Google Play.'),
        isEmpty,
      );
    });
  });

  group('copy (plan/05-copy.md)', () {
    test('no banned word or mark in any sentence of copy.dart', () {
      final problems = <String>[];
      for (final text in allCopyStrings()) {
        for (final problem in voiceProblems(text)) {
          problems.add('$problem in "$text"');
        }
      }
      expect(problems, isEmpty);
    });

    test('every route has a title of 60 characters at most and a description of 155 at most', () {
      for (final route in siteRoutes) {
        expect(
          route.title.length,
          lessThanOrEqualTo(60),
          reason: '${route.path} title',
        );
        expect(
          route.description,
          isNotEmpty,
          reason: '${route.path} has no description',
        );
        expect(
          route.description.length,
          lessThanOrEqualTo(155),
          reason: '${route.path} description',
        );
        expect(voiceProblems(route.description), isEmpty, reason: route.path);
      }
    });

    test('descriptions are different on every route', () {
      final descriptions = siteRoutes
          .map((route) => route.description)
          .toList();
      expect(descriptions.toSet().length, descriptions.length);
    });

    test('the headline says the same in every split', () {
      const headline = 'I build your app, from first call to app store.';
      expect(HomeCopy.headline, headline);
      expect(HomeCopy.heroWide.join(' '), headline);
      expect(HomeCopy.heroLines.join(' '), headline);
    });

    test('there are short words for every project and every service', () {
      expect(HomeCopy.cards.keys.toSet(), <String>{
        for (final project in projects) project.slug,
        familyHome.slug,
      });
      expect(HomeCopy.services.keys.toSet(), <String>{
        for (final service in services) service.id,
      });
    });

    test('a card states only what the profile states', () {
      for (final project in projects) {
        final fact = HomeCopy.cards[project.slug]!.fact;
        final installs = project.installs;
        final status = project.status;
        if (installs != null) {
          // '110,000+ across four listings' is shortened to '110,000+ installs'.
          expect(
            fact,
            '${installs.split(' ').first} installs',
            reason: project.slug,
          );
        } else if (status != null) {
          expect(fact.toLowerCase(), contains('not released yet'));
        } else {
          expect(fact, isNot(contains('installs')), reason: project.slug);
        }
      }
    });

    test('every project has a "Need something like this?" line', () {
      for (final project in projects) {
        expect(
          CaseCopy.needLines[project.slug],
          isNotNull,
          reason: project.slug,
        );
      }
      expect(CaseCopy.needLines.length, projects.length);
    });

    test('the hero phone shows a few apps once, each with a real screen', () {
      expect(
        heroApps.map((app) => app.slug).toSet(),
        hasLength(heroApps.length),
      );
      // The visitor scrolls through all of them before the page goes on.
      expect(heroApps.length, inInclusiveRange(4, 8));
      // The line on the card names apps that are really on the phone, and not all of them.
      expect(HomeCopy.reelHint, endsWith(' and more'));
      final named = HomeCopy.reelHint.replaceFirst(' and more', '').split(', ');
      expect(named.length, lessThan(heroApps.length));
      expect(heroApps.map((app) => app.name), containsAll(named));
      for (final app in heroApps) {
        final project = app.slug == familyHome.slug
            ? familyHome
            : projectBySlug(app.slug)!;
        // A poster has a phone of its own in it, so only its screen can be on this phone.
        if (project.posters) {
          expect(app.screen, startsWith('assets/reel/${app.slug}'));
        }
        expect(app.fact, isNot(contains('null')), reason: app.slug);
        expect(File(app.screen).existsSync(), isTrue, reason: app.screen);
        expect(File(app.icon).existsSync(), isTrue, reason: app.icon);
        // An app that is not out yet says so on the first screen too.
        if (project.status != null) {
          expect(app.fact.toLowerCase(), contains('not released yet'));
        }
      }
    });

    test(
      'every service has its short line, and the demo phone four brands',
      () {
        expect(ServicesCopy.short.keys.toSet(), <String>{
          for (final service in services) service.id,
        });
        expect(PhoneCopy.brandNames.length, 4);
      },
    );

    test('the Work filters use only known tags', () {
      for (final (label, term) in WorkCopy.filters) {
        expect(label, isNotEmpty);
        expect(term.isEmpty || _tags.contains(term), isTrue, reason: label);
      }
    });

    test('process, FAQ and reply time stay empty until Sajon answers plan/07-questions.md', () {
      // This test is meant to fail the day someone fills one in without removing it on purpose.
      expect(ProcessCopy.steps, isEmpty);
      expect(FaqCopy.items, isEmpty);
      expect(ContactCopy.replyTime, isEmpty);
    });
  });

  group('facts match src/data/profile.ts', () {
    final source = File('../src/data/profile.ts');

    test('every sentence and label in profile.ts appears word for word in the Dart content', () {
      if (!source.existsSync()) {
        markTestSkipped('../src/data/profile.ts is not in this checkout');
        return;
      }
      // Single quoted literals, with comments removed first.
      final text = source
          .readAsLinesSync()
          .map((line) => line.replaceFirst(RegExp(r'\s//.*$'), ''))
          .where(
            (line) =>
                !line.trimLeft().startsWith('//') &&
                !line.trimLeft().startsWith('*') &&
                !line.trimLeft().startsWith('/**'),
          )
          .join('\n');
      final literals = RegExp(r"'([^'\n]+)'")
          .allMatches(text)
          .map((match) => match.group(1)!)
          .where((value) => value.length >= 12)
          .where(
            (value) =>
                !value.startsWith('/') &&
                !value.startsWith('#') &&
                !value.startsWith('http'),
          )
          // Slugs such as `classic-tech` are ids, not visible text.
          .where((value) => !RegExp(r'^[a-z0-9-]+$').hasMatch(value))
          .toSet();
      expect(
        literals.length,
        greaterThan(100),
        reason: 'the literal scan found too little',
      );

      final have = allProfileStrings().toSet();
      final missing = literals.where((value) => !have.contains(value)).toList();
      expect(
        missing,
        isEmpty,
        reason: 'in profile.ts but not in the Dart content (or changed)',
      );
    });
  });
}
