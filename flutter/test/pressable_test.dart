import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/widgets/pressable.dart';

// A control that names itself hides what is inside it from a screen reader. Its tap was hidden too,
// so the control was read out and could not be used.
void main() {
  Future<int> tapsOf(
    WidgetTester tester, {
    String? label,
    bool exclude = false,
  }) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: Pressable(
            onPressed: () => taps++,
            semanticLabel: label,
            excludeSemantics: exclude,
            builder: (context, states) =>
                const SizedBox(width: 80, height: 48, child: Text('Next')),
          ),
        ),
      ),
    );
    final handle = tester.ensureSemantics();
    final node = tester.getSemantics(find.byType(Pressable));
    expect(node.flagsCollection.isButton, isTrue);
    expect(
      node.getSemanticsData().hasAction(SemanticsAction.tap),
      isTrue,
      reason: 'a screen reader must be able to press it',
    );
    node.owner!.performAction(node.id, SemanticsAction.tap);
    await tester.pump();
    handle.dispose();
    return taps;
  }

  testWidgets('a screen reader presses a control once', (tester) async {
    expect(await tapsOf(tester), 1);
  });

  testWidgets('a control with its own label can be pressed too', (
    tester,
  ) async {
    expect(await tapsOf(tester, label: 'Next app'), 1);
  });
}
