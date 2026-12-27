import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sajon_portfolio/app.dart';
import 'package:sajon_portfolio/design/theme_controller.dart';
import 'package:sajon_portfolio/router/router.dart';
import 'package:sajon_portfolio/shell/footer.dart';
import 'package:sajon_portfolio/shell/theme_toggle.dart';
import 'package:sajon_portfolio/widgets/reveal.dart';

/// The four window sizes every page is checked at (plan/06-tasks.md, phase 1), plus the
/// smallest phones (plan/02-design.md asks for a check down to 320).
const Map<String, Size> kSizes = <String, Size>{
  '320': Size(320, 640),
  '360': Size(360, 800),
  '768': Size(768, 1024),
  '1280': Size(1280, 800),
  '1920': Size(1920, 1080),
};

/// Real devices, for the checks that a page works everywhere: the smallest and the usual phones,
/// a phone on its side, a folding phone open, tablets both ways, laptops and large screens.
const Map<String, Size> kDevices = <String, Size>{
  'small phone': Size(320, 568),
  'phone': Size(390, 844),
  'large phone': Size(430, 932),
  'phone on its side': Size(844, 390),
  'small phone on its side': Size(568, 320),
  'fold open': Size(673, 841),
  'tablet mini': Size(744, 1133),
  'tablet': Size(820, 1180),
  'tablet on its side': Size(1180, 820),
  'large tablet': Size(1024, 1366),
  'small laptop': Size(1280, 720),
  'laptop': Size(1440, 900),
  'desktop': Size(1920, 1080),
  'large desktop': Size(2560, 1440),
};

/// The four sizes used for golden images.
const List<String> kGoldenSizes = <String>['360', '768', '1280', '1920'];

/// Starts the real app on [location] at [size]. Everything is revealed at once, the footer year
/// is fixed, and the window is put back when the test ends.
Future<GoRouter> pumpSite(
  WidgetTester tester, {
  required Size size,
  String location = '/',
  bool light = false,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  footerNow = () => DateTime(2026, 12, 9);
  final router = buildRouter(initialLocation: location);
  addTearDown(router.dispose);

  await tester.pumpWidget(
    RevealScope(
      showAll: true,
      child: SiteApp(
        router: router,
        themeController: ThemeController(initialLight: light),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  }
  return router;
}

/// Starts the app at [width] and grows the window until the whole page fits, so one image shows
/// everything from the top bar to the footer. Used for the "whole page" goldens.
Future<GoRouter> pumpFullPage(
  WidgetTester tester, {
  required double width,
  String location = '/',
  bool light = false,
}) async {
  // Start taller than any page, so every section is built and measured exactly. A lazy list
  // only guesses the height of what it has not built yet.
  final router = await pumpSite(
    tester,
    size: Size(width, 20000),
    location: location,
    light: light,
  );
  final list = tester.renderObject<RenderSliverList>(
    find.byType(SliverList).first,
  );
  final footer = tester.getSize(find.byType(Footer)).height;
  final height = (list.geometry!.scrollExtent + footer).ceilToDouble();
  tester.view.physicalSize = Size(width, height);
  await tester.pumpAndSettle();
  await settleImages(tester);
  return router;
}

/// Taps the theme toggle. The switch first takes a picture of the old look, which finishes
/// outside the test clock, so this waits for it and runs one frame.
Future<void> tapThemeToggle(WidgetTester tester) async {
  await tester.tap(find.byType(ThemeToggle));
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
  });
  await tester.pump();
}

/// After a click or Enter on a path link. A link asks the browser's link handling to open the
/// page, and that answer arrives outside the test clock, so `pumpAndSettle` alone ends the test
/// before the page has changed (and the late answer then lands on the next test).
Future<void> settleAfterLink(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  });
  await tester.pumpAndSettle();
}

/// Waits for pictures to decode. They load outside the test clock, so `pumpAndSettle` alone
/// can take a golden before a screenshot has appeared.
Future<void> settleImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  });
  await tester.pumpAndSettle();
}

/// The location go_router reports, for example `/work`.
String locationOf(GoRouter router) =>
    router.routeInformationProvider.value.uri.toString();

/// Scrolls the page to its end. The list only guesses its length until the last section is built,
/// so one jump can stop short of the real end.
Future<void> scrollToBottom(WidgetTester tester) async {
  final position = tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position;
  for (var i = 0; i < 10; i++) {
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    if (position.pixels == position.maxScrollExtent) {
      return;
    }
  }
}
