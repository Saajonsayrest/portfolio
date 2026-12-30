import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/design/typography.dart';
import 'package:sajon_portfolio/widgets/screen_shot.dart';

// A printing press, not a check: draws the poster cards of the Work page from real screens of the
// apps, one title and one line over each. It does nothing unless it is asked:
//
//   flutter test test/look/posters_test.dart --update-goldens --dart-define=POSTERS=yes
//   for f in assets/posters/*.png assets/screenshots/smartsikshya/*.png; do cwebp -q 86 $f -o ${f%.png}.webp && rm $f; done

/// Name of the file, the screen, the colour of the app, the title and the line under it.
typedef _Poster = (String, String, int, String, String);

const String _shots = 'assets/screenshots';
const String _cut = 'assets/posters/source';

const List<_Poster> _posters = <_Poster>[
  (
    'wipray-home',
    '$_shots/wipray/home.webp',
    0xFF00786D,
    'Start the day here',
    'A daily quote and quick actions.',
  ),
  (
    'wipray-explore',
    '$_shots/wipray/explore.webp',
    0xFF00786D,
    'One place to explore',
    'Audio, videos, shorts and blogs.',
  ),
  (
    'we-preach-home',
    '$_shots/we-preach/home.webp',
    0xFFC8193D,
    'Watch what is new',
    'A featured video and today’s trending.',
  ),
  (
    'we-preach-topics',
    '$_shots/we-preach/topics.webp',
    0xFFC8193D,
    'Sermons by topic',
    'Topics and curated playlists.',
  ),
  (
    'classic-customer',
    '$_shots/classic-tech/customer-home.webp',
    0xFF0B5F31,
    'Classic Tech',
    'Internet, TV, router, payment and support.',
  ),
  (
    'classic-carotv',
    '$_shots/classic-tech/caro-tv-home.webp',
    0xFF0B5F31,
    'Caro TV',
    'Live TV channels on the phone.',
  ),
  (
    'classic-player',
    '$_shots/classic-tech/caro-tv-player.webp',
    0xFF0B5F31,
    'Watch and switch',
    'The player sits over the channel list.',
  ),
  (
    'classic-payment',
    '$_cut/tech-payment.png',
    0xFF0B5F31,
    'Pay the bill',
    'Card, ConnectIPS or eSewa.',
  ),
  (
    'classic-engine-customer',
    '$_cut/engine-customer.png',
    0xFF0B5F31,
    'Every ticket',
    'The problem, the branch and the plan.',
  ),
  (
    'classic-engine-close',
    '$_cut/engine-close.png',
    0xFF0B5F31,
    'Close the job',
    'Problem, note and the stock used.',
  ),
  (
    'classic-dealer-home',
    '$_cut/dealer-home.png',
    0xFF0B5F31,
    'Dealer Partner',
    'Balance, reward points and new leads.',
  ),
  (
    'classic-dealer-rewards',
    '$_cut/dealer-rewards.png',
    0xFF0B5F31,
    'Reward points',
    'Points for every sales lead.',
  ),
  (
    'family-order',
    '$_cut/family-order.png',
    0xFF2449B8,
    'Start an order',
    'Search a title or scan its ISBN.',
  ),
  (
    'family-orders',
    '$_cut/family-orders.png',
    0xFF2449B8,
    'Follow every order',
    'Status and commission in one list.',
  ),
  (
    'family-items',
    '$_cut/family-items.png',
    0xFF2449B8,
    'Check the books',
    'Quantities, prices and stock.',
  ),
  (
    'jeewit-home',
    '$_cut/jeewit-home.png',
    0xFF0A6A8C,
    'Good morning',
    'Daily reading and topics, in Nepali.',
  ),
  (
    'jeewit-chapter',
    '$_cut/jeewit-chapter.png',
    0xFF0A6A8C,
    'Read with ease',
    'Chapters in clear Nepali text.',
  ),
  (
    'jeewit-library',
    '$_cut/jeewit-library.png',
    0xFF0A6A8C,
    'Watch and learn',
    'Videos, lessons and sermons.',
  ),
  // In the light look of the other SmartSikshya posters of the store.
  (
    'smartsikshya-home',
    '$_cut/smartsikshya-home.png',
    0xFF4A8707,
    'Everything for school',
    'Homework, bus route, fees and classes.',
  ),
];

void main() {
  if (const String.fromEnvironment('POSTERS') != 'yes') {
    test('nothing to draw', () {});
    return;
  }
  for (final (name, screen, colour, title, line) in _posters) {
    testWidgets(name, (tester) async {
      debugDisableShadows = false;
      try {
        tester.view.physicalSize = const Size(900, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final image = FileImage(File(screen));
        late double ratio;
        await tester.runAsync(() async {
          final bytes = await File(screen).readAsBytes();
          final decoded = await decodeImageFromList(bytes);
          ratio = decoded.width / decoded.height;
        });
        // The picture is loaded before the card asks for it.
        await tester.pumpWidget(const MaterialApp(home: SizedBox()));
        await tester.runAsync(
          () => precacheImage(image, tester.element(find.byType(SizedBox))),
        );
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(SiteColors.light),
            // Laid out at half the size of the file and scaled up, so text and picture stay
            // sharp on a sharp screen.
            home: RepaintBoundary(
              key: const ValueKey<String>('poster'),
              child: FittedBox(
                child: SizedBox(
                  width: 450,
                  height: 800,
                  child: Material(
                    child: _Card(
                      image: image,
                      ratio: ratio,
                      colour: Color(colour),
                      title: title,
                      line: line,
                      light: name.startsWith('smartsikshya'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byKey(const ValueKey<String>('poster')),
          // The school card stands among the screenshots of its project, which are posters too.
          matchesGoldenFile(
            name == 'smartsikshya-home'
                ? '../../assets/screenshots/smartsikshya/home.png'
                : '../../assets/posters/$name.png',
          ),
        );
      } finally {
        debugDisableShadows = true;
      }
    });
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.image,
    required this.ratio,
    required this.colour,
    required this.title,
    required this.line,
    required this.light,
  });

  final ImageProvider image;
  final double ratio;
  final Color colour;
  final String title;
  final String line;
  final bool light;

  @override
  Widget build(BuildContext context) {
    const room = 610.0;
    var width = 320.0;
    while (PhoneBody.heightFor(width, ratio) > room) {
      width -= 2;
    }
    final words = light ? SiteColors.ink : Colors.white;
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: light ? const Color(0xFFEFF4E6) : null,
          gradient: light
              ? null
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Color.lerp(colour, Colors.white, 0.08)!,
                    colour,
                    Color.lerp(colour, Colors.black, 0.35)!,
                  ],
                ),
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: <Widget>[
            Positioned(
              left: -160,
              right: -160,
              top: 380,
              height: 770,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: light ? colour : Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              left: 26,
              right: 26,
              top: 40,
              child: Column(
                children: <Widget>[
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title,
                      maxLines: 1,
                      style: displayStyle(size: 38, color: words),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    line,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Figtree',
                      fontSize: 21,
                      height: 1.35,
                      color: words,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 26,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(width * 0.15),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x55000000),
                        blurRadius: 36,
                        offset: Offset(0, 18),
                      ),
                    ],
                  ),
                  child: PhoneBody(
                    width: width,
                    ratio: ratio,
                    child: Image(
                      image: image,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
