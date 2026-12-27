import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/routes.dart';

import 'support/pump_site.dart';

// Every route on every device: no overflow, no exception, from the top of the page to its end. An
// overflow is a Flutter error, so any one of them fails the test.
void main() {
  final paths = <String>[
    ...siteRoutes.map((route) => route.path),
    '/this-page-does-not-exist/',
  ];

  for (final device in kDevices.entries) {
    for (final path in paths) {
      testWidgets('${device.key}: $path lays out without errors', (
        tester,
      ) async {
        await pumpSite(
          tester,
          size: device.value,
          location: path,
          light: device.key.length.isEven,
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(Scrollable), findsWidgets);

        // The page never moves sideways, and every section down to the footer is built.
        final page = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        expect(page.position.axis, Axis.vertical);
        await scrollToBottom(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
