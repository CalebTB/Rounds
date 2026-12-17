/* roundsapp.net: the pieces of an event more than one page draws (Sprint 18 Part B), from the
   Rounds Website preview's ui.js, and the toast. */
(function (R) {
  'use strict';

  var h = R.h;
  var f = R.format;
  var AVATAR_COLOURS = ['plum', 'sunny', 'mint', 'coral', 'lavender'];
  var toastTimer = null;

  function avatar(name, index, size) {
    var tone = AVATAR_COLOURS[index % AVATAR_COLOURS.length];
    return h('span', { class: 'avatar av-' + tone + (size ? ' avatar-' + size : ''), 'aria-hidden': 'true' }, f.initial(name));
  }

  function dateTile(ev, size, tone) {
    var cls = 'date-tile' + (size ? ' date-tile-' + size : '') + (tone ? ' date-tile-' + tone : '');
    return h('span', { class: cls, 'aria-hidden': 'true' },
      h('span', null, ev.undated ? 'Date' : f.month(ev)),
      h('b', null, ev.undated ? '?' : f.dayNumber(ev)));
  }

  function whereLines(ev) {
    if (!ev.placeName && !ev.address) { return null; }
    return { main: ev.placeName || ev.address, sub: ev.placeName ? ev.address : null };
  }

  // The event's name, date and note, at the top of the host's page.
  function hero(ev, eyebrow) {
    return h('section', { class: 'event-hero' },
      h('div', { class: 'event-hero-top' },
        dateTile(ev, 'xl', 'coral'),
        h('p', { class: 'callout muted' }, eyebrow)),
      h('h1', { class: 'event-title', tabindex: '-1' }, ev.title),
      ev.note ? h('p', { class: 'event-note' }, '“' + ev.note + '”') : null);
  }

  // When and where, side by side.
  function facts(ev) {
    var where = whereLines(ev);
    var timeText = f.time(ev) + (f.otherZone(ev) ? ' · your time' : '');
    return h('div', { class: 'card facts' },
      h('div', { class: 'fact' }, R.icon('clock'),
        h('div', { class: 'row-text' },
          h('span', { class: 'body-strong' }, f.longDay(ev)),
          h('span', { class: 'callout muted' }, timeText))),
      h('div', { class: 'fact' }, R.icon('pin'),
        h('div', { class: 'row-text' },
          h('span', { class: 'body-strong' }, where ? where.main : 'Place to come'),
          where && where.sub ? h('span', { class: 'callout muted' }, where.sub) : null)));
  }

  function inviteFact(iconName, main, sub) {
    return h('div', { class: 'invite-fact' }, R.icon(iconName, true),
      h('span', { class: 'row-text' },
        h('span', { class: 'callout' }, main),
        sub ? h('span', { class: 'footnote muted' }, sub) : null));
  }

  // The compact invite: what the create page previews.
  function inviteCard(ev) {
    var where = whereLines(ev);
    var things = ev.slots.length;
    return h('div', { class: 'card invite-card' },
      h('div', { class: 'invite-top' },
        dateTile(ev, 'lg', 'coral'),
        h('p', { class: 'callout muted' }, ev.hostName ? ev.hostName + ' invited you to' : 'You’re invited to')),
      h('h3', { class: 'title-1 invite-title' + (ev.title ? '' : ' is-empty') }, ev.title || 'Your event name'),
      ev.note ? h('p', { class: 'callout muted' }, '“' + ev.note + '”') : null,
      h('div', { class: 'invite-facts' },
        inviteFact('clock', ev.undated ? 'Pick a date' : f.longDay(ev) + ' · ' + f.time(ev)),
        where ? inviteFact('pin', where.main, where.sub) : null,
        things ? inviteFact('list', 'Bring list · ' + things + (things === 1 ? ' thing' : ' things')) : null),
      h('div', { class: 'seg', 'aria-hidden': 'true' },
        h('span', { class: 'is-on' }, 'Going'), h('span', null, 'Maybe'), h('span', null, 'Can’t go')));
  }

  // A person in a list. `initialFrom` is the name the avatar's letter comes from when the label is "You".
  function person(name, index, tag, initialFrom) {
    return h('li', { class: 'person', style: '--i:' + Math.min(index, 12) }, avatar(initialFrom || name, index),
      h('span', null, name, tag ? [' ', h('span', { class: 'footnote subtle' }, tag)] : null));
  }

  // Who claimed a bring-list thing, by name: the host, a member or a web guest.
  function claimerName(ev, slot) {
    if (!slot.claimedBy && !slot.claimedByGuest) { return null; }
    var row = ev.people.filter(function (p) {
      return (slot.claimedByGuest && p.guestId === slot.claimedByGuest) || (slot.claimedBy && p.userId === slot.claimedBy);
    })[0];
    return row ? row.name : (slot.claimedBy ? 'You' : 'A guest');
  }

  // A page with nothing in it yet, or an event that could not be found.
  function empty(title, body, actions) {
    return h('div', { class: 'empty' },
      h('h1', { class: 'title-1', tabindex: '-1' }, title),
      h('p', { class: 'callout muted' }, body),
      actions ? h('div', { class: 'empty-actions' }, actions) : null);
  }

  // The page's shape while it loads.
  function loading() {
    return h('div', { class: 'loading', role: 'status', 'aria-label': 'Loading' },
      h('span', { class: 'loading-bar loading-bar-lg' }), h('span', { class: 'loading-bar' }), h('span', { class: 'loading-bar' }));
  }

  // A short message that confirms what just happened, then leaves by itself.
  function toast(text) {
    var spot = R.clear(R.$('toast-spot'));
    var note = h('div', { class: 'toast' }, text);
    spot.appendChild(note);
    window.clearTimeout(toastTimer);
    toastTimer = window.setTimeout(function () {
      note.classList.add('is-leaving');
      toastTimer = window.setTimeout(function () { R.clear(spot); }, R.motion.ms('fast'));
    }, R.config.toastMs);
  }

  R.ui = {
    avatar: avatar,
    dateTile: dateTile,
    hero: hero,
    facts: facts,
    inviteCard: inviteCard,
    person: person,
    claimerName: claimerName,
    empty: empty,
    loading: loading
  };
  R.toast = toast;
})(window.Rounds);
