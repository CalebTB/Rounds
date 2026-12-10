/* roundsapp.net: small helpers for building the home page (Sprint 17.6), from the Rounds Website preview's dom.js.
   Text reaches the page as text (textContent), never as HTML. */
window.Rounds = window.Rounds || {};
(function (R) {
  'use strict';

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

  R.$ = function (id) { return document.getElementById(id); };
})(window.Rounds);
