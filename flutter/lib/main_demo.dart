// The live phone of /services/: the only part of the published site that runs in Flutter while a
// visitor looks at it. The page around it is HTML from lib/content/, web/demo.js starts this app
// inside the screen of its phone and says which demo is open.
//
// tool/build.sh builds this file. lib/main.dart is the whole site as one Flutter app, for work on the
// computer (`flutter run -d chrome`).
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'design/licenses.dart';
import 'platform/demo_line.dart';
import 'showcase/studio_phone.dart';
import 'showcase/studio_screen.dart';
import 'showcase/studio_tone.dart';

void main() {
  leaveAddressAlone();
  WidgetsFlutterBinding.ensureInitialized();
  // A screen reader gets the buttons of the demos.
  SemanticsBinding.instance.ensureSemantics();
  registerFontLicences();
  final state = ValueNotifier<DemoState>(const DemoState());
  connectDemo(state);
  runApp(DemoApp(state));
}

class DemoApp extends StatelessWidget {
  const DemoApp(this.state, {super.key});

  final ValueNotifier<DemoState> state;

  @override
  Widget build(BuildContext context) => MaterialApp(
    // Without a title and without a route the app never touches the tab and the address of the page.
    // ignore: avoid_redundant_argument_values
    title: null,
    debugShowCheckedModeBanner: false,
    color: Colors.black,
    builder: (context, _) => ValueListenableBuilder<DemoState>(
      valueListenable: state,
      // While the page shows its picture, nothing in the live screen moves.
      builder: (context, now, _) => TickerMode(
        enabled: now.runs,
        child: NotificationListener<StudioTone>(
          onNotification: (tone) {
            tellTone(deep: tone.deep);
            return true;
          },
          child: StudioScreen(
            scene: DemoScene.values[now.scene],
            night: now.night,
            covered: now.covered,
          ),
        ),
      ),
    ),
  );
}
