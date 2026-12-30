// The living parts of the page. The page itself is complete without this file.
//
// 1. THE BARS  the border around the name, the drop under the open page, the light on the glass.
// 2. THE PAGE  the few numbers the browser needs to move the phone of the first screen by itself
//              (web/index.html), and what lies under the bars.
//
// Nothing here moves unless the visitor moves something. Two pages have a file of their own:
// web/demo.js runs the live phone of Services, and web/brief.js the form of Contact.
(function () {
  'use strict';
  var root = document.documentElement;
  var bars = document.getElementById('bars');
  var shell = document.getElementById('shell');

  if (!bars || !shell) {
    // `flutter run`: tool/prerender.dart has not written the page, so there is only the whole app.
    var app = document.body.appendChild(document.createElement('div'));
    app.id = 'app';
    app.style.cssText = 'position:fixed;top:0;right:0;bottom:0;left:0';
    window.siteEngineReady = function (runner) { runner.runApp(); };
    window.siteEngineFailed = function () {};
    var start = document.createElement('script');
    start.src = 'flutter_bootstrap.js';
    document.body.appendChild(start);
    return;
  }
  var me = bars.querySelector('.bar-me');
  var pages = bars.querySelector('.bar-pages');
  var drop = bars.querySelector('.bar-drop');
  var themeButton = bars.querySelector('.bar-theme');
  var hero = shell.querySelector('.sh-hero');
  var still = matchMedia('(prefers-reduced-motion: reduce)');
  var wide = matchMedia('(min-width: 1024px) and (min-height: 560px) and (min-aspect-ratio: 11/10)');
  var tall = matchMedia('(min-height: 560px)');

  function clamp(value, low, high) { return Math.min(high, Math.max(low, value)); }

  // ---------------------------------------------------------------------------------------------
  // 1. THE BARS

  // The name. Its border fills up as far as the page is scrolled.
  var mark = (function () {
    var line = me.querySelector('.bar-way');
    var name = me.querySelector('span');
    var at = 0;
    return {
      measure: function () {
        // The width with the name in it. A browser can only move from one number to another.
        var room = parseFloat(getComputedStyle(me).paddingRight);
        me.style.setProperty('--whole', Math.ceil(name.offsetLeft + name.offsetWidth + room) + 'px');
      },
      set: function (progress) {
        var next = Math.round(clamp(progress, 0, 1) * 500) / 500;
        if (next === at) return;
        at = next;
        line.style.setProperty('--at', at);
      },
    };
  })();

  // `deep` wants white words. `bright` wants dark ones by day, and at night the block is dark too.
  // `light` is a light picture, which stays light at night.
  function setTone(name, tone) {
    if (bars.dataset[name] !== tone) bars.dataset[name] = tone;
  }

  // The drop under the open page. It goes to the link under the pointer and back.
  function moveDrop(link, quiet) {
    if (!link) { drop.style.setProperty('--dop', 0); return; }
    if (quiet) drop.style.transition = 'none';
    drop.style.setProperty('--dx', link.offsetLeft + 'px');
    drop.style.setProperty('--dw', link.offsetWidth + 'px');
    drop.style.setProperty('--dop', 1);
    if (quiet) { void drop.offsetWidth; drop.style.transition = ''; }
  }
  function restDrop(quiet) { moveDrop(pages.querySelector('[aria-current]'), quiet); }

  pages.addEventListener('pointerover', function (event) {
    var link = event.target.closest('a:not(.bar-start)');
    if (link && event.pointerType === 'mouse') {
      moveDrop(link, drop.style.getPropertyValue('--dop') !== '1');
    }
  });
  pages.addEventListener('pointerleave', function () { restDrop(false); });

  // The light on the glass leans to the pointer and blooms under a finger.
  [].forEach.call(bars.querySelectorAll('.glass'), function (pane) {
    function lamp(event, strength) {
      var box = pane.getBoundingClientRect();
      pane.style.setProperty('--mx', event.clientX - box.left + 'px');
      pane.style.setProperty('--my', event.clientY - box.top + 'px');
      pane.style.setProperty('--lamp', strength);
    }
    pane.addEventListener('pointermove', function (event) { lamp(event, event.pointerType === 'mouse' ? .34 : .5); });
    pane.addEventListener('pointerdown', function (event) { lamp(event, .55); });
    ['pointerleave', 'pointerup', 'pointercancel'].forEach(function (name) {
      pane.addEventListener(name, function (event) {
        if (name !== 'pointerup' || event.pointerType !== 'mouse') pane.style.setProperty('--lamp', 0);
      });
    });
  });

  // Real glass bends what is behind its edge, and red light a little more than blue. Only Chromium can
  // do that to a page (Safari and Firefox drop the whole filter when it has a url in it), so only
  // Chromium is asked. The others get the lip of web/index.html.
  var lens = (function () {
    var brands = navigator.userAgentData && navigator.userAgentData.brands || [];
    var able = brands.some(function (brand) { return brand.brand === 'Chromium'; });
    var sheet = null, svg = null, made = '';
    var NS = 'http://www.w3.org/2000/svg';

    // Red is how far a point looks to the side, green how far up or down. 128 is straight on.
    function map(width, height, radius) {
      var canvas = document.createElement('canvas');
      canvas.width = width;
      canvas.height = height;
      // Made by the processor. Without this word the picture goes to the graphics chip and back, and a
      // slow phone holds the page for most of a second.
      var pen = canvas.getContext('2d', { willReadFrequently: true });
      var image = pen.createImageData(width, height);
      var bevel = height * .46;
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          // The nearest point of the line that runs through the middle of the pill.
          var cx = clamp(x + .5, radius, width - radius);
          var cy = clamp(y + .5, radius, height - radius);
          var dx = x + .5 - cx, dy = y + .5 - cy;
          var far = Math.hypot(dx, dy) || 1;
          var depth = clamp(1 - (radius - far) / bevel, 0, 1);
          // The slope of a round edge: nothing on the flat part, steep at the rim.
          var bend = 1 - Math.sqrt(1 - depth * depth * .98);
          var i = (y * width + x) * 4;
          image.data[i] = 128 - dx / far * bend * 127;
          image.data[i + 1] = 128 - dy / far * bend * 127;
          image.data[i + 2] = 128;
          image.data[i + 3] = 255;
        }
      }
      pen.putImageData(image, 0, 0);
      return canvas.toDataURL();
    }

    function make(name, attributes, parent) {
      var node = document.createElementNS(NS, name);
      for (var key in attributes) node.setAttribute(key, attributes[key]);
      parent.appendChild(node);
      return node;
    }

    // Red, green and blue on their own, each bent a little less than the one before.
    var LIGHT = [['red', '1 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 1 0', 1.24],
      ['green', '0 0 0 0 0  0 1 0 0 0  0 0 0 0 0  0 0 0 1 0', 1.2],
      ['blue', '0 0 0 0 0  0 0 0 0 0  0 0 1 0 0  0 0 0 1 0', 1.16]];
    // Where the name folds to its mark (web/index.html), its width changes all the time and a lens
    // would have to be cut again for each step.
    var folds = matchMedia('(max-width: 719.98px) and (min-height: 520px), (max-width: 559.98px)');

    return {
      cut: function () {
        if (!able || root.classList.contains('flat') || root.classList.contains('calm')) return;
        var panes = [].slice.call(bars.querySelectorAll(folds.matches ? '.glass:not(.bar-me)' : '.glass'));
        var sizes = panes.map(function (pane) { return pane.offsetWidth + 'x' + pane.offsetHeight; }).join();
        if (sizes === made) return;
        made = sizes;
        if (!sheet) {
          sheet = document.head.appendChild(document.createElement('style'));
          svg = make('svg', { width: 0, height: 0, 'aria-hidden': 'true', style: 'position:absolute' }, document.body);
        }
        svg.textContent = '';
        var rules = '';
        panes.forEach(function (pane) {
          var width = pane.offsetWidth, height = pane.offsetHeight;
          if (!width || !height) return;
          var id = 'lens-' + pane.classList[0];
          var filter = make('filter', {
            id: id, x: 0, y: 0, width: width, height: height,
            filterUnits: 'userSpaceOnUse', 'color-interpolation-filters': 'sRGB',
          }, svg);
          make('feImage', { href: map(width, height, height / 2), x: 0, y: 0, width: width, height: height, result: 'edge' }, filter);
          make('feGaussianBlur', { in: 'SourceGraphic', stdDeviation: 3.5, result: 'soft' }, filter);
          LIGHT.forEach(function (part) {
            make('feDisplacementMap', { in: 'soft', in2: 'edge', scale: height * part[2], xChannelSelector: 'R', yChannelSelector: 'G', result: part[0] }, filter);
            make('feColorMatrix', { in: part[0], type: 'matrix', values: part[1], result: part[0] }, filter);
          });
          make('feBlend', { in: 'red', in2: 'green', mode: 'screen', result: 'warm' }, filter);
          make('feBlend', { in: 'warm', in2: 'blue', mode: 'screen' }, filter);
          rules += 'html:not(.calm):not(.flat) .' + pane.classList[0] + '::before{backdrop-filter:url(#' + id + ') saturate(var(--sat)) brightness(var(--dim))}';
        });
        sheet.textContent = '@media not all and (prefers-reduced-transparency: reduce){' + rules + '}';
        root.classList.add('bends');
      },
    };
  })();

  // The glass looks after itself. When the frames of a scroll come late, the bending goes first, then
  // the blur. It never comes back in the same visit, so the glass does not flicker.
  var watch = (function () {
    var before = 0, late = 0, seen = 0, until = 0, running = false;
    function step(now) {
      if (now > until) { running = false; before = 0; return; }
      if (before && document.visibilityState === 'visible') {
        // A long stop counts for more, and a slow phone gets its answer within a second or two.
        seen++;
        if (now - before > 25) late += now - before > 90 ? 3 : 1;
        if (seen >= 30) {
          if (late > 14) {
            if (!root.classList.contains('flat')) { root.classList.add('flat'); root.classList.remove('bends'); }
            else root.classList.add('calm');
          }
          seen = late = 0;
        }
      }
      before = now;
      requestAnimationFrame(step);
    }
    return function () {
      until = performance.now() + 160;
      if (!running && !root.classList.contains('calm')) { running = true; requestAnimationFrame(step); }
    };
  })();

  // ---------------------------------------------------------------------------------------------
  // 2. THE PAGE AND ITS FIRST SCREEN

  var blocks = [];
  var story = null; // Where the first screen holds the phone, or null when it does not.
  var tales = hero ? [].slice.call(hero.querySelectorAll('.sh-tale')) : [];
  var dock = hero ? [].slice.call(hero.querySelectorAll('.sh-dock a')) : [];

  // The height of the window while the bar of the browser is there (100svh). Now and then a new tab of
  // Safari takes the whole screen for it, and the phone would come out too large. So the script measures
  // it, and it is never more than the window shows.
  var high = 0, low = 0, lowAt = 0;
  function measureWindow() {
    var ruler = document.createElement('i');
    ruler.style.cssText = 'position:absolute;visibility:hidden;height:100svh';
    document.body.appendChild(ruler);
    high = ruler.offsetHeight;
    ruler.remove();
    if (high > innerHeight + 1) {
      // The window grows when the bar goes away. The page must not move then, so the lowest counts.
      low = low && lowAt === innerWidth ? Math.min(low, innerHeight) : innerHeight;
      lowAt = innerWidth;
      high = low;
    }
    hero.style.setProperty('--high', high + 'px');
  }

  function measurePage() {
    var y = window.scrollY;
    if (hero) {
      measureWindow();
      var holds = !still.matches && tall.matches && CSS.supports('animation-timeline: view()');
      var words = 0;
      if (holds && !wide.matches) {
        // In one column the words leave the window first. Then the phone is held.
        var stage = hero.querySelector('.sh-stage');
        words = parseFloat(getComputedStyle(stage).paddingTop) + hero.querySelector('.sh-call').offsetHeight +
            parseFloat(getComputedStyle(hero.querySelector('.sh-hold')).marginTop) -
            parseFloat(getComputedStyle(hero.querySelector('.sh-device')).top);
        words = Math.max(0, words);
      }
      hero.style.setProperty('--w', words + 'px');
      var look = getComputedStyle(hero);
      // The same as --step and --move in web/index.html.
      story = holds ? {
        from: hero.getBoundingClientRect().top + y + words,
        step: high * parseFloat(look.getPropertyValue('--part')),
        move: parseFloat(look.getPropertyValue('--move')),
      } : null;
      hero.classList.toggle('moves', !!story);
    }
    blocks = [].map.call(shell.querySelectorAll('.sh-block, .sh-foot'), function (block) {
      var box = block.getBoundingClientRect();
      return {
        node: block, top: box.top + y, bottom: box.bottom + y,
        tone: block.classList.contains('sh-bright') ? 'bright' : 'deep',
      };
    });
    // Read once here, so a frame of a scroll only looks numbers up.
    var name = me.getBoundingClientRect(), foot = pages.getBoundingClientRect();
    lines = { top: name.top + name.height / 2, foot: foot.top + foot.height / 2 };
    end = root.scrollHeight - window.innerHeight;
    update();
  }

  var lines = { top: 0, foot: 0 }, end = 0;
  var front = 0, rests = null;

  // The tone of a stop of the first screen. In one column the tray and the lower bar lie on the screen
  // of the phone and not on the block. The demos of Services have their own look at night, and a live
  // one says its tone itself (web/demo.js).
  function toneAt(tale, onScreen) {
    if (!onScreen || wide.matches) return tale.classList.contains('sh-deep') ? 'deep' : 'bright';
    if (hero.classList.contains('sh-demos') && root.dataset.theme === 'dark') return 'deep';
    return hero.dataset.live || tale.dataset.screen;
  }

  // Which screen is on the phone: 0 is the first one, then one for each tale. It changes in the middle
  // of the way from one to the next. Between two ways the screen stands still, and web/demo.js puts the
  // live one over its picture then.
  function readStory(y) {
    var next = 0, stands = true;
    if (story) {
      var at = (y - story.from) / story.step;
      next = clamp(Math.floor(at + .2 + story.move / 2), 0, tales.length);
      stands = at >= next - .2 && (at <= next + .8 - story.move || next === tales.length);
    }
    var tone = next > 0 && toneAt(tales[next - 1], true);
    hero.classList.toggle('deep', tone === 'deep');
    hero.classList.toggle('light', tone === 'light');
    if (next !== front) {
      front = next;
      dock.forEach(function (link) {
        if (+link.dataset.step === front) link.setAttribute('aria-current', 'true');
        else link.removeAttribute('aria-current');
      });
      rests = null;
    }
    if (stands !== rests) {
      rests = stands;
      hero.dispatchEvent(new CustomEvent('screen', { detail: { screen: front, stands: stands } }));
    }
  }

  // The block that lies under a line of the page. The thin strip of paper between two blocks counts as
  // the block below it, so a bar does not blink there.
  function under(line, foot) {
    for (var i = 0; i < blocks.length; i++) {
      var block = blocks[i];
      if (line >= block.top - 17 && line < block.bottom) {
        if (block.node === hero && front > 0) {
          return { tone: toneAt(tales[front - 1], foot) };
        }
        return block;
      }
    }
    return { tone: 'bright' };
  }

  var asked = false, turned = 0;
  function update() {
    asked = false;
    var y = window.scrollY;
    if (hero) readStory(y);
    var atTop = under(y + lines.top);
    setTone('on', atTop.tone);
    setTone('foot', under(y + lines.foot, true).tone);
    mark.set(end > 0 ? y / end : 0);
    // The bars step back while the visitor reads on, and come forward again on the way up. At the end
    // of the page they stay back, or the name would lie on the first words of the footer.
    if (y < 120) { turned = y; bars.classList.remove('back'); }
    else if (bars.classList.contains('back')) {
      turned = Math.max(turned, y);
      if (turned - y > 16) { turned = y; bars.classList.remove('back'); }
    } else {
      turned = Math.min(turned, y);
      if (y - turned > 40) { turned = y; bars.classList.add('back'); }
    }
  }
  window.addEventListener('scroll', function () {
    watch();
    if (!asked) { asked = true; requestAnimationFrame(update); }
  }, { passive: true });
  // The page stands still, but what lies under the glass has another tone.
  window.addEventListener('theme', update);
  if (hero) hero.addEventListener('tone', update);

  function measureAll() {
    mark.measure();
    restDrop(true);
    lens.cut();
    measurePage();
  }
  var again = 0;
  function measureSoon() { clearTimeout(again); again = setTimeout(measureAll, 120); }
  window.addEventListener('resize', measureSoon);
  new ResizeObserver(measureSoon).observe(shell);

  // The theme.
  themeButton.addEventListener('click', function () {
    function flip() {
      var dark = root.dataset.theme !== 'dark';
      root.dataset.theme = dark ? 'dark' : 'light';
      try { if (dark) localStorage.setItem('theme', 'dark'); else localStorage.removeItem('theme'); } catch (ignored) { /* only for this visit */ }
      var bar = document.querySelector('meta[name="theme-color"]');
      if (bar) bar.setAttribute('content', dark ? '#070B13' : '#F3F8FC');
      window.dispatchEvent(new Event('theme'));
    }
    if (!document.startViewTransition || still.matches) { flip(); return; }
    // The new look opens as a circle out of the button.
    var box = themeButton.getBoundingClientRect();
    window.siteCircle(document.startViewTransition(flip), (box.left + box.width / 2) / innerWidth, (box.top + box.height / 2) / innerHeight);
  });

  document.addEventListener('click', function (event) {
    if (event.defaultPrevented || event.button || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    var link = event.target.closest && event.target.closest('a[href]');
    if (!link || link.origin !== location.origin || /\.\w+$/.test(link.pathname)) return;

    // The row of icons brings a screen onto the phone, and holds it in the middle of its rest.
    if (link.dataset.step && story) {
      event.preventDefault();
      var stop = +link.dataset.step + (.6 - story.move) / 2;
      window.scrollTo({ top: story.from + stop * story.step, behavior: 'smooth' });
      return;
    }
    if (link.hash) return;
    if (link.pathname + link.search === location.pathname + location.search) {
      event.preventDefault();
      window.scrollTo({ top: 0, behavior: still.matches ? 'auto' : 'smooth' });
      return;
    }
    // The browser opens the next page, as a circle out of this link (web/index.html).
    var box = link.getBoundingClientRect();
    var x = event.clientX || box.left + box.width / 2, y = event.clientY || box.top + box.height / 2;
    try { sessionStorage.setItem('tap', JSON.stringify([x / innerWidth, y / innerHeight])); } catch (ignored) { /* a fade then */ }
  });

  // Back to a page the browser kept in its memory: it has to be able to start again.
  window.addEventListener('pageshow', function (event) { if (event.persisted) measureAll(); });

  // ---------------------------------------------------------------------------------------------
  // THE START

  measureAll();
  // The title opens when its letters are there, or after two seconds without them.
  var letters = document.fonts ? document.fonts.load('740 40px Anybody') : Promise.resolve();
  Promise.race([letters, new Promise(function (go) { setTimeout(go, 2000); })]).then(function () {
    root.classList.add('lettered');
    measureSoon();
  });
  if (document.fonts) document.fonts.ready.then(measureSoon);
})();
