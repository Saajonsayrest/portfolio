import 'dart:ui' show PointerDeviceKind, SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/content/voice_rules.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/pages/services/services_stage.dart';
import 'package:sajon_portfolio/pages/services/stage_ground.dart';
import 'package:sajon_portfolio/pages/services/stage_pills.dart';
import 'package:sajon_portfolio/pages/services/stage_tabs.dart';
import 'package:sajon_portfolio/pages/services/stage_tour.dart';
import 'package:sajon_portfolio/pages/services/stage_words.dart';
import 'package:sajon_portfolio/pages/shared/cta_band.dart';
import 'package:sajon_portfolio/pages/shared/faq_block.dart';
import 'package:sajon_portfolio/pages/shared/process_block.dart';
import 'package:sajon_portfolio/shell/bottom_bar.dart';
import 'package:sajon_portfolio/shell/top_bar.dart';
import 'package:sajon_portfolio/showcase/studio_clock.dart';
import 'package:sajon_portfolio/showcase/studio_phone.dart';
import 'package:sajon_portfolio/showcase/studio_pieces.dart';
import 'package:sajon_portfolio/showcase/studio_widgets.dart';
import 'package:sajon_portfolio/widgets/pinned_steps.dart';
import 'package:sajon_portfolio/widgets/pop_from.dart';
import 'package:sajon_portfolio/widgets/pressable.dart';
import 'package:sajon_portfolio/widgets/site_link.dart';
import 'package:sajon_portfolio/widgets/stretch_title.dart';

import 'support/pump_site.dart';

// The Services page: one stage with a live phone and six services to pick from.

const Size _phone = Size(390, 844);
const Size _tablet = Size(820, 1180);
const Size _laptop = Size(1440, 900);
const Size _onItsSide = Size(844, 390);

/// One size for each way in which the stage is laid out.
const Map<String, Size> _layouts = <String, Size>{
  'phone': _phone,
  'phone on its side': _onItsSide,
  'small phone on its side': Size(568, 320),
  'tablet': _tablet,
  'laptop': _laptop,
};

Future<GoRouter> _pump(
  WidgetTester tester, {
  required Size size,
  bool light = true,
  String location = '/services/',
  bool settle = true,
}) => pumpSite(
  tester,
  size: size,
  location: location,
  light: light,
  settle: settle,
);

StageModel _model(WidgetTester tester) =>
    tester.widget<StageGround>(find.byType(StageGround)).model;

/// The name of service [index], in the list or in the row of pills.
Finder _tab(WidgetTester tester, int index) =>
    find.byKey(_model(tester).rows[index]);

/// Picks a service the way a visitor does. On a very low window the names are under its edge, and a
/// name in the row of pills first has to be pushed into the window.
Future<void> _pick(WidgetTester tester, int index, {bool settle = true}) async {
  final tab = _tab(tester, index);
  final bar = find.byType(BottomBar);
  final edge = bar.evaluate().isEmpty
      ? tester.view.physicalSize.height
      : tester.getRect(bar).top;
  final under = tester.getRect(tab).bottom + 8 - edge;
  if (under > 0) {
    _page(tester).jumpTo(_page(tester).pixels + under);
    await tester.pump();
  }
  if (find.byType(StagePills).evaluate().isNotEmpty) {
    final row = tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(StagePills),
            matching: find.byType(Scrollable),
          ),
        )
        .position;
    await row.ensureVisible(tester.renderObject(tab), alignment: 0.5);
    await tester.pump();
  }
  await tester.tap(tab);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Lets the time run in the steps of a real screen.
Future<void> _run(WidgetTester tester, Duration time) async {
  const frame = Duration(milliseconds: 20);
  for (var left = time; left > Duration.zero; left -= frame) {
    await tester.pump(frame);
  }
}

/// Lets the stage move by itself in this test, the way it does for a visitor.
void _letItMove() {
  studioHoldStill = false;
  addTearDown(() => studioHoldStill = true);
}

DemoScene _scene(WidgetTester tester) =>
    tester.widget<StudioPhone>(find.byType(StudioPhone)).scene;

Color _ground(WidgetTester tester) => tester
    .widget<Ground>(
      find.descendant(
        of: find.byType(StageGround),
        matching: find.byType(Ground),
      ),
    )
    .color;

/// Where [box] is drawn, with every turn and size on the way.
Rect _drawn(RenderBox box) =>
    MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);

List<RenderBox> _boxes(WidgetTester tester, Finder finder) => <RenderBox>[
  for (final element in finder.evaluate()) element.renderObject! as RenderBox,
];

/// The pieces around the phone.
Finder get _pieces => find.descendant(
  of: find.byType(StudioPieces),
  matching: find.byType(GestureDetector),
);

/// The words of the picked service that are on the screen.
Finder get _words => find.byType(StageWords);

