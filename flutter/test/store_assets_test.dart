import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';

// The pictures and icons that come from the public store listings: how large they are, what they
// weigh, and that nothing lies in the folders without being shown.

/// Pictures that are narrower than the rest, with the reason. A new one has to be 900 wide.
const Map<String, int> _narrow = <String, int>{
  // Not in any store. These are the only two pictures the client said yes to.
  'we-preach': 472,
  // The customer app as it was built then is no longer in the stores, so its picture cannot be
  // taken again larger, and all pictures of one project share one size.
  'classic-tech': 800,
};

/// Icons that no store has, or no longer has with this drawing. They keep the size they have.
const Set<String> _smallIcons = <String>{'assets/icons/we-preach.png'};

const int _mostPerPicture = 170 * 1000;
const int _mostPerIcon = 60 * 1000;
const int _mostForAllPictures = 1800 * 1000;

Future<(int, int)> _sizeOf(File file) async {
  final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
  final image = (await codec.getNextFrame()).image;
  final size = (image.width, image.height);
  image.dispose();
  codec.dispose();
  return size;
}

/// Every real file under [folder], without the hidden ones of the system.
List<File> _filesIn(String folder) =>
    Directory(folder)
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => !file.uri.pathSegments.last.startsWith('.'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

void main() {
  final pictures = _filesIn('assets/screenshots');
  final icons = _filesIn('assets/icons');

  test('there are pictures and icons to check', () {
    expect(pictures.length, greaterThan(10));
    expect(icons.length, greaterThan(5));
  });

  group('pictures', () {
    test('each one is a WebP under 170 KB, all together under 1.8 MB', () {
      var total = 0;
      for (final file in pictures) {
        final bytes = file.lengthSync();
        total += bytes;
        expect(file.path, endsWith('.webp'));
        expect(bytes, lessThan(_mostPerPicture), reason: file.path);
        final head = String.fromCharCodes(file.readAsBytesSync().take(12));
        expect(head, startsWith('RIFF'), reason: file.path);
        expect(head, endsWith('WEBP'), reason: file.path);
      }
      expect(total, lessThan(_mostForAllPictures));
    });

    test('each one has exactly the size its project says', () async {
      for (final project in projects) {
        for (final path in project.screenshots) {
          expect(await _sizeOf(File(path)), project.shotSize, reason: path);
        }
      }
    });

    test(
      'each one is 900 to 1080 wide, apart from the two projects named above',
      () {
        for (final project in projects) {
          if (project.screenshots.isEmpty) {
            continue;
          }
          final width = project.shotSize.$1;
          final narrow = _narrow[project.slug];
          if (narrow != null) {
            expect(width, narrow, reason: project.slug);
          } else {
            expect(width, inInclusiveRange(900, 1080), reason: project.slug);
          }
        }
      },
    );

    test('a poster is 9 by 16, the shape PosterShot draws', () {
      final posters = projects.where((project) => project.posters);
      expect(posters, isNotEmpty);
      for (final project in posters) {
        final (width, height) = project.shotSize;
        expect(width * 16, height * 9, reason: project.slug);
        // A card shows three posters side by side.
        expect(project.cardShots.length, greaterThanOrEqualTo(3));
      }
    });

    test('no project shows the same picture twice, or a picture of another project', () {
      final seen = <String>{};
      for (final project in projects) {
        for (final path in project.screenshots) {
          expect(seen.add(path), isTrue, reason: '$path is shown twice');
          expect(path, startsWith('assets/screenshots/${project.slug}/'));
        }
      }
    });
  });

  group('screens cut out for the hero phone', () {
    final screens = _filesIn('assets/reel');

    test(
      'each one is a WebP under 100 KB in the shape of that phone',
      () async {
        expect(screens, isNotEmpty);
        for (final file in screens) {
          expect(file.path, endsWith('.webp'));
          expect(file.lengthSync(), lessThan(100 * 1000), reason: file.path);
          final (width, height) = await _sizeOf(file);
          expect(width, greaterThanOrEqualTo(550), reason: file.path);
          expect(
            width / height,
            closeTo(1080 / 2346, 0.003),
            reason: file.path,
          );
        }
      },
    );

    test('each one is on the phone', () {
      final used = heroApps.map((app) => app.screen).toSet();
      for (final file in screens) {
        expect(used, contains(file.path));
      }
    });
  });

  group('icons', () {
    test('each one is a square of at least 512 pixels, under 60 KB', () async {
      for (final file in icons) {
        final (width, height) = await _sizeOf(file);
        expect(width, height, reason: '${file.path} is not square');
        expect(file.lengthSync(), lessThan(_mostPerIcon), reason: file.path);
        if (_smallIcons.contains(file.path)) {
          expect(
            width,
            192,
            reason: '${file.path} left the list of small ones',
          );
        } else {
          expect(width, greaterThanOrEqualTo(512), reason: file.path);
        }
      }
    });
  });

  test('every file in the two folders is shown somewhere on the site', () {
    final used = <String>{
      for (final project in <Project>[...projects, familyHome]) ...<String>[
        ?project.icon,
        ...project.screenshots,
      ],
      for (final listing in playListings) listing.icon,
    };
    for (final file in <File>[...pictures, ...icons]) {
      expect(used, contains(file.path), reason: '${file.path} is never used');
    }
  });
}
