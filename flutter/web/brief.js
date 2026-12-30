// The form of /contact/. It writes the brief while the visitor answers, and hands it to their own mail
// or WhatsApp app. Nothing is sent from here and nothing is stored.
//
// The page carries the words and the limits (`briefForScript` in lib/content/brief.dart). The brief is
// the same, letter by letter, as the one lib/content/brief.dart writes: test/brief_script_test.dart
// runs this file and compares the two.
(function () {
  'use strict';

  // `https://example.com/a`, `http://example.com`, and `example.com/a` with no scheme.
  function looksLikeWebAddress(text) {
    var value = text.trim();
    if (!value || /\s/.test(value)) return false;
    var full = value.indexOf('://') >= 0;
    // `mailto:me@example.com` and `javascript:...` have a scheme but no `//`.
    if (!full && (/^[a-z][a-z0-9+.-]*:(?!\/\/)(?!\d)/i.test(value) || value.indexOf('@') >= 0)) return false;
    var parts = /^https?:\/\/(?:[^/?#]*@)?([^/?#:]*)(?::\d*)?(?:[/?#]|$)/i.exec(full ? value : 'https://' + value);
    var host = parts ? parts[1] : '';
    return host.indexOf('.') > 0 && host.slice(-1) !== '.' && host.indexOf('..') < 0;
  }

  // `%20` for a space and `%0D%0A` for a line break, as RFC 6068 asks. Half an emoji cannot be written
  // in an address, so it becomes the sign for a character that got lost.
  function encode(text) {
    var whole = text.replace(/[\uD800-\uDBFF][\uDC00-\uDFFF]|[\uD800-\uDFFF]/g, function (sign) {
      return sign.length === 2 ? sign : '\uFFFD';
    });
    return encodeURIComponent(whole.replace(/\r\n/g, '\n').replace(/\n/g, '\r\n'));
  }

  // What the page says about one set of answers: {types: [ids], platform, timeline, budget, message,
  // name, link}. The errors stand in the order of the questions.
  function briefOf(words, answers) {
    var labels = words.labels;
    var needs = Object.keys(words.types)
      .filter(function (id) { return answers.types.indexOf(id) >= 0; })
      .map(function (id) { return words.types[id]; }).join(', ');
    var message = answers.message.trim(), name = answers.name.trim(), link = answers.link.trim();

    var errors = {};
    if (!needs) errors.types = words.errors.types;
    ['platform', 'timeline', 'budget'].forEach(function (key) {
      if (!answers[key]) errors[key] = words.errors[key];
    });
    if (message.length < words.min) errors.message = words.errors.short;
    else if (message.length > words.max) errors.message = words.errors.long;
    if (!name) errors.name = words.errors.name;
    if (link && !looksLikeWebAddress(link)) errors.link = words.errors.link;

    var subject = labels.subject + ': ' + needs;
    var body = [
      labels.needs + ': ' + needs,
      labels.platform + ': ' + answers.platform,
      labels.timeline + ': ' + answers.timeline,
      labels.budget + ': ' + answers.budget,
      '',
      labels.about + ':',
      message,
      '',
      labels.name + ': ' + name,
    ].concat(link ? [labels.link + ': ' + link] : []).join('\n');
    var text = subject + '\n\n' + body;

    function mail(content) { return 'mailto:' + words.email + '?subject=' + encode(subject) + '&body=' + encode(content); }
    function chat(content) { return words.whatsapp + '?text=' + encode(content); }
    // Some apps cut a long address. Then the short one goes, and the brief is copied as well.
    function fitting(make, whole, limit) {
      var address = make(whole);
      return address.length > limit ? { href: make(words.longBody), long: true } : { href: address, long: false };
    }
    return {
      needs: needs, errors: errors, text: text,
      email: fitting(mail, body, words.mailtoLimit),
      whatsapp: fitting(chat, text, words.whatsappLimit),
    };
  }

  if (typeof document === 'undefined') {
    module.exports = { briefOf: briefOf, looksLikeWebAddress: looksLikeWebAddress };
    return;
  }

  var form = document.querySelector('.sh-form');
  if (!form) return;
  var words = JSON.parse(form.dataset.words);
  var sheet = form.querySelector('.sh-sheet');
  var still = matchMedia('(prefers-reduced-motion: reduce)');
  var asks = {};
  [].forEach.call(form.querySelectorAll('[data-ask]'), function (ask) { asks[ask.dataset.ask] = ask; });
  // A question says what is wrong once the visitor left it, or tried to send.
  var tried = false, left = {};

  function answers() {
    var data = new FormData(form);
    function one(key) { return String(data.get(key) || ''); }
    return {
      types: data.getAll('types'), platform: one('platform'), timeline: one('timeline'),
      budget: one('budget'), message: one('message'), name: one('name'), link: one('link'),
    };
  }

  // A line of the sheet. A new answer comes up softly.
  function say(key, text) {
    var line = sheet.querySelector('[data-say="' + key + '"]');
    var next = text || words.notYet;
    if (line.textContent === next) return;
    line.textContent = next;
    line.classList.toggle('blank', !text);
    if (!still.matches && line.animate) {
      line.animate([{ opacity: 0, transform: 'translateY(8px)' }, { opacity: 1, transform: 'none' }],
        { duration: 260, easing: 'cubic-bezier(.2, .8, .2, 1)' });
    }
  }

  function showErrors(errors) {
    Object.keys(asks).forEach(function (key) {
      var wrong = asks[key].querySelector('.sh-wrong');
      var text = (tried || left[key]) && errors[key] || '';
      if (wrong.textContent !== text) wrong.textContent = text;
      [].forEach.call(asks[key].querySelectorAll('input, textarea'), function (field) {
        if (text) field.setAttribute('aria-invalid', 'true'); else field.removeAttribute('aria-invalid');
      });
    });
  }

  function read() {
    var now = answers();
    var brief = briefOf(words, now);
    say('types', brief.needs);
    say('platform', now.platform);
    say('timeline', now.timeline);
    say('budget', now.budget);
    say('message', now.message.trim());
    say('name', now.name.trim());
    var length = now.message.trim().length;
    form.querySelector('.sh-count').textContent = length ? length + ' / ' + words.max : '';
    showErrors(brief.errors);
    return brief;
  }

  form.addEventListener('input', read);
  form.addEventListener('submit', function (event) { event.preventDefault(); });
  form.addEventListener('focusout', function (event) {
    var ask = event.target.closest('[data-ask]');
    if (ask && 'value' in event.target && event.target.type !== 'checkbox' && event.target.type !== 'radio' && event.target.value.trim()) {
      left[ask.dataset.ask] = true;
      read();
    }
  });

  function copy(text) {
    return navigator.clipboard ? navigator.clipboard.writeText(text) : Promise.reject(new Error('No clipboard'));
  }
  // The button says that it worked, and then its own words again.
  function copyWith(button, text) {
    copy(text).then(function () {
      var own = button.dataset.own || (button.dataset.own = button.textContent);
      button.textContent = words.copied;
      setTimeout(function () { button.textContent = own; }, 1800);
    }).catch(function () { /* the address or the brief can still be sent */ });
  }

  // The brief when all is answered. Otherwise the page goes to the first question that is open.
  function ready() {
    tried = true;
    var brief = read();
    var first = Object.keys(asks).filter(function (key) { return brief.errors[key]; })[0];
    if (!first) return brief;
    asks[first].scrollIntoView({ block: 'center', behavior: still.matches ? 'auto' : 'smooth' });
    asks[first].querySelector('input, textarea').focus({ preventScroll: true });
    return null;
  }

  sheet.addEventListener('click', function (event) {
    var button = event.target.closest('[data-send]');
    if (!button) return;
    var brief = ready();
    if (!brief) { event.preventDefault(); return; }
    var way = button.dataset.send;
    if (way === 'copy') { copyWith(button, brief.text); return; }
    // The link goes where it says at this moment: to the mail app or to WhatsApp.
    button.href = brief[way].href;
    if (brief[way].long) copy(brief.text).catch(function () { /* the short message says that it is long */ });
    sheet.querySelector('.sh-long').hidden = !brief[way].long;
  });

  var address = document.querySelector('[data-copy]');
  if (address) address.addEventListener('click', function () { copyWith(address, address.dataset.copy); });

  // A link such as /contact/?type=media, or several with commas, has answered the first question.
  (new URLSearchParams(location.search).get('type') || '').split(',').forEach(function (id) {
    var box = form.querySelector('[name="types"][value="' + CSS.escape(id.trim()) + '"]');
    if (box) box.checked = true;
  });
  read();
  // A browser puts old answers back when somebody returns to the page.
  window.addEventListener('pageshow', read);
})();
