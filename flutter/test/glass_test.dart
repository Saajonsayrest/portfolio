import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/design/shape.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/widgets/glass.dart';

// The shadow of a glass pane starts at the edge of the pane and fades out in one go. It once had a
// clean strip and then a hard line 14 px under the glass, which looked like a second pane.
void main() {
  const pane = Rect.fromLTWH(60, 60, 240, 60);

  /// How strong the shadow is, 0 to 255, going straight down through the middle of the pane.
  Future<List<int>> down(void Function(Canvas canvas) paint) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..translate(pane.left, pane.top);
    paint(canvas);
    final image = await recorder.endRecording().toImage(360, 240);
    final bytes = (await image.toByteData())!;
    final x = pane.center.dx.round();
    return <int>[
      for (var y = 0; y < 240; y++) bytes.getUint8((y * 360 + x) * 4 + 3),
    ];
  }

  /// The largest step up on the way down from the pane: more than a rounding step is a visible line.
  int worstRise(List<int> column) {
    var worst = 0;
    for (var y = pane.bottom.round() + 1; y < column.length; y++) {
      final rise = column[y] - column[y - 1];
      if (rise > worst) worst = rise;
    }
    return worst;
  }

  testWidgets('is a solid pane for somebody who asked for strong contrast', (
    tester,
  ) async {
    Future<void> pump({required bool strong}) => tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(highContrast: strong),
        child: Theme(
          data: buildTheme(SiteColors.light),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: Glass(tint: Color(0xFFFFFFFF), child: Text('Work')),
          ),
        ),
      ),
    );
    final solid = find.descendant(
      of: find.byType(Glass),
      matching: find.byType(DecoratedBox),
    );
    await pump(strong: false);
    expect(solid, findsNothing);
    await pump(strong: true);
    final box = tester.widget<DecoratedBox>(solid).decoration as BoxDecoration;
    expect(box.color, const Color(0xFFFFFFFF));
  });

  testWidgets('the shadow touches the pane and has no second line', (
    tester,
  ) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    await tester.runAsync(() async {
      final column = await down(
        (canvas) => ShadowAround(
          radius: Corners.full,
          layers: Shadows.soft(),
        ).paint(canvas, pane.size),
      );
      expect(column[pane.center.dy.round()], 0, reason: 'the glass is clean');
      expect(column[pane.bottom.round() + 1], greaterThan(10));
      expect(worstRise(column), lessThanOrEqualTo(1));

      // The old way, so this test is known to see the line it is looking for.
      final old = await down((canvas) {
        for (final layer in Shadows.soft()) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              (Offset.zero & pane.size).shift(layer.offset),
              const Radius.circular(30),
            ),
            BoxShadow(
              color: layer.color,
              blurRadius: layer.blurRadius,
              blurStyle: BlurStyle.outer,
            ).toPaint(),
          );
        }
      });
      expect(worstRise(old), greaterThan(5));
    });
    debugDisableShadows = true;
  });
}
