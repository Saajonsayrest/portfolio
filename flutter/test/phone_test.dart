import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/showcase/build_tab.dart';
import 'package:sajon_portfolio/showcase/release_tab.dart';
import 'package:sajon_portfolio/showcase/studio_app.dart';
import 'package:sajon_portfolio/showcase/studio_clock.dart';
import 'package:sajon_portfolio/showcase/studio_phone.dart';
import 'package:sajon_portfolio/showcase/studio_remote.dart';
import 'package:sajon_portfolio/showcase/studio_style.dart';
import 'package:sajon_portfolio/showcase/studio_widgets.dart';
import 'package:sajon_portfolio/showcase/watch_tab.dart';
import 'package:sajon_portfolio/widgets/active_when_visible.dart';
import 'package:sajon_portfolio/widgets/pressable.dart';

import 'widgets_test.dart' show host;

// The demo phone of the Services page on its own: what every scene does under a finger, the mouse,
// the keyboard and a screen reader, and what it does by itself.

/// The control with this accessible name.
Finder control(String label) => find.byWidgetPredicate(
  (widget) => widget is StudioTap && widget.semanticLabel == label,
  description: 'control "$label"',
);

Finder button(String label) => find.widgetWithText(PhoneButton, label);

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Lets the time run in the steps of a real screen.
Future<void> run(WidgetTester tester, Duration time) async {
  const frame = Duration(milliseconds: 20);
  for (var left = time; left > Duration.zero; left -= frame) {
    await tester.pump(frame);
  }
}

const Size _upright = Size(300, 624);
const Size _lying = Size(620, 300);

Future<void> pumpPhone(
  WidgetTester tester,
  DemoScene scene, {
  Size size = _upright,
  bool reducedMotion = false,
  bool settle = true,
  bool night = false,
  StudioRemote? remote,
}) async {
  tester.view.physicalSize = const Size(700, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    host(
      StudioPhone(scene: scene, size: size, night: night, remote: remote),
      reducedMotion: reducedMotion,
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  }
}

/// Lets the phone move by itself in this test, the way it does for a visitor.
void letItMove() {
  studioHoldStill = false;
  addTearDown(() => studioHoldStill = true);
}

/// Also of a phone that is off the screen.
StudioClock clockOf(WidgetTester tester) => tester
    .widget<StudioClockScope>(
      find.byType(StudioClockScope, skipOffstage: false),
    )
    .clock;

// The app that is built.

/// Also in a phone that is off the screen.
Finder partOf(AppPart part) =>
    find.byKey(ValueKey<AppPart>(part), skipOffstage: false);

/// The parts that are finished. The sketch of a part is the lowest layer in it, and it is gone when
/// the part is there.
Set<AppPart> finished(WidgetTester tester) => <AppPart>{
  for (final part in AppPart.values)
    if (tester
            .widgetList<Opacity>(
              find.descendant(
                of: partOf(part),
                matching: find.byType(Opacity, skipOffstage: false),
                skipOffstage: false,
              ),
            )
            .first
            .opacity <
        0.02)
      part,
};

String nextPart(int ready) =>
    '${StudioCopy.buildNext}. ${StudioCopy.buildParts(ready, 6)}.';
const String startAgain = '${StudioCopy.buildAgain}. ${StudioCopy.buildReady}.';

// The player.

/// The quality on the picture. The choices under it say some of the same words.
Finder badge(String label) => find.byElementPredicate((element) {
  final widget = element.widget;
  return widget is Text &&
      widget.data == label &&
      element.findAncestorWidgetOfExactType<PhoneSegment>() == null;
}, description: 'badge "$label"');

String sliderValue(WidgetTester tester, String label) => tester
    .widget<Semantics>(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == label,
      ),
    )
    .properties
    .value!;