ScrollPosition _page(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

void main() {
  // A tap that misses is a mistake and not a warning.
  WidgetController.hitTestWarningShouldBeFatal = true;

  group('what the page says', () {
    for (final MapEntry(key: name, value: size) in _layouts.entries) {
      testWidgets('one title of the first level on a $name', (tester) async {
        await _pump(tester, size: size);
        final titles = tester.widgetList<Semantics>(
          find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.headingLevel == 1,
          ),
        );
        expect(titles, hasLength(1));
        expect(
          tester
              .widget<StretchTitle>(
                find.descendant(
                  of: find.byType(ServicesStage),
                  matching: find.byType(StretchTitle),
                ),
              )
              .lines
              .join(' '),
          ServicesCopy.demoTitle,
        );
        // It is clear that these are small demos and not the apps of a client.
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Text &&
                (w.data == ServicesCopy.demoLede ||
                    w.data == ServicesCopy.demoNote),
          ),
          findsOneWidget,
        );
      });

      testWidgets('all six names on a $name, and the words of one', (
        tester,
      ) async {
        await _pump(tester, size: size);
        for (final service in services) {
          expect(find.text(stageName(service)), findsOneWidget);
        }
        expect(_words, findsOneWidget);
        expect(
          find.text(ServicesCopy.short[services.first.id]!),
          findsOneWidget,
        );
      });
    }

    test('every service has short words, and they follow the voice rules', () {
      expect(
        ServicesCopy.short.keys.toSet(),
        services.map((service) => service.id).toSet(),
      );
      for (final words in <String>[
        ServicesCopy.demoTitle,
        ServicesCopy.demoLede,
        ServicesCopy.demoNote,
        ServicesCopy.start,
        ServicesCopy.pauseTour,
        ServicesCopy.playTour,
        ...ServicesCopy.short.values,
      ]) {
        expect(voiceProblems(words), isEmpty, reason: words);
        expect(allCopyStrings(), contains(words));
      }
    });

    testWidgets('after the stage comes only the last band', (tester) async {
      await pumpFullPage(tester, width: 1280, location: '/services/');
      expect(find.byType(CtaBand), findsOneWidget);
      // These two draw nothing while they have no words.
      expect(tester.getSize(find.byType(ProcessBlock)).height, 0);
      expect(tester.getSize(find.byType(FaqBlock)).height, 0);
      expect(
        tester.getRect(find.byType(CtaBand)).top,
        greaterThanOrEqualTo(tester.getRect(find.byType(ServicesStage)).bottom),
      );
    });

    testWidgets(
      'the block fills every normal window, and not a very tall one',
      (tester) async {
        double heightAt(Size size) =>
            tester.getSize(find.byType(StageGround)).height;
        for (final MapEntry(key: name, value: size) in <String, Size>{
          for (final entry in kDevices.entries)
            // A phone has its words under the first screen, see below.
            if (entry.value.shortestSide >= 700) entry.key: entry.value,
          'tall tablet': const Size(912, 1368),
          'wide screen': const Size(3440, 1440),
        }.entries) {
          await _pump(tester, size: size);
          // On the lowest laptop window the words and the smallest phone need a little more.
          expect(
            heightAt(size),
            inInclusiveRange(size.height, size.height + 40),
            reason: name,
          );
        }
        for (final size in const <Size>[Size(2160, 3840), Size(1280, 20000)]) {
          await _pump(tester, size: size);
          final block = tester.getRect(find.byType(ServicesStage));
          final phone = tester.getRect(find.byType(StudioPhone));
          expect(block.height, lessThan(1900), reason: '$size');
          // The air over and under the content is the same calm amount.
          expect(block.bottom - phone.bottom, lessThan(320), reason: '$size');
          expect(find.byType(CtaBand), findsOneWidget);
        }
      },
    );
  });

  group('picking a service', () {
    for (final light in <bool>[true, false]) {
      for (final MapEntry(key: name, value: size) in _layouts.entries) {
        testWidgets(
          'changes the phone, the colour and the words together and moves '
          'nothing, $name, ${light ? 'light' : 'dark'}',
          (tester) async {
            await _pump(tester, size: size, light: light);
            // The page itself can have scrolled to the names, or to the step of the picked one. The
            // whole box scrolls with the page, and what is held in it goes down by as much.
            Rect placeOf(Type part) => tester
                .getRect(find.byType(part))
                .translate(0, _page(tester).pixels);
            Rect heldPlaceOf(Type part) => placeOf(part).translate(
              0,
              -tester.allRenderObjects.whereType<RenderPinned>().first.shift,
            );
            final phone = heldPlaceOf(StudioPhone);
            final block = placeOf(ServicesStage);
            final page = tester.element(find.byType(ServicesStage));
            final colours = <Color>{};
            for (final i in <int>[1, 2, 3, 4, 5, 0]) {
              await _pick(tester, i);
              final service = services[i];
              expect(_scene(tester), DemoScene.values[i]);
              expect(_ground(tester), stageGroundOf(page, i));
              expect(find.text(ServicesCopy.short[service.id]!), findsOne);
              expect(_words, findsOneWidget);
              expect(
                (heldPlaceOf(StudioPhone).topLeft - phone.topLeft).distance,
                lessThan(0.1),
              );
              expect(
                (heldPlaceOf(StudioPhone).bottomRight - phone.bottomRight)
                    .distance,
                lessThan(0.1),
              );
              expect(placeOf(ServicesStage), block);
              colours.add(_ground(tester));
            }
            expect(colours, hasLength(services.length));
          },
        );
      }
    }

    testWidgets('by day the old colour stays under the new one until it is '
        'covered', (tester) async {
      await _pump(tester, size: _laptop);
      final page = tester.element(find.byType(ServicesStage));
      final (old, next) = (stageGroundOf(page, 0), stageGroundOf(page, 1));
      Color middleOf(Finder box) {
        final gradient =
            (tester.widget<DecoratedBox>(box).decoration as BoxDecoration)
                .gradient!;
        return gradient.colors.first;
      }

      final tapped = tester.getRect(_tab(tester, 1));
      await _pick(tester, 1, settle: false);
      await tester.pump(const Duration(milliseconds: 100));
      final sheets = find.descendant(
        of: find.byType(StageGround),
        matching: find.byWidgetPredicate(
          (w) => w is ClipRRect && w.clipper is PopFrom,
        ),
      );
      expect(sheets, findsOneWidget);
      final coloured = find.descendant(
        of: find.byType(StageGround),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).gradient != null,
        ),
      );
      final shown = <Color>[
        for (final element in coloured.evaluate())
          middleOf(find.byElementPredicate((e) => e == element)),
      ];
      expect(shown, contains(groundLight(old).colors.first));
      expect(shown, contains(groundLight(next).colors.first));

      // The sheet grows out of the place where the name was tapped. The name itself moves up.
      final clip = tester.widget<ClipRRect>(sheets).clipper! as PopFrom;
      final block = tester.getRect(sheets);
      final grown = clip.getClip(block.size).outerRect.shift(block.topLeft);
      expect(grown.width, lessThan(block.width));
      expect(grown.height, lessThan(block.height));
      expect(grown.contains(tapped.center), isTrue, reason: '$grown $tapped');

      await tester.pumpAndSettle();
      expect(sheets, findsNothing);
    });

    testWidgets('at night no sheet runs over the block', (tester) async {
      await _pump(tester, size: _laptop, light: false);
      await _pick(tester, 1, settle: false);
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.descendant(
          of: find.byType(StageGround),
          matching: find.byWidgetPredicate(
            (w) => w is ClipRRect && w.clipper is PopFrom,
          ),
        ),
        findsNothing,
      );
      await tester.pumpAndSettle();
    });

    for (final size in <Size>[_laptop, _phone]) {
      testWidgets('three quick picks end with the last one, '
          '${size.width.toInt()} wide', (tester) async {
        await _pump(tester, size: size);
        for (final i in <int>[2, 1, 3]) {
          await _pick(tester, i, settle: false);
          await tester.pump(const Duration(milliseconds: 90));
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_scene(tester), DemoScene.pay);
        expect(_words, findsOneWidget);
        expect(find.text(ServicesCopy.short['payments']!), findsOneWidget);
      });
    }

    testWidgets('an address with an id opens with that service', (
      tester,
    ) async {
      final router = await _pump(
        tester,
        size: _laptop,
        location: '/services/#payments',
      );
      expect(_scene(tester), DemoScene.pay);
      expect(find.text(ServicesCopy.short['payments']!), findsOneWidget);
      router.go('/services/#release');
      await tester.pumpAndSettle();
      expect(_scene(tester), DemoScene.release);
    });

    testWidgets('an id that does not exist opens with the first one', (
      tester,
    ) async {
      await _pump(tester, size: _laptop, location: '/services/#nothing');
      expect(_scene(tester), DemoScene.build);
      expect(tester.takeException(), isNull);
    });

    testWidgets('with reduced motion everything is there at once', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      _letItMove();
      await _pump(tester, size: _laptop);
      expect(find.byType(TourButton), findsNothing);
      final at = tester.getRect(_tab(tester, 4));
      await _pick(tester, 5, settle: false);
      expect(_scene(tester), DemoScene.brands);
      expect(
        find.descendant(
          of: find.byType(StageGround),
          matching: find.byWidgetPredicate(
            (w) => w is ClipRRect && w.clipper is PopFrom,
          ),
        ),
        findsNothing,
      );
      final moved = tester.getRect(_tab(tester, 4));
      expect(moved, isNot(at), reason: 'the names made room at once');
      await tester.pumpAndSettle();
      expect(tester.getRect(_tab(tester, 4)), moved);
    });
  });

  group('the links are real', () {
    final paths = siteRoutes.map((route) => route.path).toSet();

    for (final size in <Size>[_phone, _laptop]) {
      testWidgets('${size.width.toInt()} wide', (tester) async {
        await _pump(tester, size: size);
        for (final (i, service) in services.indexed) {
          await _pick(tester, i);
          final links = <String, String>{
            for (final link in tester.widgetList<SiteLink>(
              find.descendant(of: _words, matching: find.byType(SiteLink)),
            ))
              link.href: link.semanticLabel ?? '',
          };
          expect(links.keys, <String>[
            for (final slug in service.proof) projectBySlug(slug)!.path,
            '$contactPath?type=${service.briefType}',
          ]);
          for (final slug in service.proof) {
            final app = projectBySlug(slug)!;
            expect(paths, contains(app.path));
            if (app.status != null) {
              expect(links[app.path], contains(app.status));
            }
          }
          expect(paths, contains(contactPath));
        }
      });

      testWidgets('We Preach always says that it is not released, '
          '${size.width.toInt()} wide', (tester) async {
        await _pump(tester, size: size);
        final status = projectBySlug('we-preach')!.status!;
        expect(status, 'In development, not released yet');
        for (final (i, service) in services.indexed) {
          if (!service.proof.contains('we-preach')) {
            continue;
          }
          await _pick(tester, i);
          // A narrow place breaks the line after the comma.
          expect(
            find.byWidgetPredicate(
              (w) => w is Text && w.data?.replaceAll('\n', ' ') == status,
            ),
            findsOneWidget,
            reason: service.id,
          );
        }
      });
    }

    testWidgets('the link starts a project of this kind', (tester) async {
      final router = await _pump(tester, size: _laptop);
      await _pick(tester, 3);
      await tester.tap(find.text(ServicesCopy.start));
      await settleAfterLink(tester);
      expect(locationOf(router), contains('type=payments'));
    });
  });

  group('the keyboard', () {
    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    /// Tab, until the names of the services have the focus.
    Future<void> toTabs(WidgetTester tester) async {
      for (var i = 0; i < 20; i++) {
        await press(tester, LogicalKeyboardKey.tab);
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused?.findAncestorWidgetOfExactType<StageTabs>() != null) {
          return;
        }
      }
      fail('the names never got the focus');
    }

    for (final size in <Size>[_laptop, _phone]) {
      testWidgets('the arrow keys, Home and End pick, ${size.width.toInt()} '
          'wide', (tester) async {
        await _pump(tester, size: size);
        await toTabs(tester);
        for (final (key, index) in const <(LogicalKeyboardKey, int)>[
          (LogicalKeyboardKey.arrowDown, 1),
          (LogicalKeyboardKey.arrowRight, 2),
          (LogicalKeyboardKey.arrowUp, 1),
          (LogicalKeyboardKey.end, 5),
          (LogicalKeyboardKey.arrowDown, 0),
          (LogicalKeyboardKey.arrowLeft, 5),
          (LogicalKeyboardKey.home, 0),
        ]) {
          await press(tester, key);
          expect(_scene(tester), DemoScene.values[index]);
          // The focus goes along, so the next key works.
          final focused = FocusManager.instance.primaryFocus!.context!;
          expect(
            find.descendant(
              of: _tab(tester, index),
              matching: find.byElementPredicate((e) => e == focused),
            ),
            findsOneWidget,
          );
        }
      });
    }

    testWidgets('Tab stops once on the names, then on the words, then goes '
        'through the phone in one run', (tester) async {
      await _pump(tester, size: _laptop);
      await _pick(tester, 2);
      await toTabs(tester);
      final stops = <String>[];
      for (var i = 0; i < 24; i++) {
        final focused = FocusManager.instance.primaryFocus!.context!;
        stops.add(switch (focused) {
          _ when focused.findAncestorWidgetOfExactType<StageTabs>() != null =>
            'names',
          _ when focused.findAncestorWidgetOfExactType<StageWords>() != null =>
            'words',
          _ when focused.findAncestorWidgetOfExactType<StudioPhone>() != null =>
            'phone',
          _ => 'other',
        });
        await press(tester, LogicalKeyboardKey.tab);
      }
      expect(stops.where((stop) => stop == 'names'), hasLength(1));
      // Two apps and the link that starts a project.
      expect(stops.where((stop) => stop == 'words'), hasLength(3));
      // Pause, the small player, seek, three qualities and the network.
      expect(stops.where((stop) => stop == 'phone'), hasLength(7));
      final runs = <String>[
        for (final (i, stop) in stops.indexed)
          if (i == 0 || stops[i - 1] != stop) stop,
      ];
      expect(runs.take(4), <String>['names', 'words', 'phone', 'other']);
    });

    testWidgets('the pieces beside the phone are no stops', (tester) async {
      await _pump(tester, size: _laptop);
      for (var i = 0; i < services.length; i++) {
        await _pick(tester, i);
        expect(
          find.descendant(
            of: find.byType(StudioPieces),
            matching: find.byType(Pressable),
          ),
          findsNothing,
        );
      }
    });
  });

  group('a screen reader', () {
    for (final size in <Size>[_laptop, _phone]) {
      testWidgets('hears six tabs and the full text of the picked one, '
          '${size.width.toInt()} wide', (tester) async {
        final semantics = tester.ensureSemantics();
        await _pump(tester, size: size);
        for (final (i, service) in services.indexed) {
          await _pick(tester, i);
          final bar = find.semantics.byPredicate(
            (node) => node.role == SemanticsRole.tabBar,
          );
          expect(bar, findsOne);
          final tabs = find.semantics
              .byPredicate((node) => node.role == SemanticsRole.tab)
              .evaluate()
              .toList();
          // The row of pills leaves out what is far outside of the window.
          if (size == _laptop) {
            expect(tabs.map((tab) => tab.label), services.map(stageName));
          }
          final picked = tabs.where(
            (tab) =>
                tab
                    .getSemanticsData()
                    .flagsCollection
                    .isSelected
                    .toBoolOrNull() ==
                true,
          );
          expect(picked.map((tab) => tab.label), <String>[stageName(service)]);

          final panel = find.semantics.byPredicate(
            (node) => node.role == SemanticsRole.tabPanel,
          );
          expect(panel.evaluate().single.label, stageName(service));
          final text = find.semantics.byPredicate(
            (node) =>
                node.label.contains(service.body) &&
                node.label.contains(service.stack.join(', ')),
          );
          expect(text, findsOne, reason: service.id);
        }
        semantics.dispose();
      });
    }

    for (final MapEntry(key: name, value: size) in _layouts.entries) {
      testWidgets('hears the parts in their order, $name', (tester) async {
        final semantics = tester.ensureSemantics();
        await _pump(tester, size: size);
        final labels = <String>[
          for (final node in tester.semantics.simulatedAccessibilityTraversal())
            node.label,
        ];
        int at(Pattern words) =>
            labels.indexWhere((label) => label.contains(words));
        final (title, phone, names, words) = (
          at(ServicesCopy.demoTitle),
          at(StudioCopy.buildNext),
          at(stageName(services.first)),
          at(ServicesCopy.short[services.first.id]!),
        );
        // The names stand over their words, and the phone is where it is seen: under the title on a
        // small screen, beside the names on a large one.
        final wide = size == _tablet || size == _laptop;
        final order = wide
            ? <int>[title, names, words, phone]
            : <int>[title, phone, names, words];
        expect(order, everyElement(isNonNegative), reason: '$labels');
        expect(order, orderedEquals(<int>[...order]..sort()));
        semantics.dispose();
      });
    }

    testWidgets('hears the button of the tour as a button of its own', (
      tester,
    ) async {
      _letItMove();
      final semantics = tester.ensureSemantics();
      for (final size in <Size>[_laptop, _phone, _onItsSide]) {
        await _pump(tester, size: size, settle: false);
        await tester.pump(const Duration(milliseconds: 20));
        expect(
          find.semantics.byLabel(ServicesCopy.pauseTour).evaluate().single,
          isSemantics(
            label: ServicesCopy.pauseTour,
            isButton: true,
            hasTapAction: true,
          ),
        );
        await tester.pumpWidget(const SizedBox());
      }
      semantics.dispose();
    });

    testWidgets('can pick a service', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, size: _laptop);
      tester.semantics.tap(
        find.semantics.byPredicate(
          (node) =>
              node.role == SemanticsRole.tab &&
              node.label == stageName(services[4]),
        ),
      );
      await tester.pumpAndSettle();
      expect(_scene(tester), DemoScene.release);
      semantics.dispose();
    });

    testWidgets('hears that the phone is a demo, and nothing of the pieces', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, size: _laptop);
      expect(find.semantics.byLabel(PhoneCopy.demoLabel), findsOne);
      // The chat bubble beside the phone. The row on the screen is part of the one button.
      expect(find.text(StudioCopy.messageText), findsWidgets);
      expect(
        find.semantics.byLabel(RegExp(StudioCopy.messageText)),
        findsNothing,
      );
      semantics.dispose();
    });
  });

  group('a swipe on the words', () {
    Future<void> swipe(WidgetTester tester, double by) async {
      await tester.drag(find.byType(StageSwipe), Offset(by, 0));
      await tester.pumpAndSettle();
    }

    testWidgets('goes to the next service and back, and around the end', (
      tester,
    ) async {
      await _pump(tester, size: _phone);
      await swipe(tester, -160);
      expect(_scene(tester), DemoScene.move);
      await swipe(tester, 160);
      expect(_scene(tester), DemoScene.build);
      await swipe(tester, 160);
      expect(_scene(tester), DemoScene.brands);
      await swipe(tester, -160);
      expect(_scene(tester), DemoScene.build);
    });

    testWidgets('a short one lets the words come back', (tester) async {
      await _pump(tester, size: _phone);
      final before = tester.getRect(_words);
      final finger = await tester.startGesture(
        tester.getCenter(find.byType(StageSwipe)),
      );
      await finger.moveBy(const Offset(-30, 0));
      await tester.pump(const Duration(milliseconds: 100));
      await finger.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getRect(_words).left, lessThan(before.left));
      await finger.up();
      await tester.pumpAndSettle();
      expect(_scene(tester), DemoScene.build);
      expect(tester.getRect(_words), before);
    });

    testWidgets('the picked name comes into the window', (tester) async {
      await _pump(tester, size: _phone);
      for (var i = 1; i < services.length; i++) {
        await swipe(tester, -160);
        final pill = tester.getRect(_tab(tester, i));
        expect(pill.left, greaterThanOrEqualTo(0), reason: '$i');
        expect(pill.right, lessThanOrEqualTo(_phone.width), reason: '$i');
      }
      // Only the row moves, never the page.
      expect(_page(tester).pixels, 0);
    });
  });

  group('the tour', () {
    Future<void> start(
      WidgetTester tester, {
      Size size = _laptop,
      String location = '/services/',
    }) async {
      _letItMove();
      await _pump(tester, size: size, location: location, settle: false);
      await tester.pump(const Duration(milliseconds: 20));
    }

    Future<void> leave(WidgetTester tester) =>
        tester.pumpWidget(const SizedBox());

    const each = TourLine.each;

    test('stays seven seconds on each service', () {
      expect(each, const Duration(seconds: 7));
    });

    for (final size in <Size>[_laptop, _tablet, _phone, _onItsSide]) {
      testWidgets('goes to the next service by itself, '
          '${size.width.toInt()} wide', (tester) async {
        await start(tester, size: size);
        await _run(tester, each - const Duration(milliseconds: 500));
        expect(_scene(tester), DemoScene.build);
        await _run(tester, const Duration(seconds: 1));
        expect(_scene(tester), DemoScene.move);
        await _run(tester, each);
        expect(_scene(tester), DemoScene.player);
        expect(tester.takeException(), isNull);
        await leave(tester);
      });
    }

    testWidgets('a line under the name fills up', (tester) async {
      await start(tester);
      final line = find.descendant(
        of: find.byType(TourLine),
        matching: find.byType(Transform),
      );
      double filled() => tester.widget<Transform>(line).transform.entry(0, 0);
      expect(filled(), lessThan(0.05));
      await _run(tester, each * 0.5);
      expect(filled(), closeTo(0.5, 0.05));
      await _run(tester, each * 0.4);
      expect(filled(), closeTo(0.9, 0.05));

      // Without a tour there is no line.
      await _pick(tester, 0, settle: false);
      expect(line, findsNothing);
      await leave(tester);
    });

    /// Everything that ends it for good.
    final ends = <String, Future<void> Function(WidgetTester)>{
      'a tap on a name': (tester) => _pick(tester, 0, settle: false),
      'a touch on the phone': (tester) =>
          tester.tapAt(tester.getCenter(find.byType(StudioPhone))),
      'the mouse over the phone': (tester) async {
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(find.byType(StudioPhone)));
        await mouse.moveBy(const Offset(4, 4));
      },
      'a touch on a piece': (tester) => tester.tap(_pieces.first),
      'the keyboard focus on a name': (tester) async {
        for (var i = 0; i < 20; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final focused = FocusManager.instance.primaryFocus?.context;
          if (focused?.findAncestorWidgetOfExactType<StageTabs>() != null) {
            return;
          }
        }
        fail('the names never got the focus');
      },
    };
    for (final MapEntry(key: what, value: act) in ends.entries) {
      testWidgets('$what ends it for good', (tester) async {
        await start(tester);
        await _run(tester, const Duration(seconds: 2));
        expect(_model(tester).touring.value, isTrue);
        await act(tester);
        await tester.pump();
        expect(_model(tester).touring.value, isFalse);
        final scene = _scene(tester);
        await _run(tester, each * 1.5);
        expect(_scene(tester), scene);
        await leave(tester);
      });
    }

    testWidgets('the button stops it and starts it again', (tester) async {
      final semantics = tester.ensureSemantics();
      await start(tester);
      expect(find.byType(TourButton), findsOneWidget);
      tester.semantics.tap(find.semantics.byLabel(ServicesCopy.pauseTour));
      await tester.pump();
      await _run(tester, each * 1.5);
      expect(_scene(tester), DemoScene.build);

      tester.semantics.tap(find.semantics.byLabel(ServicesCopy.playTour));
      await tester.pump();
      await _run(tester, each + const Duration(milliseconds: 300));
      expect(_scene(tester), DemoScene.move);
      await leave(tester);
      semantics.dispose();
    });

    testWidgets('the keyboard reaches the button before anything ends it', (
      tester,
    ) async {
      await start(tester);
      for (var i = 0; i < 20; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused?.findAncestorWidgetOfExactType<TourButton>() != null) {
          break;
        }
      }
      expect(_model(tester).touring.value, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(_model(tester).touring.value, isFalse);
      await leave(tester);
    });

    testWidgets('has ended for who scrolls past the stage and comes back', (
      tester,
    ) async {
      await start(tester);
      await _run(tester, const Duration(seconds: 3));
      final page = _page(tester)..jumpTo(_page(tester).maxScrollExtent);
      await _run(tester, each * 2);
      expect(tester.hasRunningAnimations, isFalse, reason: 'all is still');
      page.jumpTo(0);
      await _run(tester, each * 1.5);
      expect(_scene(tester), DemoScene.build);
      await leave(tester);
    });

    testWidgets('waits while the browser tab is hidden', (tester) async {
      await start(tester);
      await _run(tester, const Duration(seconds: 3));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await _run(tester, each * 2);
      expect(_scene(tester), DemoScene.build);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _run(tester, const Duration(seconds: 1));
      expect(_scene(tester), DemoScene.build, reason: 'that time is not lost');
      await _run(tester, const Duration(seconds: 4));
      expect(_scene(tester), DemoScene.move);
      await leave(tester);
    });

    testWidgets('does not start for who comes for one service', (tester) async {
      await start(tester, location: '/services/#payments');
      expect(_model(tester).touring.value, isFalse);
      await _run(tester, each * 1.5);
      expect(_scene(tester), DemoScene.pay);
      await leave(tester);
    });
  });

  group('the pieces around the phone', () {
    for (final MapEntry(key: name, value: size) in <String, Size>{
      'phone': _phone,
      'small phone': const Size(320, 568),
      'tablet': _tablet,
      'tablet on its side': const Size(1180, 820),
      'small laptop': const Size(1280, 720),
      'laptop': _laptop,
      'desktop': const Size(1920, 1080),
    }.entries) {
      testWidgets('stay in the block and cover no words, $name', (
        tester,
      ) async {
        await _pump(tester, size: size);
        for (var i = 0; i < services.length; i++) {
          await _pick(tester, i);
          final block = tester.getRect(find.byType(ServicesStage));
          final phone = tester.getRect(find.byType(StudioPhone));
          // The words of the page: the title, its line, the names and the words of the service.
          final words = <Rect>[
            for (final box in _boxes(
              tester,
              find.descendant(
                of: find.byType(ServicesStage),
                matching: find.byElementPredicate(
                  (e) =>
                      e.widget is RichText &&
                      e.findAncestorWidgetOfExactType<StudioPhone>() == null &&
                      e.findAncestorWidgetOfExactType<StudioPieces>() == null,
                ),
              ),
            ))
              _drawn(box),
          ];
          expect(words, isNotEmpty);
          final pieces = _boxes(tester, _pieces);
          expect(pieces, isNotEmpty);
          for (final piece in pieces) {
            final rect = _drawn(piece);
            final what = '${services[i].id}, $rect';
            expect(rect.left, greaterThanOrEqualTo(block.left), reason: what);
            expect(rect.right, lessThanOrEqualTo(block.right), reason: what);
            // It comes out of the phone, and stands beside its middle.
            expect(rect.overlaps(phone.inflate(1)), isTrue, reason: what);
            expect(
              rect.left > phone.center.dx || rect.right < phone.center.dx,
              isTrue,
              reason: what,
            );
            for (final word in words) {
              expect(rect.overlaps(word), isFalse, reason: '$what over $word');
            }
          }
        }
      });
    }

    testWidgets('the control in the middle of the phone stays free', (
      tester,
    ) async {
      for (final size in <Size>[_phone, _laptop]) {
        await _pump(tester, size: size);
        for (var i = 1; i < services.length; i++) {
          await _pick(tester, i);
          final controls = <Rect>[
            for (final box in _boxes(
              tester,
              find.descendant(
                of: find.byType(StudioPhone),
                matching: find.byType(StudioTap),
              ),
            ))
              _drawn(box),
          ];
          for (final piece in _boxes(tester, _pieces)) {
            for (final control in controls) {
              expect(
                _drawn(piece).contains(control.center),
                isFalse,
                reason: '${services[i].id}, ${size.width}',
              );
            }
          }
        }
      }
    });

    testWidgets('a tap on one does its part on the screen', (tester) async {
      await _pump(tester, size: _laptop);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is StudioTap &&
              (w.semanticLabel ?? '').startsWith(StudioCopy.buildNext),
        ),
        findsOneWidget,
      );
      String label() => tester
          .widget<StudioTap>(
            find.descendant(
              of: find.byType(StudioPhone),
              matching: find.byType(StudioTap),
            ),
          )
          .semanticLabel!;
      final before = label();
      // The two phones build the bar.
      await tester.tap(_pieces.first);
      await tester.pumpAndSettle();
      expect(label(), isNot(before));
    });

    testWidgets('move at most 60 pixels and never begin at nothing', (
      tester,
    ) async {
      await _pump(tester, size: _laptop);
      await _pick(tester, 1, settle: false);
      final last = <Object, Rect>{};
      final first = <Object, Rect>{};
      final corner = tester.getTopLeft(find.byType(StudioPieces));
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        for (final element in _pieces.evaluate()) {
          final box = element.renderObject! as RenderBox;
          final rect = _drawn(box);
          // One that is not drawn yet has no place of its own.
          if (rect == corner & box.size) {
            continue;
          }
          first.putIfAbsent(element, () => rect);
          last[element] = rect;
        }
      }
      // Three that go back and three that come.
      expect(last, hasLength(6));
      for (final key in last.keys) {
        final (from, to) = (first[key]!, last[key]!);
        expect((to.center - from.center).distance, lessThanOrEqualTo(60));
        expect(from.width / to.width, greaterThan(0.9));
      }
      await tester.pumpAndSettle();
    });
  });

  group('the scroll of the page', () {
    RenderPinned pinned(WidgetTester tester) =>
        tester.renderObject<RenderPinned>(
          find
              .byElementPredicate(
                (element) => element.renderObject is RenderPinned,
              )
              .first,
        );

    /// The page at [step], counted from where it holds the stage.
    Future<void> scrollTo(WidgetTester tester, double step) async {
      final each = PinnedSteps.eachFor(tester.view.physicalSize.height);
      _page(tester).jumpTo(pinned(tester).heldFrom + step * each);
      await tester.pumpAndSettle();
    }

    for (final size in <Size>[
      const Size(360, 640),
      _phone,
      _tablet,
      const Size(1024, 768),
      _laptop,
    ]) {
      testWidgets('goes through the six services and back while the stage '
          'stands still, ${size.width.toInt()} wide', (tester) async {
        await _pump(tester, size: size);
        await scrollTo(tester, 0);
        final held = tester.getRect(find.byType(StudioPhone));
        for (var step = 0; step < services.length; step++) {
          await scrollTo(tester, step.toDouble());
          expect(_scene(tester), DemoScene.values[step]);
          expect(
            tester.getRect(find.byType(StudioPhone)),
            rectMoreOrLessEquals(held),
          );
          expect(tester.takeException(), isNull);
        }
        await scrollTo(tester, 1);
        expect(_scene(tester), DemoScene.values[1]);
        await scrollTo(tester, services.length + 0.5);
        expect(
          tester.getRect(find.byType(StudioPhone, skipOffstage: false)).top,
          lessThan(held.top - 200),
        );
      });
    }

    testWidgets('on a phone the demo, the name and the first words are seen', (
      tester,
    ) async {
      for (final size in <Size>[const Size(390, 664), _phone]) {
        await _pump(tester, size: size);
        for (var step = 0; step < services.length; step++) {
          await scrollTo(tester, step.toDouble());
          final top = tester.getRect(find.byType(TopBar)).bottom;
          final bar = tester.getRect(find.byType(BottomBar)).top;
          expect(
            tester.getRect(find.byType(StudioPhone)).top,
            greaterThan(top - 14),
          );
          final name = tester.getRect(_tab(tester, step));
          expect(name.top, greaterThan(top));
          expect(name.bottom, lessThan(bar));
          expect(tester.getRect(_words).top, lessThan(bar - 40));
        }
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('ends the tour, and goes on from a service that was picked', (
      tester,
    ) async {
      _letItMove();
      await _pump(tester, size: _laptop, settle: false);
      await _run(tester, const Duration(seconds: 1));
      expect(_model(tester).touring.value, isTrue);
      _page(tester).jumpTo(PinnedSteps.eachFor(_laptop.height));
      await _run(tester, const Duration(seconds: 1));
      expect(_model(tester).touring.value, isFalse);
      expect(_scene(tester), DemoScene.values[1]);
      _model(tester).value = 3;
      // The page has taken the place of the picked one, so the next step goes on from there.
      expect(_page(tester).pixels, PinnedSteps.eachFor(_laptop.height) * 3);
      _page(tester).jumpTo(PinnedSteps.eachFor(_laptop.height) * 4);
      await _run(tester, const Duration(seconds: 1));
      expect(_scene(tester), DemoScene.values[4]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a phone on its side is not held', (tester) async {
      await _pump(tester, size: _onItsSide);
      expect(
        tester.getSize(find.byType(ServicesStage)).height,
        pinned(tester).child!.size.height,
      );
    });
  });

  group('it runs smoothly', () {
    testWidgets('a scroll builds nothing on the stage again', (tester) async {
      await _pump(tester, size: _laptop);
      final built = <String>[];
      debugOnRebuildDirtyWidget = (element, _) {
        if (element.findAncestorWidgetOfExactType<ServicesStage>() != null) {
          built.add(element.widget.runtimeType.toString());
        }
      };
      // Not as far as the next service.
      for (var i = 1; i <= 9; i++) {
        _page(tester).jumpTo(i * 12);
        await tester.pump(const Duration(milliseconds: 16));
      }
      final whileScrolling = List<String>.of(built);
      built.clear();
      await _pick(tester, 1, settle: false);
      debugOnRebuildDirtyWidget = null;
      expect(whileScrolling, isEmpty);
      // The same counter does see a pick.
      expect(built, isNotEmpty);
      await tester.pumpAndSettle();
    });

    testWidgets('nothing moves when nobody does anything', (tester) async {
      for (final light in <bool>[true, false]) {
        await _pump(tester, size: _laptop, light: light);
        expect(tester.hasRunningAnimations, isFalse);
      }
    });

    testWidgets('leaving the page in the middle of a change leaves nothing '
        'behind', (tester) async {
      _letItMove();
      final router = await _pump(tester, size: _laptop, settle: false);
      await _run(tester, const Duration(milliseconds: 300));
      await _pick(tester, 2, settle: false);
      await tester.pump(const Duration(milliseconds: 120));
      router.go('/about/');
      await _run(tester, const Duration(seconds: 2));
      expect(find.byType(ServicesStage), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('everything important is on the first screen of a phone', (
    tester,
  ) async {
    await _pump(tester, size: _phone);
    final bar = tester.getRect(find.byType(BottomBar));
    expect(bar.height, greaterThan(0));
    for (var i = 0; i < services.length; i++) {
      await _pick(tester, i);
      expect(tester.getRect(find.byType(StretchTitle).first).top, isPositive);
      final pill = tester.getRect(_tab(tester, i));
      expect(pill.bottom, lessThan(bar.top));
      final start = tester.getRect(
        find.descendant(of: _words, matching: find.text(ServicesCopy.start)),
      );
      expect(start.bottom, lessThanOrEqualTo(bar.top), reason: '$i');
    }
  });

  group('nothing breaks', () {
    for (final light in <bool>[true, false]) {
      final theme = light ? 'light' : 'dark';
      for (final device in kDevices.entries) {
        testWidgets('$theme, ${device.key}', (tester) async {
          await _pump(tester, size: device.value, light: light);
          for (var i = 0; i < services.length; i++) {
            await _pick(tester, i);
            expect(tester.takeException(), isNull, reason: services[i].id);
          }
          await scrollToBottom(tester);
          expect(tester.takeException(), isNull);
        });
      }
      for (final width in <double>[360, 1280]) {
        testWidgets('$theme, text at 200 per cent, ${width.toInt()} wide', (
          tester,
        ) async {
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await _pump(tester, size: Size(width, 800), light: light);
          for (var i = 0; i < services.length; i++) {
            _model(tester).value = i;
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: services[i].id);
          }
          await scrollToBottom(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('a window that turns keeps the service and the phone', (
      tester,
    ) async {
      await _pump(tester, size: _tablet);
      await _pick(tester, 3);
      final phone = tester.state(find.byType(StudioPhone));
      for (final size in <Size>[_laptop, _phone, _onItsSide, _tablet]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        // A phone on its side is not held, so the page has to be at the top to show the stage.
        if (size == _onItsSide) {
          _page(tester).jumpTo(0);
          await tester.pumpAndSettle();
        }
        expect(_scene(tester), DemoScene.pay);
        expect(tester.state(find.byType(StudioPhone)), phone);
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('the accessibility guidelines', () {
    for (final light in <bool>[true, false]) {
      for (final size in <Size>[_phone, const Size(1280, 800)]) {
        testWidgets('${light ? 'light' : 'dark'}, ${size.width.toInt()} wide', (
          tester,
        ) async {
          final semantics = tester.ensureSemantics();
          // Solid bars, see a11y_test.dart.
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(highContrast: true);
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
          await _pump(tester, size: size, light: light);
          for (var i = 0; i < services.length; i++) {
            await _pick(tester, i);
            await settleImages(tester);
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));
          }
          semantics.dispose();
        });
      }
    }

    testWidgets('the quiet names can be read on every colour', (tester) async {
      for (final light in <bool>[true, false]) {
        await _pump(tester, size: _laptop, light: light);
        final page = tester.element(find.byType(ServicesStage));
        for (var i = 0; i < services.length; i++) {
          await _pick(tester, i);
          final other = (i + 1) % services.length;
          final name = tester.widget<Text>(
            find.text(stageName(services[other])),
          );
          expect(
            contrastOf(
              name.style!.color!,
              Ground.shownOf(page, stageGroundOf(page, i)),
            ),
            greaterThanOrEqualTo(4.5),
            reason: services[i].id,
          );
        }
      }
    });
  });
}
