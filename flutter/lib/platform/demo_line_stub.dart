// For tests, which have no browser. The same names as demo_line_web.dart.
import 'package:flutter/foundation.dart';

import 'demo_state.dart';

void leaveAddressAlone() {}

void connectDemo(ValueNotifier<DemoState> state) {}

/// What a demo said last about the ground of its screen.
bool? debugTone;

void tellTone({required bool deep}) => debugTone = deep;
