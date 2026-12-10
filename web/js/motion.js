/* roundsapp.net: the home page's moving parts that need a little script (Sprint 17.6),
   from the Rounds Website preview's motion.js. Confetti comes with Sprint 18.
   Timings are read from the design-system tokens, so CSS and script always agree.
   With Reduce Motion on, nothing here runs and the page sits at rest. */
(function (R) {
  'use strict';

  var root = document.documentElement;
  var calm = window.matchMedia ? window.matchMedia('(prefers-reduced-motion: reduce)') : null;

  function still() { return Boolean(calm && calm.matches); }

  // A duration token in milliseconds: ms('fast') reads --duration-fast.
  function ms(name) {
    var raw = window.getComputedStyle(root).getPropertyValue('--duration-' + name).trim();
    var value = parseFloat(raw) || 0;
    return /ms$/.test(raw) ? value : value * 1000;
  }

  // Play a one-shot animation class again from the start.
  function replay(node, name) {
    if (!node) { return; }
    node.classList.remove(name);
    void node.offsetWidth;
    node.classList.add(name);
  }

  function later(time, run) { return window.setTimeout(run, time); }

  /* ---------- Scenes: a feature card acts out what it describes, once, as it scrolls into view ---------- */

  // The date poll: the counts tick up, then the winning day is picked.
  function poll(card) {
    var winner = card.querySelector('.is-picked');
    var counts = [].slice.call(card.querySelectorAll('[data-count]'));
    var most = 0;
    winner.classList.remove('is-picked');
    counts.forEach(function (node) {
      var target = Number(node.getAttribute('data-count'));
      var shown = 0;
      most = Math.max(most, target);
      node.textContent = '0';
      var tick = window.setInterval(function () {
        shown += 1;
        node.textContent = String(shown);
        if (shown >= target) { window.clearInterval(tick); }
      }, ms('stagger') * 2);
    });
    later(ms('stagger') * 2 * (most + 1), function () {
      winner.classList.add('is-picked');
      replay(winner, 'bump');
    });
  }

  // Secret Santa: the names shuffle, then yours lands.
  function santa(card) {
    var face = card.querySelector('[data-santa-face]');
    var name = card.querySelector('[data-santa-name]');
    var drawn = { letter: face.textContent, name: name.textContent };
    var others = ['J', 'S', 'M', 'D', 'K', 'T', 'R', 'M'];
    var turn = 0;
    name.textContent = 'Drawing names…';
    var shuffle = window.setInterval(function () {
      face.textContent = others[turn];
      replay(face, 'bump');
      turn += 1;
      if (turn < others.length) { return; }
      window.clearInterval(shuffle);
      later(ms('stagger') * 2, function () {
        face.textContent = drawn.letter;
        name.textContent = drawn.name;
        replay(face, 'pop-in');
        replay(name, 'settle-in');
      });
    }, ms('stagger') * 2);
  }

  // Event chat: a friend asks, you type, your reply lands.
  function chat(card) {
    var ask = card.querySelector('.bubble');
    var reply = card.querySelector('.bubble-mine');
    var typing = R.h('span', { class: 'bubble bubble-mine typing', 'aria-hidden': 'true' }, R.h('i'), R.h('i'), R.h('i'));
    reply.hidden = true;
    replay(ask, 'pop-in');
    later(ms('base'), function () {
      card.appendChild(typing);
      replay(typing, 'pop-in');
    });
    later(ms('base') + ms('loader') * 1.5, function () {
      if (typing.parentNode) { card.removeChild(typing); }
      reply.hidden = false;
      replay(reply, 'pop-in');
    });
  }

  // Birthdays: the date pops.
  function birthday(card) { replay(card.querySelector('.date-tile'), 'pop-in'); }

  // The bring list: Jordan's claim pops in.
  function bring(card) { replay(card.querySelector('.avatar'), 'pop-in'); }

  var scenes = { poll: poll, santa: santa, chat: chat, birthday: birthday, bring: bring };

  /* ---------- Arriving on scroll ---------- */

  function watchScroll() {
    // Children of a [data-stagger] group arrive one after another, row by row.
    [].forEach.call(document.querySelectorAll('[data-stagger]'), function (group) {
      var perRow = Number(group.getAttribute('data-stagger')) || 1;
      [].forEach.call(group.children, function (child, index) { child.style.setProperty('--i', String(index % perRow)); });
    });
    if (still() || !('IntersectionObserver' in window)) { return; }

    var seen = new window.IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (!entry.isIntersecting) { return; }
        var node = entry.target;
        var scene = scenes[node.getAttribute('data-scene')];
        seen.unobserve(node);
        node.classList.remove('is-waiting');
        if (scene) { scene(node); }
      });
    }, { threshold: 0.3 });

    [].forEach.call(document.querySelectorAll('[data-reveal], [data-scene]'), function (node) {
      var below = node.getBoundingClientRect().top > window.innerHeight;
      if (below && node.hasAttribute('data-reveal')) { node.classList.add('is-waiting'); }
      seen.observe(node);
    });
  }

  /* ---------- Hero: the phone and the logo lean a little toward the pointer ---------- */

  function followPointer() {
    var hero = document.querySelector('.hero');
    var art = document.querySelector('.hero-art');
    var fine = window.matchMedia && window.matchMedia('(hover: hover) and (pointer: fine)').matches;
    var frame = null;
    if (!hero || !art || !fine || still()) { return; }

    hero.addEventListener('pointermove', function (event) {
      if (frame) { return; }
      frame = window.requestAnimationFrame(function () {
        var box = hero.getBoundingClientRect();
        frame = null;
        art.style.setProperty('--px', (((event.clientX - box.left) / box.width - 0.5) * 2).toFixed(3));
        art.style.setProperty('--py', (((event.clientY - box.top) / box.height - 0.5) * 2).toFixed(3));
      });
    });
    hero.addEventListener('pointerleave', function () {
      art.style.setProperty('--px', '0');
      art.style.setProperty('--py', '0');
    });
  }

  R.motion = {
    still: still,
    ms: ms,
    replay: replay,
    later: later,
    init: function () { watchScroll(); followPointer(); }
  };
})(window.Rounds);
