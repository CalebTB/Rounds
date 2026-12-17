/* roundsapp.net: how dates, times, counts and links read on the create flow's pages (Sprint 18),
   from the Rounds Website preview's format.js. Short and scannable, joined with a middle dot:
   "Sat, Dec 19 · 8 PM". Times show in the viewer's own time zone. */
(function (R) {
  'use strict';

  var LOCALE = 'en-US';

  function pad(n) { return n < 10 ? '0' + n : String(n); }

  // 'YYYY-MM-DD' as a day in the viewer's own calendar.
  function day(iso) {
    var p = iso.split('-');
    return new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2]));
  }

  function isoDay(date) {
    return date.getFullYear() + '-' + pad(date.getMonth() + 1) + '-' + pad(date.getDate());
  }

  // 'HH:MM' on the viewer's clock.
  function clockOf(iso) {
    var d = new Date(iso);
    return pad(d.getHours()) + ':' + pad(d.getMinutes());
  }

  // A day and a clock time, on the viewer's clock, as one moment.
  function instant(date, time) {
    var d = day(date);
    var t = time.split(':');
    d.setHours(Number(t[0]), Number(t[1]), 0, 0);
    return d;
  }

  // When the event starts. An event the app made for a whole day keeps its calendar day.
  function start(ev) { return ev.startsAt ? new Date(ev.startsAt) : day(ev.startsOn); }

  function clock(date) {
    var h = date.getHours();
    var m = date.getMinutes();
    return { text: (h % 12 || 12) + (m ? ':' + pad(m) : ''), half: h < 12 ? 'AM' : 'PM' };
  }

  // "8 PM": an event has a start time only (its end is the database's own, for "over"). "All day"
  // for an event the app made for a whole day.
  function time(ev) {
    if (!ev.startsAt) { return 'All day'; }
    var a = clock(new Date(ev.startsAt));
    return a.text + ' ' + a.half;
  }

  function dateText(ev, options) { return start(ev).toLocaleDateString(LOCALE, options); }

  function zone() {
    try { return Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC'; }
    catch (e) { return 'UTC'; }
  }

  // Going counts the host and everyone's plus-ones.
  function counts(ev) {
    var c = { going: 1, maybe: 0, no: 0 };
    ev.people.forEach(function (p) {
      if (p.isHost || !p.answer) { return; }
      if (p.answer === 'going') { c.going += 1 + (p.plusOnes || 0); }
      else if (c[p.answer] !== undefined) { c[p.answer] += 1; }
    });
    return c;
  }

  function countsLine(ev) {
    var c = counts(ev);
    var parts = [c.going + ' going'];
    if (c.maybe) { parts.push(c.maybe + ' maybe'); }
    if (c.no) { parts.push(c.no + ' can’t'); }
    return parts.join(' · ');
  }

  // Over: six hours after the start, or the end of its day for a whole-day event, as the guest page has it.
  function isOver(ev) {
    var end = ev.endsAt ? new Date(ev.endsAt) : new Date(start(ev).getTime() + (ev.startsAt ? 6 : 24) * 3600000);
    return end.getTime() < Date.now();
  }

  R.format = {
    day: day,
    isoDay: isoDay,
    clockOf: clockOf,
    instant: instant,
    start: start,
    time: time,
    zone: zone,
    counts: counts,
    countsLine: countsLine,
    isOver: isOver,
    month: function (ev) { return dateText(ev, { month: 'short' }); },
    dayNumber: function (ev) { return String(start(ev).getDate()); },
    longDay: function (ev) { return dateText(ev, { weekday: 'long', month: 'short', day: 'numeric' }); },
    shortDay: function (ev) { return dateText(ev, { weekday: 'short', month: 'short', day: 'numeric' }); },
    whenLine: function (ev) { return R.format.shortDay(ev) + ' · ' + time(ev); },
    // "roundsapp.net/e/7KQ2XM4T": the app's link, as the host shares it.
    link: function (code) { return R.config.inviteBase + code; },
    initial: function (name) { return (name || '?').trim().charAt(0).toUpperCase(); },
    // True when the viewer's clock differs from the zone the event was made in.
    otherZone: function (ev) { return Boolean(ev.startsAt) && Boolean(ev.timeZone) && ev.timeZone !== zone(); },
    plusTag: function (n) { return n ? '+' + n + (n === 1 ? ' guest' : ' guests') : null; }
  };
})(window.Rounds);
