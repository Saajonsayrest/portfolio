import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'app.dart';
import 'design/licenses.dart';
import 'platform/dom.dart';
import 'platform/quiet_semantics.dart';
import 'start.dart';

void main() {
  // Real paths (`/work/`), not `/#/work/`, trailing slash kept. Must run before runApp.
  installUrlStrategy();
  SiteBinding.ensureInitialized();
  installLinksAndTouches();
  // Builds Flutter's accessible DOM next to the canvas so screen readers can read the page. It
  // rests while the page scrolls, see SiteBinding.
  SemanticsBinding.instance.ensureSemantics();
  registerFontLicences();
  startWithPictures();
  runApp(const SiteApp());
}
