// Takes the pictures of the six demos for the page of /services/. They stand on its phone until the
// live one is there, and while the page moves. Run it through tool/shots.sh.
//
//   build/demo-shots/demo-<name>[-full][-night].png   "full" is without the tray of a phone
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/showcase/studio_phone.dart';
import 'package:sajon_portfolio/showcase/studio_screen.dart';

void main() {
  const folder = 'build/demo-shots';
  // How far the live demo has come when its picture was taken, in milliseconds.
  const wait = int.fromEnvironment('WAIT', defaultValue: 1600);

  for (final scene in DemoScene.values) {
    for (final full in <bool>[false, true]) {
      for (final night in <bool>[false, true]) {
        final name =
            'demo-${scene.name}${full ? '-full' : ''}${night ? '-night' : ''}';
        testWidgets(name, (tester) async {
          // Tests draw a shadow as a solid block unless told otherwise.
          debugDisableShadows = false;
          final boundary = GlobalKey();
          tester.view
            ..physicalSize = StudioScreen.size
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              builder: (context, _) => RepaintBoundary(
                key: boundary,
                child: StudioScreen(
                  scene: scene,
                  night: night,
                  covered: full ? 0 : StudioScreen.usuallyCovered,
                ),
              ),
            ),
          );
          for (var t = 0; t < wait; t += 50) {
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.runAsync(() async {
            final layer =
                boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await layer.toImage(
              pixelRatio: 720 / StudioScreen.size.width,
            );
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            File('$folder/$name.png')
              ..parent.createSync(recursive: true)
              ..writeAsBytesSync(bytes!.buffer.asUint8List());
          });
          debugDisableShadows = true;
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
