{{flutter_js}}
{{flutter_build_config}}

// Fetches the Flutter engine and the app and gets them ready, and does not start them.
//
// On the site that is the live phone of /services/ (lib/main_demo.dart). web/demo.js puts this file on
// the page after everything else, and decides when the app starts and when it is seen. If anything here
// goes wrong, the phone keeps its pictures. With `flutter run` it is the whole site as one app, in #app
// (web/site.js).
(function () {
  // No local font fallback exists, so a glyph the bundled fonts lack shows a blank box. The default
  // address would send the visitor's browser to a Google server for it.
  var config = {
    hostElement: document.querySelector('.sh-live') || document.getElementById('app'),
    fontFallbackBaseUrl: '/fallback-fonts/',
  };

  // The fast engine draws on a thread of its own. Flutter gives it to Chrome and not yet to Safari.
  // Safari 26.2 and later have everything it needs, so they get it here too, with a way back: a note
  // is kept from before the start until ten seconds after the first frame. When a tab dies, Safari
  // loads it again by itself. If the note is still there then, the fast engine did not live that long,
  // and this browser stays on the other one. The note belongs to one tab (sessionStorage), because a
  // second tab that is opened in those ten seconds is no crash.
  var fast = (function () {
    var key = 'fast-engine';
    var version = /Version\/(\d+)\.(\d+)/.exec(navigator.userAgent);
    var able = navigator.vendor === 'Apple Computer, Inc.' && !!version &&
        (+version[1] > 26 || (+version[1] === 26 && +version[2] >= 2));
    function giveUp() {
      try { localStorage.setItem(key, 'off'); } catch (ignored) { /* the next visit tries again */ }
    }
    function lived() {
      try { sessionStorage.removeItem(key); } catch (ignored) { /* there was no note */ }
    }
    var on = false;
    try {
      if (able && sessionStorage.getItem(key) === 'starting') giveUp();
      lived();
      on = able && localStorage.getItem(key) !== 'off';
    } catch (ignored) { /* no storage, so there would be no way back */ }
    return {
      on: on,
      // The engine only waits until the app starts, so the note is written then.
      starting: function () {
        if (!on) return;
        sessionStorage.setItem(key, 'starting');
        window.addEventListener('flutter-first-frame', function () { setTimeout(lived, 10000); }, { once: true });
        // Leaving the page early is no crash.
        window.addEventListener('pagehide', lived, { once: true });
      },
      giveUp: giveUp,
    };
  })();
  config.wasmAllowList = { blink: true, webkit: fast.on, gecko: false, unknown: false };

  _flutter.loader.load({
    config: config,
    onEntrypointLoaded: async function (engineInitializer) {
      try {
        // Everything is fetched by now. Setting it up holds the page for a moment, so not in a scroll.
        if (window.siteQuiet) await window.siteQuiet();
        var runner = await engineInitializer.initializeEngine(config);
        window.siteEngineReady({
          runApp: function () {
            fast.starting();
            return runner.runApp();
          },
        });
      } catch (error) {
        // The next visit uses the other engine. This page stays as it is.
        fast.giveUp();
        console.error('The engine did not start. The page stays.', error);
        window.siteEngineFailed();
      }
    },
  });
})();
