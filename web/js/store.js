/* roundsapp.net: where the create flow's events are kept (Sprint 18 Part B, Builds line 2).
   The Rounds Website preview kept them in the browser's storage; now it is Supabase, and this
   is still the one file that talks to it. Making an event goes through the host Edge Function
   (Turnstile and the web's limits; supabase/functions/host/README.md). Everything after that
   is read and changed with the host's own token, under the same access rules as the app:
   event_links, events, slots, event_people, my_one_offs, event_link, update_event,
   cancel_event, add_slot and remove_slot. Every method returns a promise; a refusal rejects
   with R.api.ApiError. */
(function (R) {
  'use strict';

  var DRAFT_KEY = 'rounds.web.draft';
  var EVENT_COLUMNS = 'id,title,starts_at,starts_on,ends_at,time_zone,place_name,address,note,bring_list_on,status';

  function signedIn() {
    return R.auth.token().then(function (token) {
      if (!token) { throw new R.api.ApiError(401, 'not_signed_in'); }
      return token;
    });
  }

  function rest(method, path, body) {
    return signedIn().then(function (token) {
      return R.api.request(method, '/rest/v1/' + path, { body: body, token: token });
    });
  }

  function rpc(name, params) { return rest('POST', 'rpc/' + name, params || {}); }

  function newId() {
    if (window.crypto && window.crypto.randomUUID) { return window.crypto.randomUUID(); }
    var b = new Uint8Array(16);
    window.crypto.getRandomValues(b);
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    var hex = Array.prototype.map.call(b, function (x) { return (x < 16 ? '0' : '') + x.toString(16); }).join('');
    return hex.slice(0, 8) + '-' + hex.slice(8, 12) + '-' + hex.slice(12, 16) + '-' + hex.slice(16, 20) + '-' + hex.slice(20);
  }

  function person(row) {
    return {
      kind: row.kind,
      userId: row.user_id || null,
      guestId: row.guest_id || null,
      name: row.display_name || '',
      answer: row.answer || null,
      plusOnes: row.plus_ones || 0,
      isHost: Boolean(row.is_host)
    };
  }

  function eventOf(row, code, people, slots) {
    var host = people.filter(function (p) { return p.isHost; })[0];
    return {
      id: row.id,
      code: code,
      title: row.title,
      startsAt: row.starts_at || null,
      startsOn: row.starts_on || null,
      endsAt: row.ends_at || null,
      timeZone: row.time_zone || null,
      placeName: row.place_name || null,
      address: row.address || null,
      note: row.note || null,
      bringListOn: Boolean(row.bring_list_on),
      cancelled: row.status === 'cancelled',
      hostName: host ? host.name : '',
      people: people.filter(function (p) { return !p.isHost; }),
      slots: slots.map(function (s) {
        return { id: s.id, label: s.label, claimedBy: s.claimed_by || null, claimedByGuest: s.claimed_by_guest || null };
      })
    };
  }

  function people(eventId) {
    return rpc('event_people', { event_id: eventId }).then(function (rows) { return (rows || []).map(person); });
  }

  // The host's event behind a live link code, or null: no such live link, or not theirs to read.
  function getEvent(code) {
    var me = (R.auth.current() || {}).user;
    return rest('GET', 'event_links?select=event_id&ended_at=is.null&code=eq.' + encodeURIComponent(code)).then(function (links) {
      if (!links || !links.length) { return null; }
      var id = links[0].event_id;
      return Promise.all([
        rest('GET', 'events?select=' + EVENT_COLUMNS + '&id=eq.' + id),
        people(id),
        rest('GET', 'slots?select=id,label,claimed_by,claimed_by_guest&order=created_at&event_id=eq.' + id)
      ]).then(function (parts) {
        var row = parts[0] && parts[0][0];
        var host = parts[1].filter(function (p) { return p.isHost; })[0];
        if (!row || !host || (me && host.userId !== me.id)) { return null; }
        return eventOf(row, code, parts[1], parts[2] || []);
      });
    });
  }

  // The one-offs this account hosts and hasn't cancelled, soonest first, with their link and counts.
  function listHosting() {
    return rpc('my_one_offs').then(function (rows) {
      var mine = (rows || []).filter(function (r) { return r.is_host && r.status !== 'cancelled'; });
      return Promise.all(mine.map(function (r) {
        return Promise.all([rpc('event_link', { event_id: r.event_id }), people(r.event_id)]).then(function (parts) {
          return eventOf({
            id: r.event_id, title: r.title, starts_at: r.starts_at, starts_on: r.starts_on, ends_at: r.ends_at,
            time_zone: r.time_zone, status: r.status
          }, parts[0], parts[1], []);
        });
      }));
    }).then(function (events) {
      var over = function (ev) { return R.format.isOver(ev); };
      var when = function (ev) { return R.format.start(ev).getTime(); };
      return events.sort(function (a, b) {
        return over(a) !== over(b) ? (over(a) ? 1 : -1) : (over(a) ? when(b) - when(a) : when(a) - when(b));
      });
    });
  }

  // The bring list's new things, one after another, so they keep the host's order.
  function addSlots(eventId, labels) {
    return labels.reduce(function (chain, label) {
      return chain.then(function (failed) {
        return rpc('add_slot', { slot_event_id: eventId, slot_label: label }).then(
          function () { return failed; }, function () { return failed + 1; });
      });
    }, Promise.resolve(0));
  }

  function startsAt(draft) { return R.format.instant(draft.date, draft.startTime).toISOString(); }

  // Makes the event for the signed-in host, then its bring list. The id is the draft's, so a
  // retried send makes one event (Part A, A7). Resolves to { code, slotsFailed }.
  function createEvent(draft, captcha) {
    return signedIn().then(function (token) {
      return R.api.request('POST', '/functions/v1/host', {
        token: token,
        body: {
          action: 'create',
          turnstile: captcha,
          event: {
            id: draft.id,
            title: draft.title,
            starts_at: startsAt(draft),
            time_zone: R.format.zone(),
            place_name: draft.placeName || null,
            address: draft.address || null,
            note: draft.note || null,
            bring_list_on: Boolean(draft.bringListOn)
          },
          host: { name: draft.hostName }
        }
      });
    }).then(function (made) {
      var labels = draft.bringListOn ? draft.slots.map(function (s) { return s.label; }) : [];
      return addSlots(made.event_id, labels).then(function (failed) { return { code: made.code, slotsFailed: failed }; });
    });
  }

  // Saves the edit form: every field (update_event replaces them all; the zone stays the event's),
  // then the bring list's removed and new things.
  function updateEvent(ev, draft) {
    return rpc('update_event', {
      target_event_id: ev.id,
      event_title: draft.title,
      event_starts_at: startsAt(draft),
      event_starts_on: null,
      event_place_name: draft.placeName || null,
      event_address: draft.address || null,
      event_note: draft.note || null,
      secret_santa_on: false,
      event_time_zone: null,
      event_repeat_unit: null,
      event_repeat_every: null,
      bring_list_on: Boolean(draft.bringListOn),
      event_cost_per_head_cents: null
    }).then(function () {
      var kept = {};
      draft.slots.forEach(function (s) { if (s.id) { kept[s.id] = true; } });
      var gone = ev.slots.filter(function (s) { return !kept[s.id]; });
      var fresh = draft.slots.filter(function (s) { return !s.id; }).map(function (s) { return s.label; });
      return Promise.all(gone.map(function (s) { return removeSlot(s.id).catch(function () { return null; }); }))
        .then(function () { return addSlots(ev.id, fresh); });
    });
  }

  function addSlot(eventId, label) { return rpc('add_slot', { slot_event_id: eventId, slot_label: label }); }
  function removeSlot(slotId) { return rpc('remove_slot', { target_slot_id: slotId }); }
  function cancelEvent(eventId) { return rpc('cancel_event', { target_event_id: eventId }); }

  // The signed-in account's name, or '' when it has no profile yet (it signed up here).
  function myName() {
    var me = (R.auth.current() || {}).user;
    if (!me) { return Promise.resolve(''); }
    return rest('GET', 'profiles?select=display_name&id=eq.' + me.id).then(
      function (rows) { return rows && rows[0] ? rows[0].display_name : ''; },
      function () { return ''; });
  }

  // An unfinished form, kept so a reload or the trip to sign in doesn't lose it.
  function saveDraft(draft) {
    try { window.localStorage.setItem(DRAFT_KEY, JSON.stringify(draft)); } catch (e) { /* Kept for this visit only. */ }
  }
  function loadDraft() {
    try { return JSON.parse(window.localStorage.getItem(DRAFT_KEY)); } catch (e) { return null; }
  }
  function clearDraft() {
    try { window.localStorage.removeItem(DRAFT_KEY); } catch (e) { /* Nothing kept. */ }
  }

  R.store = {
    newId: newId,
    getEvent: getEvent,
    listHosting: listHosting,
    createEvent: createEvent,
    updateEvent: updateEvent,
    addSlot: addSlot,
    removeSlot: removeSlot,
    cancelEvent: cancelEvent,
    myName: myName,
    saveDraft: saveDraft,
    loadDraft: loadDraft,
    clearDraft: clearDraft
  };
})(window.Rounds);