void main() {
  group('A new app: the sketch becomes an app', () {
    testWidgets('the still picture is half built', (tester) async {
      await pumpPhone(tester, DemoScene.build);
      expect(finished(tester), <AppPart>{
        AppPart.header,
        AppPart.picture,
        AppPart.shortcuts,
      });
      expect(control(nextPart(3)), findsOneWidget);
    });

    testWidgets('it builds itself, one part after the other, and then rests', (
      tester,
    ) async {
      letItMove();
      await pumpPhone(tester, DemoScene.build, settle: false);
      await run(tester, const Duration(milliseconds: 800));
      expect(finished(tester), isEmpty, reason: 'it begins as a sketch');
      expect(control(nextPart(0)), findsOneWidget);

      // The first part comes after 0.9 seconds. Each one needs 0.4 seconds to settle.
      await run(tester, const Duration(milliseconds: 520));
      for (var ready = 1; ready <= AppPart.values.length; ready++) {
        expect(finished(tester), AppPart.values.take(ready).toSet());
        await run(tester, BuildTab.pace);
      }
      // Nothing is left to do, so the phone stands still.
      await tester.pumpAndSettle();
      expect(finished(tester), AppPart.values.toSet());
      expect(control(startAgain), findsOneWidget);
      expect(clockOf(tester).running, isFalse);
    });

    testWidgets('the line about both phones comes with the last part', (
      tester,
    ) async {
      double line() => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.text(StudioCopy.sameApp),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      await pumpPhone(tester, DemoScene.build);
      expect(line(), 0);
      for (final part in AppPart.values.skip(3)) {
        await tapOn(tester, partOf(part));
      }
      expect(line(), 1);
    });

    testWidgets('a tap builds that part, and the visitor has it in hand', (
      tester,
    ) async {
      letItMove();
      await pumpPhone(tester, DemoScene.build, settle: false);
      await run(tester, const Duration(milliseconds: 200));
      await tapOn(tester, partOf(AppPart.bar));
      expect(finished(tester), <AppPart>{AppPart.bar});

      // It does not go on by itself any more.
      await run(tester, const Duration(seconds: 3));
      expect(finished(tester), <AppPart>{AppPart.bar});

      await tapOn(tester, partOf(AppPart.message));
      expect(finished(tester), <AppPart>{AppPart.bar, AppPart.message});

      // A finished part only answers softly.
      await tapOn(tester, partOf(AppPart.bar));
      expect(finished(tester), <AppPart>{AppPart.bar, AppPart.message});
    });

    testWidgets('the round button shows the sketch and builds it again', (
      tester,
    ) async {
      letItMove();
      await pumpPhone(tester, DemoScene.build, settle: false);
      await run(tester, const Duration(seconds: 5));
      expect(finished(tester), hasLength(6));

      final picture = tester.getRect(partOf(AppPart.picture));
      await tester.tapAt(picture.topRight + const Offset(-26, 26));
      await run(tester, const Duration(milliseconds: 600));
      expect(finished(tester), isEmpty);
      await run(tester, const Duration(seconds: 6));
      expect(finished(tester), hasLength(6));
      await tester.pumpAndSettle();
    });

    testWidgets('with reduced motion the finished app is there at once', (
      tester,
    ) async {
      letItMove();
      await pumpPhone(
        tester,
        DemoScene.build,
        reducedMotion: true,
        settle: false,
      );
      expect(finished(tester), hasLength(6));
      expect(control(startAgain), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the keyboard builds the next part and starts again', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.build);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      for (var ready = 4; ready <= 6; ready++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(finished(tester), AppPart.values.take(ready).toSet());
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(finished(tester), isEmpty);
    });

    testWidgets('a screen reader gets one button that says how far it is', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpPhone(tester, DemoScene.build);
      for (final label in <String>[
        nextPart(3),
        nextPart(4),
        nextPart(5),
        startAgain,
        nextPart(0),
      ]) {
        final node = find.semantics.byLabel(label);
        expect(node, findsOne, reason: label);
        expect(
          node.evaluate().single,
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
        expect(find.semantics.byAction(SemanticsAction.tap), findsOne);
        tester.semantics.tap(node);
        await tester.pumpAndSettle();
      }
      semantics.dispose();
    });

    testWidgets('a piece beside the phone builds its part', (tester) async {
      final remote = StudioRemote();
      addTearDown(remote.dispose);
      await pumpPhone(tester, DemoScene.build, remote: remote);
      expect(remote[StudioAct.build], 3);
      remote.press(StudioAct.build, AppPart.bar.index);
      await tester.pumpAndSettle();
      expect(finished(tester), contains(AppPart.bar));
      expect(finished(tester), isNot(contains(AppPart.message)));
      expect(remote[StudioAct.build], 4);
    });
  });

  group('Move: from React Native to Flutter', () {
    String value(WidgetTester tester) =>
        sliderValue(tester, StudioCopy.moveHandle);

    testWidgets('the handle follows a drag and stays where it is let go', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.move);
      expect(value(tester), '50% Flutter');
      final phone = find.byType(StudioPhone);
      await tester.dragFrom(tester.getCenter(phone), const Offset(-80, 0));
      await tester.pumpAndSettle();
      final share = int.parse(value(tester).split('%').first);
      expect(share, inInclusiveRange(70, 82));
    });

    testWidgets('it never leaves the screen', (tester) async {
      await pumpPhone(tester, DemoScene.move);
      final middle = tester.getCenter(find.byType(StudioPhone));
      await tester.dragFrom(middle, const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(value(tester), '94% Flutter');
      await tester.dragFrom(middle, const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(value(tester), '6% Flutter');
    });

    testWidgets('a tap brings it there, and the arrow keys move it', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.move);
      final screen = tester.getRect(find.byType(StudioPhone));
      await tester.tapAt(screen.centerLeft + const Offset(60, 0));
      await tester.pumpAndSettle();
      expect(int.parse(value(tester).split('%').first), greaterThan(75));

      await tester.tapAt(screen.center);
      await tester.pumpAndSettle();
      expect(value(tester), '50% Flutter');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(value(tester), '60% Flutter');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(value(tester), '50% Flutter');
    });

    testWidgets('a screen reader hears a slider', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPhone(tester, DemoScene.move);
      final node = find.semantics.byLabel(StudioCopy.moveHandle);
      expect(
        node.evaluate().single,
        isSemantics(
          isSlider: true,
          value: '50% Flutter',
          increasedValue: '60% Flutter',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      tester.semantics.increase(node);
      await tester.pumpAndSettle();
      expect(value(tester), '60% Flutter');
      semantics.dispose();
    });

    testWidgets('it shows itself once, and a visitor stops that', (
      tester,
    ) async {
      letItMove();
      await pumpPhone(tester, DemoScene.move, settle: false);
      await run(tester, const Duration(milliseconds: 1400));
      expect(value(tester), isNot('50% Flutter'));
      await tester.tapAt(tester.getCenter(find.byType(StudioPhone)));
      await run(tester, const Duration(seconds: 1));
      expect(value(tester), '50% Flutter');
      await run(tester, const Duration(seconds: 3));
      expect(value(tester), '50% Flutter');
    });
  });

  group('Watch', () {
    testWidgets('the play button toggles between play and pause', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.player);
      expect(control(StudioCopy.pause), findsNothing);
      await tapOn(tester, control(StudioCopy.play));
      expect(control(StudioCopy.play), findsNothing);
      await tapOn(tester, control(StudioCopy.pause));
      expect(control(StudioCopy.play), findsOneWidget);
    });

    testWidgets('a weak network on Auto drops to audio only, and back', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.player);
      expect(badge(StudioCopy.audioOnly), findsNothing);
      // Auto starts at 1080p while the line is good.
      expect(badge('1080p'), findsOneWidget);

      await tapOn(tester, find.byType(WeakNetworkRow));
      expect(badge(StudioCopy.audioOnly), findsOneWidget);
      await tapOn(tester, find.byType(WeakNetworkRow));
      expect(badge(StudioCopy.audioOnly), findsNothing);
    });

    testWidgets('a fixed 1080p does not drop to audio on a weak network', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.player);
      await tapOn(tester, find.widgetWithText(PhoneSegment, '1080p'));
      await tapOn(tester, find.byType(WeakNetworkRow));
      expect(badge(StudioCopy.audioOnly), findsNothing);
      // It waits for data instead.
      expect(badge(StudioCopy.buffering), findsOneWidget);
    });

    testWidgets('the three qualities stand on one line', (tester) async {
      await pumpPhone(tester, DemoScene.player);
      final choices = find.byType(PhoneSegment);
      expect(choices, findsNWidgets(3));
      expect(<double>{
        for (var i = 0; i < 3; i++) tester.getTopLeft(choices.at(i)).dy,
      }, hasLength(1));
    });

    testWidgets('the chevron shrinks the player to a small bar and back', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.player);
      await tapOn(tester, control(StudioCopy.minimise));
      expect(find.byType(WeakNetworkRow), findsNothing);
      await tapOn(tester, control(StudioCopy.openPlayer));
      expect(find.byType(WeakNetworkRow), findsOneWidget);
    });

    testWidgets('behind the small bar another session can be opened', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.player);
      await tapOn(tester, control(StudioCopy.minimise));
      await tapOn(tester, find.text(StudioCopy.sessions[1]).first);
      expect(find.byType(WeakNetworkRow), findsOneWidget);
      expect(find.text(StudioCopy.sessions[1]), findsOneWidget);
      expect(control(StudioCopy.pause), findsOneWidget, reason: 'it plays');
      expect(sliderValue(tester, StudioCopy.seek), '0:00');
    });

    testWidgets('the seek bar moves with the arrow keys and a tap', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpPhone(tester, DemoScene.player);
      final before = sliderValue(tester, StudioCopy.seek);
      tester.semantics.increase(find.semantics.byLabel(StudioCopy.seek));
      await tester.pumpAndSettle();
      expect(sliderValue(tester, StudioCopy.seek), isNot(before));

      final bar = tester.getRect(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == StudioCopy.seek,
        ),
      );
      await tester.tapAt(bar.topLeft + const Offset(4, 18));
      await tester.pumpAndSettle();
      expect(sliderValue(tester, StudioCopy.seek), '0:00');
      semantics.dispose();
    });

    testWidgets('the switches beside the phone are the same switches', (
      tester,
    ) async {
      final remote = StudioRemote();
      addTearDown(remote.dispose);
      await pumpPhone(tester, DemoScene.player, remote: remote);
      remote.press(StudioAct.weak);
      await tester.pumpAndSettle();
      expect(badge(StudioCopy.audioOnly), findsOneWidget);
      expect(remote[StudioAct.weak], 1);
      await tapOn(tester, find.byType(WeakNetworkRow));
      expect(remote[StudioAct.weak], 0);

      remote.press(StudioAct.play);
      await tester.pumpAndSettle();
      expect(control(StudioCopy.pause), findsOneWidget);
      expect(remote[StudioAct.play], 1);
    });
  });

  group('Pay', () {
    testWidgets('scan, type an amount, confirm, see the receipt, start over', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.pay);
      await tapOn(tester, control(StudioCopy.scanHint));
      expect(find.text(r'$0'), findsOneWidget);
      // Nothing to pay yet.
      expect(
        tester.widget<PhoneButton>(button(StudioCopy.continueLabel)).onPressed,
        isNull,
      );

      await tapOn(tester, control('4'));
      await tapOn(tester, control('2'));
      expect(find.text(r'$42'), findsOneWidget);
      await tapOn(tester, control(StudioCopy.delete));
      expect(find.text(r'$4'), findsOneWidget);
      await tapOn(tester, control('2'));

      await tapOn(tester, button(StudioCopy.continueLabel));
      await tapOn(tester, control(StudioCopy.fingerprint));
      expect(find.text(StudioCopy.paid), findsOneWidget);
      expect(find.text(r'$42'), findsOneWidget);

      await tapOn(tester, button(StudioCopy.done));
      expect(control(StudioCopy.scanHint), findsOneWidget);
      await tapOn(tester, control(StudioCopy.scanHint));
      expect(find.text(r'$0'), findsOneWidget);
    });

    testWidgets('the keypad keeps at most two decimals and one dot', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.pay);
      await tapOn(tester, control(StudioCopy.scanHint));
      for (final key in <String>['1', '.', '5', '.', '2', '9']) {
        await tapOn(tester, control(key));
      }
      expect(find.text(r'$1.52'), findsOneWidget);
    });

    testWidgets('a real keyboard types the amount and goes on with Enter', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.pay);
      await tapOn(tester, control(StudioCopy.scanHint));
      await tester.sendKeyEvent(LogicalKeyboardKey.digit7);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pumpAndSettle();
      expect(find.text(r'$7'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(control(StudioCopy.fingerprint), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text(StudioCopy.paid), findsOneWidget);
    });

    testWidgets('the finger is read for a moment before it is paid', (
      tester,
    ) async {
      letItMove();
      await pumpPhone(tester, DemoScene.pay, settle: false);
      await tester.pump();
      await tester.tap(control(StudioCopy.scanHint));
      await run(tester, const Duration(milliseconds: 600));
      await tester.tap(control('8'));
      await run(tester, const Duration(milliseconds: 300));
      await tester.tap(button(StudioCopy.continueLabel));
      await run(tester, const Duration(milliseconds: 600));
      await tester.tap(control(StudioCopy.fingerprint));
      await run(tester, const Duration(milliseconds: 500));
      expect(find.text(StudioCopy.paid), findsNothing);
      await run(tester, const Duration(milliseconds: 1500));
      expect(find.text(StudioCopy.paid), findsOneWidget);
      expect(clockOf(tester).running, isFalse, reason: 'no scan line here');
      await tester.pumpAndSettle();
    });
  });

  group('Release', () {
    testWidgets('it goes out in steps, waits on hold, and starts again', (
      tester,
    ) async {
      final remote = StudioRemote();
      addTearDown(remote.dispose);
      await pumpPhone(tester, DemoScene.release, remote: remote);
      expect(find.text(StudioCopy.signed), findsOneWidget);
      expect(remote[StudioAct.release], 0);

      await tester.tap(button(StudioCopy.release));
      await run(tester, const Duration(milliseconds: 2000));
      expect(find.text(StudioCopy.rollingOut), findsOneWidget);
      expect(remote[StudioAct.release], 10);

      await tester.tap(button(StudioCopy.pause));
      await run(tester, const Duration(seconds: 3));
      expect(find.text(StudioCopy.onHold), findsOneWidget);
      expect(remote[StudioAct.release], 10, reason: 'it is on hold');

      await tester.tap(button(StudioCopy.goOn));
      await tester.pumpAndSettle();
      expect(find.text(StudioCopy.everyone), findsOneWidget);
      expect(remote[StudioAct.release], 100);

      await tapOn(tester, button(StudioCopy.again));
      expect(find.text(StudioCopy.signed), findsOneWidget);
      expect(remote[StudioAct.release], 0);
    });

    testWidgets('it never goes out by itself', (tester) async {
      letItMove();
      await pumpPhone(tester, DemoScene.release, settle: false);
      await run(tester, const Duration(seconds: 4));
      expect(find.text(StudioCopy.signed), findsOneWidget);
      expect(button(StudioCopy.release), findsOneWidget);
    });

    testWidgets('with reduced motion everyone has it at once', (tester) async {
      await pumpPhone(tester, DemoScene.release, reducedMotion: true);
      await tester.tap(button(StudioCopy.release));
      await tester.pump();
      expect(find.text(StudioCopy.everyone), findsOneWidget);
    });
  });

  group('One app, many brands', () {
    /// The style of the app on the screen. A brand that opens lies over the old one.
    StudioStyle shown(WidgetTester tester) =>
        StudioStyle.of(tester.element(find.byType(StudioApp).last));

    testWidgets('each icon gives the app its brand', (tester) async {
      await pumpPhone(tester, DemoScene.brands);
      expect(shown(tester), StudioStyle.brands.first);
      for (final brand in StudioStyle.brands.reversed) {
        await tapOn(tester, control('${PhoneCopy.brandsLabel} ${brand.name}'));
        expect(shown(tester), brand);
        expect(find.byType(StudioApp), findsOneWidget);
      }
    });

    testWidgets('a screen reader hears which one is picked', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPhone(tester, DemoScene.brands);
      bool picked(StudioStyle brand) => tester
          .getSemantics(control('${PhoneCopy.brandsLabel} ${brand.name}'))
          .getSemanticsData()
          .flagsCollection
          .isSelected
          .toBoolOrNull()!;
      final (first, second) = (StudioStyle.orbit, StudioStyle.fern);
      expect((picked(first), picked(second)), (true, false));
      await tapOn(tester, control('${PhoneCopy.brandsLabel} ${second.name}'));
      expect((picked(first), picked(second)), (false, true));
      semantics.dispose();
    });

    testWidgets('it shows one change by itself and then rests', (tester) async {
      letItMove();
      await pumpPhone(tester, DemoScene.brands, settle: false);
      await run(tester, const Duration(milliseconds: 1000));
      expect(shown(tester), StudioStyle.brands[0]);
      await run(tester, const Duration(milliseconds: 1400));
      expect(shown(tester), StudioStyle.brands[1]);
      await tester.pumpAndSettle();
      expect(shown(tester), StudioStyle.brands[1]);
    });
  });

  group('one scene at a time', () {
    testWidgets('the old scene goes once the new one covers it', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.build);
      await pumpPhone(tester, DemoScene.release, settle: false);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(BuildTab), findsOneWidget);
      expect(find.byType(ReleaseTab), findsOneWidget);
      // The old one takes no tap and no focus any more.
      expect(partOf(AppPart.bar).hitTestable(), findsNothing);
      await tester.pumpAndSettle();
      expect(find.byType(BuildTab), findsNothing);
      expect(find.byType(ReleaseTab), findsOneWidget);
    });

    testWidgets('a third pick in the middle of a change ends well', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.build);
      for (final scene in <DemoScene>[
        DemoScene.player,
        DemoScene.pay,
        DemoScene.build,
        DemoScene.release,
      ]) {
        await pumpPhone(tester, scene, settle: false);
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.pumpAndSettle();
      expect(find.byType(ReleaseTab), findsOneWidget);
      expect(find.byType(BuildTab), findsNothing);
      expect(find.byType(WatchTab), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('with reduced motion the new one is there at once', (
      tester,
    ) async {
      await pumpPhone(tester, DemoScene.build, reducedMotion: true);
      await pumpPhone(
        tester,
        DemoScene.release,
        reducedMotion: true,
        settle: false,
      );
      expect(find.byType(BuildTab), findsNothing);
    });

    testWidgets('a scene starts fresh when it opens again', (tester) async {
      await pumpPhone(tester, DemoScene.pay);
      await tapOn(tester, control(StudioCopy.scanHint));
      await pumpPhone(tester, DemoScene.release);
      await pumpPhone(tester, DemoScene.pay);
      expect(control(StudioCopy.scanHint), findsOneWidget);
    });
  });

  for (final scene in DemoScene.values) {
    testWidgets('no maps, buses or routes in ${scene.name}', (tester) async {
      for (final size in <Size>[_upright, _lying]) {
        await pumpPhone(tester, scene, size: size);
        final words = <String>[
          for (final text in tester.widgetList<Text>(find.byType(Text)))
            ?text.data,
        ];
        expect(words, isNotEmpty);
        for (final word in words) {
          expect(
            word,
            isNot(
              matches(
                RegExp(
                  r'\b(map|bus|buses|route|stop|track)\b',
                  caseSensitive: false,
                ),
              ),
            ),
          );
        }
      }
    });
  }

  group('the colours can be read', () {
    final styles = <StudioStyle>[
      ...StudioStyle.brands,
      StudioStyle.dusk,
      StudioStyle.tideBefore,
    ];
    for (final night in <bool>[false, true]) {
      for (final brand in styles) {
        final style = brand.at(night: night);
        final before = brand == StudioStyle.tideBefore
            ? ' before the move'
            : '';
        test('${style.name}$before, ${night ? 'night' : 'day'}', () {
          const white = StudioStyle.onPrimary;
          for (final (what, colour, on, least)
              in <(String, Color, Color, double)>[
                ('text on the page', style.text, style.bg, 4.5),
                ('text on a tile', style.text, style.surface, 4.5),
                ('text on a quiet fill', style.text, style.quiet, 4.5),
                ('muted on the page', style.muted, style.bg, 4.5),
                ('muted on a tile', style.muted, style.surface, 4.5),
                ('muted on a quiet fill', style.muted, style.quiet, 4.5),
                ('white on a button', white, style.primary, 4.5),
                ('white on the full screen', white, style.flood, 4.5),
                // Signs and lines.
                ('brand on the page', style.accent, style.bg, 3),
                ('brand on a tile', style.accent, style.surface, 3),
                ('sign on the warm colour', style.onSun, style.sun, 3),
              ]) {
            expect(
              contrastOf(colour, on),
              greaterThanOrEqualTo(least),
              reason: what,
            );
          }
        });
      }
    }
  });

  group('the clock', () {
    testWidgets('runs only while something needs it', (tester) async {
      letItMove();
      await pumpPhone(tester, DemoScene.player, settle: false);
      await run(tester, const Duration(milliseconds: 600));
      expect(clockOf(tester).running, isTrue, reason: 'the video plays');
      final before = clockOf(tester).seconds;
      await run(tester, const Duration(seconds: 1));
      expect(clockOf(tester).seconds, greaterThan(before));

      await tester.tap(control(StudioCopy.pause));
      await run(tester, const Duration(milliseconds: 800));
      expect(clockOf(tester).running, isFalse);
      await tester.pumpAndSettle();
    });

    testWidgets('never starts with reduced motion', (tester) async {
      letItMove();
      for (final scene in DemoScene.values) {
        await pumpPhone(tester, scene, reducedMotion: true, settle: false);
        await run(tester, const Duration(seconds: 1));
        expect(clockOf(tester).running, isFalse, reason: scene.name);
        expect(tester.hasRunningAnimations, isFalse, reason: scene.name);
      }
    });
  });

  group('off the screen', () {
    Future<ScrollController> pumpInPage(
      WidgetTester tester,
      DemoScene scene,
    ) async {
      tester.view.physicalSize = const Size(600, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        host(
          // Slivers, like the real page: they only move when the page is laid out again. The large
          // cache keeps the phone built while it is off screen.
          CustomScrollView(
            controller: controller,
            scrollCacheExtent: const ScrollCacheExtent.pixels(4000),
            slivers: <Widget>[
              SliverToBoxAdapter(
                child: Align(
                  child: ActiveWhenVisible(
                    child: StudioPhone(scene: scene, size: _upright),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 3000)),
            ],
          ),
        ),
      );
      return controller;
    }

    testWidgets('one single jump stops the phone, and one brings it back', (
      tester,
    ) async {
      letItMove();
      final page = await pumpInPage(tester, DemoScene.player);
      await run(tester, const Duration(milliseconds: 600));
      expect(clockOf(tester).running, isTrue);

      // One frame draws the page at its new place. The answer comes right after it, without another
      // scroll.
      page.jumpTo(2400);
      await tester.pump();
      await tester.pump();
      expect(clockOf(tester).running, isFalse);
      expect(tester.hasRunningAnimations, isFalse);

      page.jumpTo(0);
      await tester.pump();
      await tester.pump();
      expect(clockOf(tester).running, isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the app does not build itself there', (tester) async {
      letItMove();
      final page = await pumpInPage(tester, DemoScene.build);
      await run(tester, const Duration(milliseconds: 100));
      page.jumpTo(2400);
      // On the screen the whole app is there after 4 seconds.
      await run(tester, const Duration(seconds: 5));
      expect(tester.hasRunningAnimations, isFalse);
      expect(finished(tester), isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a hidden browser tab stops it, too', (tester) async {
      letItMove();
      await pumpInPage(tester, DemoScene.player);
      await run(tester, const Duration(milliseconds: 600));
      expect(clockOf(tester).running, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(clockOf(tester).running, isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(clockOf(tester).running, isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a scroll builds nothing again while the answer is the same', (
      tester,
    ) async {
      final page = await pumpInPage(tester, DemoScene.build);
      await tester.pumpAndSettle();
      final built = <String>[];
      debugOnRebuildDirtyWidget = (element, _) =>
          built.add(element.widget.runtimeType.toString());
      for (var i = 1; i <= 20; i++) {
        page.jumpTo(i * 10);
        await tester.pump(const Duration(milliseconds: 16));
      }
      final whileSeen = List<String>.of(built);
      built.clear();
      page.jumpTo(2400);
      await tester.pump();
      await tester.pump();
      debugOnRebuildDirtyWidget = null;
      expect(whileSeen, isNot(contains('ActiveWhenVisible')));
      expect(whileSeen, isNot(contains('StudioPhone')));
      expect(whileSeen, isNot(contains('BuildTab')));
      // Only the answer "off the screen" builds it, once.
      expect(built.where((name) => name == 'ActiveWhenVisible'), hasLength(1));
    });
  });
}
