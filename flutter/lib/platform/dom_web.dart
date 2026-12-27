// The real browser side of lib/platform/dom.dart. Same names as dom_stub.dart.
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:web/web.dart' as web;

import '../content/static_pages.dart' show darkBackground, lightBackground;
import 'url_slash.dart';

export 'links_web.dart' show installLinksAndTouches;

/// Real paths (`/work/`), not `/#/work/`, and the address bar keeps the trailing slash.
///
/// The server, the prerendered pages, the canonical links and the sitemap all use `/work/`. The
/// router's own form is `/work`, and without this the app rewrote the address bar to `/work` as
/// soon as it started, so a reload bounced through a redirect and shared links lost the slash.
/// The router still sees the slashless form, so its routes and tests are unchanged.
void installUrlStrategy() {
  ui_web.urlStrategy = const _SlashUrlStrategy();
}

/// Flutter's path strategy (`PathUrlStrategy`) with the slash handling added. Pushing, replacing,
/// going back and the pop-state listener are the engine's own, from [ui_web.HashUrlStrategy]. The
/// page's `<base href="/">` (checked by tool/build.sh) means there is no base path to strip.
class _SlashUrlStrategy extends ui_web.HashUrlStrategy {
  const _SlashUrlStrategy() : super(_location);

  static const ui_web.PlatformLocation _location =
      ui_web.BrowserPlatformLocation();

  /// What the router reads: the path and query, without a trailing slash.
  @override
  String getPath() =>
      withoutTrailingSlash(_location.pathname + _location.search);

  /// What the browser shows: with a trailing slash.
  @override
  String prepareExternalUrl(String internalUrl) =>
      withTrailingSlash(internalUrl.isEmpty ? '/' : internalUrl);
}

/// Calls [onMove] each time the visitor uses the browser's Back or Forward button, which the
/// browser reports as a `popstate` event. A click on a link, which adds a history entry, does
/// not fire it. Returns a function that stops listening.
void Function() onBrowserHistoryMove(void Function() onMove) {
  final listener = ((web.Event _) => onMove()).toJS;
  web.window.addEventListener('popstate', listener);
  return () => web.window.removeEventListener('popstate', listener);
}

/// True while the static page (web/index.html) still covers the app, so nobody can see an entrance
/// animation play. `web/flutter_bootstrap.js` adds the `app-ready` class when it fades the app in.
///
/// An entrance that nobody sees only delays the fade, so the entrances skip themselves while this
/// is true and the swap can happen as soon as the first screen is painted.
bool shellStillCovers() =>
    web.document.documentElement?.classList.contains('app-ready') == false;

/// Calls [onShown] as soon as the visitor can see the app: at once when nothing covers it, or when
/// `web/flutter_bootstrap.js` fades the static page away and fires `app-shown`.
void onceAppShown(void Function() onShown) {
  if (!shellStillCovers()) {
    onShown();
    return;
  }
  web.window.addEventListener(
    'app-shown',
    ((web.Event _) => onShown()).toJS,
    web.AddEventListenerOptions(once: true),
  );
}

/// Paints the browser's own bar (Safari and Chrome on a phone) in the colour at the top of the
/// page, given as 0xRRGGBB.
void paintBrowserBar(int rgb) {
  final hex = (rgb & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  web.document
      .querySelector('meta[name="theme-color"]')
      ?.setAttribute('content', '#$hex');
}

/// Tells the page that the pictures of the first screen are loaded, so the fade-in can start. The
/// page waits at most one second for this and then fades in anyway.
void announceFirstScreenReady() {
  web.window.dispatchEvent(web.Event('flutter-first-screen-ready'));
}

const String _themeKey = 'theme';
const String _darkValue = 'dark';

/// True when the visitor chose the dark theme on an earlier visit.
///
/// Read synchronously so the very first frame already has the right theme. Storage can throw
/// (private modes, blocked cookies), and then the site simply starts light.
bool readStoredDarkTheme() {
  try {
    return web.window.localStorage.getItem(_themeKey) == _darkValue;
  } catch (_) {
    return false;
  }
}

/// Dark stores `theme=dark`. Light is the default, so choosing it removes the key.
///
/// It also tells the page, so the browser's address bar colour follows the choice and the static
/// shell (hidden, but still in the page) matches if it is ever shown again.
void writeStoredDarkTheme({required bool dark}) {
  try {
    if (dark) {
      web.window.localStorage.setItem(_themeKey, _darkValue);
    } else {
      web.window.localStorage.removeItem(_themeKey);
    }
  } catch (_) {
    // Nothing to do. The choice still applies for this visit.
  }
  web.document.documentElement?.setAttribute(
    'data-theme',
    dark ? 'dark' : 'light',
  );
  web.document
      .querySelector('meta[name="theme-color"]')
      ?.setAttribute('content', dark ? darkBackground : lightBackground);
}
