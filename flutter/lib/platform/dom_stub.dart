// Stand-ins for the browser, used by `flutter test` and `dart run` on the VM.

bool _storedDark = false;

/// The VM has no address bar, so there is nothing to set up.
void installUrlStrategy() {}

/// The VM has no anchors and no touches of a browser, so `Link` stays the one of the package.
void installLinksAndTouches() {}

final List<void Function()> _historyListeners = <void Function()>[];

/// Calls [onMove] each time the visitor uses the browser's Back or Forward button. Returns a
/// function that stops listening. The VM has no browser history, so nothing calls it unless a
/// test does, through [debugFireHistoryMove].
void Function() onBrowserHistoryMove(void Function() onMove) {
  _historyListeners.add(onMove);
  return () => _historyListeners.remove(onMove);
}

/// Tests only (it exists in this file alone): pretends the visitor pressed Back.
void debugFireHistoryMove() {
  for (final listener in List<void Function()>.of(_historyListeners)) {
    listener();
  }
}

bool _shellCovers = false;

/// True while the static page still covers the app. The VM has no static page, so it is false
/// unless a test sets it with [debugSetShellCovers].
bool shellStillCovers() => _shellCovers;

/// Tests only (it exists in this file alone): pretends the static page still covers the app.
void debugSetShellCovers({required bool covers}) {
  _shellCovers = covers;
}

final List<void Function()> _appShownListeners = <void Function()>[];

/// Calls [onShown] as soon as the visitor can see the app: at once when nothing covers it, or when
/// the static page fades away. The VM has no static page, so a test that covers the app uncovers it
/// with [debugFireAppShown].
void onceAppShown(void Function() onShown) {
  if (_shellCovers) {
    _appShownListeners.add(onShown);
  } else {
    onShown();
  }
}

/// Tests only (it exists in this file alone): pretends the static page has just faded away.
void debugFireAppShown() {
  _shellCovers = false;
  final waiting = List<void Function()>.of(_appShownListeners);
  _appShownListeners.clear();
  for (final listener in waiting) {
    listener();
  }
}

/// Paints the browser's own bar (Safari and Chrome on a phone) in the colour at the top of the
/// page. The VM has no browser, so it only remembers the last colour, for [debugBrowserBar].
void paintBrowserBar(int rgb) => debugBrowserBar = rgb;

/// Tests only: the last colour given to [paintBrowserBar], or null.
int? debugBrowserBar;

int _firstScreenAnnouncements = 0;

/// Tells the page that the pictures of the first screen are loaded. The VM has no page to tell,
/// so it only counts, for [debugFirstScreenAnnouncements].
void announceFirstScreenReady() {
  _firstScreenAnnouncements++;
}

/// Tests only (it exists in this file alone): how many times the first screen was announced.
int debugFirstScreenAnnouncements() => _firstScreenAnnouncements;

/// True when the visitor chose the dark theme on an earlier visit.
bool readStoredDarkTheme() => _storedDark;

/// Dark stores `theme=dark`. Light is the default, so choosing it removes the key.
void writeStoredDarkTheme({required bool dark}) {
  _storedDark = dark;
}
