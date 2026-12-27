{{flutter_js}}
{{flutter_build_config}}

// Loads the app into #app, then swaps the static shell for it.
//
// The page is a real HTML page first (see web/index.html). The app fades in on its first frame.
// If the app never starts (old browser, blocked script, engine error) the shell stays, and it is a
// complete readable site.
(function () {
  var root = document.documentElement;
  var host = document.getElementById('app');
  var swapped = false;
  var scheduled = false;
  var firstFrame = false;
  // The home page also waits for the pictures on its phone, so the phone is never empty for a
  // moment after the fade. The app says so with its own event. Other pages have nothing to wait for.
  var screenReady = location.pathname !== '/';

  // While this page covers the app, the app skips its entrance animations (see shellStillCovers in
  // lib/platform/dom_web.dart). Its first frame is already the final picture, the same as this
  // page, so the fade can start almost at once. The wait is only for the first paint to settle.
  var settle = 150;
  // The most the fade waits for the pictures of the first screen, counted from the first frame.
  var screenWait = 1000;

  function mark(name) {
    try { performance.mark(name); } catch (ignored) { /* only a timing note, nothing depends on it */ }
  }

  function swapWhenReady() {
    if (scheduled || !firstFrame || !screenReady) return;
    scheduled = true;
    setTimeout(swap, settle);
  }

  function swap() {
    if (swapped) return;
    swapped = true;
    mark('app-ready');
    // 1. Fade the app in over the shell.
    root.classList.add('app-ready');
    // The hero title opens now, when the visitor can see it (onceAppShown in dom_web.dart).
    window.dispatchEvent(new Event('app-shown'));
    // 2. After the fade (160 ms in index.html), take the shell out of sight and out of the tab
    // order. It stays in the page.
    setTimeout(function () {
      var shell = document.getElementById('shell');
      if (shell) {
        shell.setAttribute('aria-hidden', 'true');
        shell.setAttribute('inert', '');
      }
      root.classList.add('shell-hidden');
    }, 220);
  }

  // The engine fires this event on its first painted frame. It is not in the public docs, so there
  // is a second way in below.
  window.addEventListener('flutter-first-frame', function () {
    mark('flutter-first-frame');
    firstFrame = true;
    setTimeout(function () {
      screenReady = true;
      swapWhenReady();
    }, screenWait);
    swapWhenReady();
  }, { once: true });

  window.addEventListener('flutter-first-screen-ready', function () {
    mark('flutter-first-screen-ready');
    screenReady = true;
    swapWhenReady();
  }, { once: true });

  // No local font fallback exists, so a glyph the bundled fonts lack shows a blank box. The default
  // address would send the visitor's browser to a Google server for it.
  var config = {
    hostElement: host,
    fontFallbackBaseUrl: '/fallback-fonts/',
  };

  _flutter.loader.load({
    config: config,
    onEntrypointLoaded: async function (engineInitializer) {
      try {
        var runner = await engineInitializer.initializeEngine(config);
        await runner.runApp();
        // The app is running. If the first frame event never came, swap anyway after a short wait.
        setTimeout(swap, 1500);
      } catch (error) {
        // The shell stays, and the loader that covered it steps aside.
        root.classList.add('app-failed');
        console.error('The app did not start. The static page stays.', error);
      }
    },
  });
})();
