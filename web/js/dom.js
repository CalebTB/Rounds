/* roundsapp.net: small helpers for building a page (Sprint 17.6; the icon and clear helpers came
   back with Sprint 18's create flow), from the Rounds Website preview's dom.js.
   Text reaches the page as text (textContent), never as HTML. */
window.Rounds = window.Rounds || {};
(function (R) {
  'use strict';

  var SVG = 'http://www.w3.org/2000/svg';

  function append(node, child) {
    if (child === null || child === undefined || child === false) { return; }
    if (Array.isArray(child)) { child.forEach(function (c) { append(node, c); }); return; }
    if (typeof child === 'string' || typeof child === 'number') { child = document.createTextNode(String(child)); }
    node.appendChild(child);
  }

  // h('span', { class: 'bubble', 'aria-hidden': 'true' }, 'Text', [more, children])
  R.h = function (tag, props) {
    var node = document.createElement(tag);
    Object.keys(props || {}).forEach(function (key) {
      var value = props[key];
      if (value === null || value === undefined || value === false) { return; }
      if (key === 'class') { node.className = value; }
      else if (key.slice(0, 2) === 'on') { node.addEventListener(key.slice(2), value); }
      else if (value === true) { node.setAttribute(key, ''); }
      else { node.setAttribute(key, value); }
    });
    for (var i = 2; i < arguments.length; i++) { append(node, arguments[i]); }
    return node;
  };

  // An icon from the page's sprite (<symbol id="i-<name>">).
  R.icon = function (name, small) {
    var svg = document.createElementNS(SVG, 'svg');
    var use = document.createElementNS(SVG, 'use');
    svg.setAttribute('class', small ? 'icon icon-sm' : 'icon');
    svg.setAttribute('aria-hidden', 'true');
    use.setAttribute('href', '#i-' + name);
    svg.appendChild(use);
    return svg;
  };

  R.clear = function (node) {
    while (node.firstChild) { node.removeChild(node.firstChild); }
    return node;
  };

  R.$ = function (id) { return document.getElementById(id); };
})(window.Rounds);
