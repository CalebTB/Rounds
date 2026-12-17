/* roundsapp.net: confetti in the brand colours, drawn on one canvas over the page (Sprint 18 Part B),
   from the Rounds Website preview's confetti.js. Dots and lenses (the shape where the logo's circles
   overlap). Shown once, when an event's link is made (Builds line 5). Skipped with Reduce Motion on. */
(function (R) {
  'use strict';

  var TONES = ['coral', 'sunny', 'mint', 'lavender', 'plum'];
  var SETTINGS = {
    speedMin: 260, speedRange: 440,   // pixels a second at launch
    gravity: 950, drag: 0.985,
    sizeMin: 5, sizeRange: 7,         // pixels across
    lifeMin: 1.1, lifeRange: 0.9,     // seconds
    fade: 0.35,                       // seconds of fade at the end of a piece's life
    spread: 1.3                       // how wide the fan opens, in half-turns
  };

  var canvas = null;
  var ctx = null;
  var pieces = [];
  var frame = null;
  var last = 0;

  function colours() {
    var style = window.getComputedStyle(document.documentElement);
    return TONES.map(function (tone) { return style.getPropertyValue('--' + tone).trim(); });
  }

  function fit() {
    var ratio = window.devicePixelRatio || 1;
    canvas.width = window.innerWidth * ratio;
    canvas.height = window.innerHeight * ratio;
    ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
  }

  function ready() {
    if (canvas) { return; }
    canvas = R.h('canvas', { class: 'confetti', 'aria-hidden': 'true' });
    document.body.appendChild(canvas);
    ctx = canvas.getContext('2d');
    fit();
    window.addEventListener('resize', fit);
  }

  function step(now) {
    var dt = Math.min(0.04, (now - last) / 1000);
    last = now;
    ctx.clearRect(0, 0, window.innerWidth, window.innerHeight);
    pieces = pieces.filter(function (p) {
      p.life += dt;
      if (p.life >= p.span) { return false; }
      p.vy += SETTINGS.gravity * dt;
      p.vx *= SETTINGS.drag;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.angle += p.turn * dt;
      ctx.globalAlpha = Math.min(1, (p.span - p.life) / SETTINGS.fade);
      ctx.fillStyle = p.colour;
      ctx.save();
      ctx.translate(p.x, p.y);
      ctx.rotate(p.angle);
      ctx.beginPath();
      if (p.lens) { ctx.ellipse(0, 0, p.size * 0.32, p.size * 0.8, 0, 0, Math.PI * 2); }
      else { ctx.arc(0, 0, p.size / 2, 0, Math.PI * 2); }
      ctx.fill();
      ctx.restore();
      return true;
    });
    ctx.globalAlpha = 1;
    frame = pieces.length ? window.requestAnimationFrame(step) : null;
  }

  // burst({ x, y, count, power }): x and y are in the window; power scales how far the pieces fly.
  function burst(options) {
    if (R.motion.still()) { return; }
    ready();
    var paint = colours();
    var power = options.power || 1;
    for (var i = 0; i < options.count; i++) {
      var heading = -Math.PI / 2 + (Math.random() - 0.5) * Math.PI * SETTINGS.spread;
      var speed = (SETTINGS.speedMin + Math.random() * SETTINGS.speedRange) * power;
      pieces.push({
        x: options.x, y: options.y,
        vx: Math.cos(heading) * speed, vy: Math.sin(heading) * speed,
        size: SETTINGS.sizeMin + Math.random() * SETTINGS.sizeRange,
        colour: paint[i % paint.length],
        lens: i % 3 === 0,
        angle: Math.random() * Math.PI * 2,
        turn: (Math.random() - 0.5) * 10,
        life: 0,
        span: SETTINGS.lifeMin + Math.random() * SETTINGS.lifeRange
      });
    }
    if (!frame) {
      last = window.performance.now();
      frame = window.requestAnimationFrame(step);
    }
  }

  R.confetti = { burst: burst };
})(window.Rounds);
