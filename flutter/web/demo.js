// The live phone of /services/. The demos on it are a real Flutter app (lib/main_demo.dart).
//
// The page never waits for it and never moves with it. The browser scrolls pictures of the six demos
// over the phone, the same way as on Home. When the page stands still, the live demo comes up over its
// own picture, and it goes away before the picture moves again. If Flutter cannot run here, the
// pictures stay, and nothing is missing from the page.
(function () {
  'use strict';
  var hero = document.querySelector('.sh-demos');
  if (!hero) return;
  var root = document.documentElement;
  var live = hero.querySelector('.sh-live');
  var screen = hero.querySelector('.sh-screen');
  var tray = hero.querySelector('.sh-tray');
  var screens = [].slice.call(hero.querySelectorAll('.sh-scr'));
  var icons = [].slice.call(hero.querySelectorAll('.sh-dock a'));
  // The width of the live screen inside (StudioScreen.size in lib/showcase/studio_screen.dart).
  var WIDTH = 318;
  var QUIET = 170;

  var front = 0, stands = true; // Which picture is on the phone, and whether it stands still.
  var ready = false; // The live phone runs and has shown that it can draw.
  var seen = true, asked = 0, timer = 0;

  function night() { return root.dataset.theme === 'dark'; }

  // The pictures by day and by night.
  function dress() {
    [].forEach.call(hero.querySelectorAll('.sh-scr picture > *'), function (part) {
      var name = part.tagName === 'IMG' ? 'src' : 'srcset';
      var now = part.getAttribute(name);
      var next = now.replace(/(-night)?\.webp$/, night() ? '-night.webp' : '.webp');
      if (next !== now) part.setAttribute(name, next);
    });
  }

  // How much of the screen the tray of a small window lies over.
  function covered() {
    var box = screen.getBoundingClientRect(), over = tray.getBoundingClientRect();
    return over.width ? Math.max(0, box.bottom - over.top) / box.width * WIDTH : 0;
  }

  // The glass over the phone follows its screen. A live demo can turn from deep to light under it.
  // web/site.js reads this.
  var tone = null, last = 0;
  function wear(next) {
    if (next) hero.dataset.live = next; else delete hero.dataset.live;
    hero.dispatchEvent(new Event('tone'));
  }
  window.addEventListener('demo-tone', function (event) {
    tone = event.detail;
    if (live.classList.contains('on')) wear(tone);
  });

  function hide() {
    clearTimeout(timer);
    asked = 0;
    if (!live.classList.contains('on')) return;
    live.classList.remove('on');
    live.inert = true;
    window.siteDemo.rest();
    wear(null);
  }

  // Once nothing has moved for a moment.
  function plan() {
    clearTimeout(timer);
    if (!ready || !front || !stands || !seen || live.classList.contains('on')) return;
    timer = setTimeout(function () {
      asked = front;
      if (last !== front) { last = front; tone = null; /* another demo starts fresh */ }
      window.siteDemo.show(front - 1, night(), covered());
    }, QUIET);
  }

  window.addEventListener('demo-drawn', function () {
    if (!ready || !asked) return;
    if (asked === front && stands) {
      live.classList.add('on');
      live.inert = false;
      wear(tone);
    } else window.siteDemo.rest();
  });

  // From web/site.js, each time another picture comes and when it begins or ends to stand still.
  hero.addEventListener('screen', function (event) {
    front = event.detail.screen;
    stands = event.detail.stands;
    screens.forEach(function (each) { each.classList.remove('picked'); });
    hide();
    plan();
  });
  window.addEventListener('scroll', plan, { passive: true });
  window.addEventListener('theme', function () { dress(); hide(); plan(); });
  window.addEventListener('resize', function () { hide(); plan(); });
  new IntersectionObserver(function (entries) {
    seen = entries[entries.length - 1].isIntersecting;
    if (seen) plan(); else hide();
  }).observe(screen);

  // With less motion, in a low window and in a browser without scroll timelines the phone is not tied to
  // the scroll (no `moves` from web/site.js). Then an icon opens its demo right there.
  hero.addEventListener('click', function (event) {
    var link = event.target.closest('[data-step]');
    if (!link || hero.classList.contains('moves') || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    hide();
    front = +link.dataset.step;
    stands = true;
    screens.forEach(function (each, i) { each.classList.toggle('picked', i === front); });
    icons.forEach(function (icon) {
      if (+icon.dataset.step === front) icon.setAttribute('aria-current', 'true');
      else icon.removeAttribute('aria-current');
    });
    plan();
  });

  // ---------------------------------------------------------------------------------------------
  // THE START

  function giveUp() {
    try { sessionStorage.setItem('no-demo', '1'); } catch (ignored) { /* it tries again on the next page */ }
  }

  // A phone whose graphics cannot do it says nothing and leaves the canvas empty. An empty screen must
  // never cover a picture. Only ask after `demo-started`: getContext on a canvas that the engine has not
  // taken yet would take it away from the engine for good.
  function hasDrawn() {
    var canvases = [];
    (function look(node) {
      if (node.nodeName === 'CANVAS') canvases.push(node);
      if (node.shadowRoot) look(node.shadowRoot);
      for (var child = node.firstElementChild; child; child = child.nextElementSibling) look(child);
    })(live);
    var probe = document.createElement('canvas');
    probe.width = probe.height = 12;
    var pen = probe.getContext('2d', { willReadFrequently: true });
    try {
      canvases.forEach(function (canvas) { if (canvas.width && canvas.height) pen.drawImage(canvas, 0, 0, 12, 12); });
      var data = pen.getImageData(0, 0, 12, 12).data;
      for (var i = 3; i < data.length; i += 4) if (data[i] > 8) return true;
    } catch (ignored) { return true; /* this browser does not let us look */ }
    // One engine draws straight onto the page (Firefox, older Safari). Its picture cannot be read back
    // later, but its context says when the graphics have failed.
    return canvases.some(function (canvas) {
      var gl = canvas.getContext('webgl2') || canvas.getContext('webgl');
      return !!gl && !gl.isContextLost();
    });
  }

  // Starting takes the browser some work, so it waits for a moment when nobody moves the page.
  var touched = 0;
  ['pointerdown', 'wheel', 'touchmove', 'scroll', 'keydown'].forEach(function (name) {
    window.addEventListener(name, function () { touched = performance.now(); }, { passive: true });
  });
  function whenQuiet(go) {
    if (performance.now() - touched > 400) go();
    else setTimeout(function () { whenQuiet(go); }, 200);
  }

  // For web/flutter_bootstrap.js, before it sets the engine up.
  window.siteQuiet = function () { return new Promise(whenQuiet); };

  // From web/flutter_bootstrap.js: the engine is there and waits for its start.
  window.siteEngineReady = function (runner) {
    whenQuiet(function () {
      window.addEventListener('demo-started', function () {
        if (!hasDrawn()) return giveUp();
        ready = true;
        plan();
      }, { once: true });
      Promise.resolve(runner.runApp()).catch(function (error) {
        console.error('The live phone did not start. Its pictures stay.', error);
        giveUp();
      });
    });
  };
  window.siteEngineFailed = giveUp;

  function fetchDemo() {
    var line = navigator.connection || {};
    var before = null;
    try { before = sessionStorage.getItem('no-demo'); } catch (ignored) { /* no storage */ }
    if (before || line.saveData || /2g/.test(line.effectiveType || '')) return;
    var file = document.createElement('script');
    file.src = 'flutter_bootstrap.js';
    file.onerror = giveUp;
    document.body.appendChild(file);
  }

  dress();
  // After the page has everything it needs itself.
  if (document.readyState === 'complete') fetchDemo();
  else window.addEventListener('load', function () { setTimeout(function () { whenQuiet(fetchDemo); }, 700); });
})();
