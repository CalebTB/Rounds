/* roundsapp.net: Create an event (/create) and Edit event (/create?edit=<CODE>), with the live
   invite preview (Sprint 18 Part B; boards SiteCreate and SiteCreatePhone), from the Rounds
   Website preview's create.js. An event has a start time only (Builds line 7). The host signs
   in at "Create and share the link" (line 3), then lands on their event's page. */
(function (R) {
  'use strict';

  var $ = R.$;
  var h = R.h;
  var f = R.format;
  var limits = R.config.limits;
  var CHECKED = ['ev-title', 'ev-date', 'ev-host'];
  var NAV_TOAST = 'rounds.toast';
  var JUST_MADE = 'rounds.justMade';

  var WORDS = {
    newTitle: 'New event',
    editTitle: 'Edit event',
    create: 'Create and share the link',
    creating: 'Making your link',
    save: 'Save changes',
    saving: 'Saving',
    signInTitle: 'Sign in to share the link',
    signInLede: 'The event is kept with your account, so you can find it here or in the Rounds app.',
    ready: 'Your event is ready',
    updated: 'Event updated',
    slotsFailed: 'Some of the bring list didn’t save. Add it on this page.',
    noTitle: 'Give the event a name.',
    noDate: 'Pick a date.',
    pastDate: 'That date has passed. Pick today or later.',
    noTime: 'Add a start time.',
    pastTime: 'That time has passed. Pick a later one.',
    noHost: 'Add your name so guests know who’s inviting them.',
    tooManyEvents: 'That’s the most events you can make today. Try again tomorrow.',
    tooManyTries: 'Too many tries from this network for now. Try again later.',
    turnstile: 'Couldn’t check this browser. Try again.',
    badField: 'Something here can’t be used. Check the name, place and note.',
    notOpen: 'Making events here isn’t open yet.',
    offline: 'Couldn’t reach Rounds. Check your connection and try again.',
    notYours: 'That event isn’t one you host.',
    cancelled: 'This event was removed, so it can’t be changed.'
  };

  var editing = null;   // the event being edited, or null for a new one
  var slots = [];       // the bring list, as the host typed it: { id (a saved one), label }
  var shown = {};       // what the preview last showed, to tell what just changed
  var draftId = null;   // a new event's id, kept with the draft so a retry makes one event
  var profileName = ''; // the signed-in host's name, when their account has a profile

  function today() {
    var d = new Date();
    d.setHours(0, 0, 0, 0);
    return d;
  }

  function nextSaturday() {
    var d = today();
    d.setDate(d.getDate() + 1);
    while (d.getDay() !== 6) { d.setDate(d.getDate() + 1); }
    return f.isoDay(d);
  }

  // A new form opens on next Saturday at 7 PM, the likeliest answer, so there is less to type.
  function starter() {
    return { id: null, title: '', date: nextSaturday(), startTime: '19:00', placeName: '', address: '', note: '', bringListOn: false, slots: [], hostName: '' };
  }

  function read() {
    return {
      id: draftId,
      title: $('ev-title').value.trim(),
      date: $('ev-date').value,
      startTime: $('ev-start').value,
      placeName: $('ev-place').value.trim(),
      address: $('ev-address').value.trim(),
      note: $('ev-note').value.trim(),
      bringListOn: $('ev-bring').getAttribute('aria-checked') === 'true',
      slots: slots.slice(),
      hostName: profileName || $('ev-host').value.trim()
    };
  }

  function fill(draft) {
    draftId = draft.id || null;
    $('ev-title').value = draft.title || '';
    $('ev-date').value = draft.date || '';
    $('ev-start').value = draft.startTime || '';
    $('ev-place').value = draft.placeName || '';
    $('ev-address').value = draft.address || '';
    $('ev-note').value = draft.note || '';
    $('ev-host').value = draft.hostName || '';
    $('ev-slot').value = '';
    slots = (draft.slots || []).map(function (s) { return typeof s === 'string' ? { label: s } : s; });
    setBringList(Boolean(draft.bringListOn));
    drawSlots();
  }

  function toDraft(ev) {
    return {
      id: ev.id,
      title: ev.title,
      date: ev.startsAt ? f.isoDay(new Date(ev.startsAt)) : (ev.startsOn || ''),
      startTime: ev.startsAt ? f.clockOf(ev.startsAt) : '',
      placeName: ev.placeName || '',
      address: ev.address || '',
      note: ev.note || '',
      bringListOn: ev.bringListOn,
      slots: ev.slots.map(function (s) { return { id: s.id, label: s.label }; }),
      hostName: ev.hostName
    };
  }

  function setBringList(on) {
    $('ev-bring').setAttribute('aria-checked', String(on));
    $('ev-bring-box').hidden = !on;
  }

  function drawSlots(newIndex) {
    var list = R.clear($('ev-slots'));
    slots.forEach(function (slot, index) {
      list.appendChild(h('li', { class: index === newIndex ? 'slot is-new' : 'slot' },
        h('span', { class: 'body' }, slot.label),
        h('button', {
          type: 'button', class: 'icon-btn', 'aria-label': 'Remove ' + slot.label,
          onclick: function () { slots.splice(index, 1); drawSlots(); changed(); }
        }, R.icon('x', true))));
    });
  }

  function addSlot() {
    var input = $('ev-slot');
    var label = input.value.trim();
    var known = slots.some(function (s) { return s.label.toLowerCase() === label.toLowerCase(); });
    var added = Boolean(label) && !known && slots.length < limits.slots;
    if (added) { slots.push({ label: label }); }
    input.value = '';
    input.focus();
    drawSlots(added ? slots.length - 1 : -1);
    changed();
  }

  // What the invite preview draws: the form as an event, not saved.
  function previewEvent(draft) {
    var undated = !draft.date;
    var at = f.instant(draft.date || f.isoDay(new Date()), draft.startTime || '19:00');
    return {
      title: draft.title, note: draft.note, placeName: draft.placeName, address: draft.address,
      hostName: draft.hostName, startsAt: at.toISOString(), timeZone: f.zone(), undated: undated,
      slots: draft.bringListOn ? draft.slots : []
    };
  }

  // Redraw the invite. The date tile pops when the date changes, and a new line settles in.
  function drawPreview() {
    var ev = previewEvent(read());
    var card = R.ui.inviteCard(ev);
    var now = { date: ev.undated ? '' : f.isoDay(new Date(ev.startsAt)), facts: card.querySelectorAll('.invite-fact').length };
    R.clear($('create-preview')).appendChild(card);
    if (shown.date !== undefined && now.date !== shown.date) { R.motion.replay(card.querySelector('.date-tile'), 'pop-in'); }
    if (shown.facts !== undefined && now.facts > shown.facts) { R.motion.replay(card.querySelector('.invite-facts'), 'settle-in'); }
    shown = now;
  }

  function changed() {
    drawPreview();
    if (!editing) { R.store.saveDraft(read()); }
  }

  function showError(id, message) {
    var line = $(id + '-error');
    line.textContent = message || '';
    line.hidden = !message;
    $(id).setAttribute('aria-invalid', message ? 'true' : 'false');
    if (message) { R.motion.replay($(id).closest('.field'), 'is-bad'); }
    else { $(id).closest('.field').classList.remove('is-bad'); }
  }

  function formError(message) {
    var line = $('create-error');
    line.textContent = message || '';
    line.hidden = !message;
  }

  // Each problem says what is wrong and what to do about it.
  function problems(draft) {
    var found = [];
    if (!draft.title) { found.push(['ev-title', WORDS.noTitle]); }
    if (!draft.date) { found.push(['ev-date', WORDS.noDate]); }
    else if (f.day(draft.date) < today()) { found.push(['ev-date', WORDS.pastDate]); }
    else if (!draft.startTime) { found.push(['ev-date', WORDS.noTime]); }
    else if (!editing && f.instant(draft.date, draft.startTime) < new Date()) { found.push(['ev-date', WORDS.pastTime]); }
    if (!draft.hostName && !editing) { found.push(['ev-host', WORDS.noHost]); }
    return found;
  }

  function busy(on, label) {
    var button = $('create-submit');
    button.disabled = on;
    button.textContent = label;
  }

  function refusal(error) {
    if (error && error.message === 'turnstile') { return WORDS.turnstile; }
    switch (error.code) {
      case 'too_many_events': return WORDS.tooManyEvents;
      case 'too_many_tries': return WORDS.tooManyTries;
      case 'turnstile_failed': case 'turnstile_unavailable': return WORDS.turnstile;
      case 'invalid_event': case 'bad_request': case '23514': return WORDS.badField;
      case 'not_configured': return WORDS.notOpen;
      case 'RD015': return WORDS.cancelled;
      default: return WORDS.offline;
    }
  }

  // Leaves for the event's page, with a toast waiting there.
  function arriveAt(code, toast, fresh) {
    try {
      window.sessionStorage.setItem(NAV_TOAST, toast);
      if (fresh) { window.sessionStorage.setItem(JUST_MADE, code); }
    } catch (e) { /* No toast this time. */ }
    window.location.assign('/events/' + code);
  }

  function make(draft) {
    busy(true, WORDS.creating);
    R.turnstile.token().then(function (captcha) { return R.store.createEvent(draft, captcha); }).then(function (made) {
      R.store.clearDraft();
      arriveAt(made.code, made.slotsFailed ? WORDS.slotsFailed : WORDS.ready, true);
    }, function (error) {
      busy(false, WORDS.create);
      if (error.code === 'not_signed_in') { R.auth.signOut(); askToSignIn(); return; }
      if (error.code === 'profile_needed') { showHostField(true); showError('ev-host', WORDS.noHost); $('ev-host').focus(); return; }
      formError(refusal(error));
    });
  }

  function save(draft) {
    busy(true, WORDS.saving);
    R.store.updateEvent(editing, draft).then(function (failed) {
      arriveAt(editing.code, failed ? WORDS.slotsFailed : WORDS.updated, false);
    }, function (error) {
      busy(false, WORDS.save);
      formError(refusal(error));
    });
  }

  // Signing in takes the place of the button; once done, the event is made.
  function askToSignIn(failed) {
    $('create-foot').hidden = true;
    var spot = R.clear($('create-signin'));
    spot.hidden = false;
    spot.appendChild(R.signin.panel({
      title: WORDS.signInTitle,
      lede: WORDS.signInLede,
      failed: failed,
      onSignedIn: function () {
        R.clear(spot).hidden = true;
        $('create-foot').hidden = false;
        afterSignIn().then(function () { submit(); });
      }
    }));
    $('signin-title').focus();
  }

  function submit(event) {
    if (event) { event.preventDefault(); }
    // Something typed into the bring list but not added yet still counts.
    if ($('ev-slot').value.trim() && $('ev-bring').getAttribute('aria-checked') === 'true') { addSlot(); }
    formError('');
    var draft = read();
    var found = problems(draft);
    CHECKED.forEach(function (id) { showError(id, ''); });
    if (found.length) {
      found.forEach(function (pair) { showError(pair[0], pair[1]); });
      $(found[0][0]).focus();
      return;
    }
    if (editing) { save(draft); return; }
    if (!draftId) { draftId = R.store.newId(); draft.id = draftId; R.store.saveDraft(draft); }
    if (!R.auth.signedIn()) { askToSignIn(); return; }
    make(draft);
  }

  // The name field shows only while the account's name isn't known: signed out, or new here.
  function showHostField(on) {
    $('host-group').hidden = !on;
    if (!on) { showError('ev-host', ''); }
  }

  function afterSignIn() {
    return R.store.myName().then(function (name) {
      profileName = name;
      showHostField(!name && !editing);
      drawPreview();
    });
  }

  function setMode(isEdit) {
    $('create-title').textContent = isEdit ? WORDS.editTitle : WORDS.newTitle;
    document.title = 'Rounds · ' + (isEdit ? WORDS.editTitle : WORDS.newTitle);
    busy(false, isEdit ? WORDS.save : WORDS.create);
    $('create-cancel').hidden = !isEdit;
    $('ev-date').min = f.isoDay(today());
    CHECKED.forEach(function (id) { showError(id, ''); });
  }

  function openNew() {
    var draft = R.store.loadDraft() || starter();
    if (!draft.date || f.day(draft.date) < today()) { draft.date = nextSaturday(); }
    setMode(false);
    fill(draft);
    drawPreview();
    $('create-form').hidden = false;
    return R.auth.signedIn() ? afterSignIn() : Promise.resolve(showHostField(true));
  }

  function openEdit(code) {
    setMode(true);
    showHostField(false);
    if (!R.auth.signedIn()) { window.location.replace('/events'); return Promise.resolve(); }
    return R.store.getEvent(code).then(function (ev) {
      if (!ev) { return notHere(WORDS.notYours); }
      if (ev.cancelled) { return notHere(WORDS.cancelled); }
      editing = ev;
      profileName = ev.hostName;
      fill(toDraft(ev));
      drawPreview();
      $('create-form').hidden = false;
      $('create-cancel').href = '/events/' + code;
    }, function () { return notHere(WORDS.offline); });
  }

  function notHere(message) {
    $('create-page').hidden = true;
    var spot = $('create-missing');
    spot.hidden = false;
    spot.appendChild(R.ui.empty(message, 'Your events lists every event you host.',
      [h('a', { class: 'btn', href: '/events' }, 'Your events')]));
  }

  function init() {
    var form = $('create-form');
    form.addEventListener('input', function (event) {
      if (CHECKED.indexOf(event.target.id) !== -1) { showError(event.target.id, ''); }
      changed();
    });
    form.addEventListener('submit', submit);
    $('ev-bring').addEventListener('click', function () {
      var on = $('ev-bring').getAttribute('aria-checked') !== 'true';
      setBringList(on);
      changed();
      if (on) { $('ev-slot').focus(); }
    });
    $('ev-slot-add').addEventListener('click', addSlot);
    $('ev-slot').addEventListener('keydown', function (event) {
      if (event.key === 'Enter') { event.preventDefault(); addSlot(); }
    });
    R.turnstile.start();

    var edit = new URLSearchParams(window.location.search).get('edit');
    var code = edit ? edit.toUpperCase() : null;
    R.auth.readReturn().then(function (back) {
      R.site.refreshNav();
      if (code && R.config.codeShape.test(code)) { return openEdit(code); }
      return openNew().then(function () {
        if (back && back.failed) { askToSignIn(true); }
        // Back from Sign in with Apple with a finished form: carry on making it.
        else if (back && back.signedIn && draftId) { submit(); }
      });
    });
  }

  R.create = { init: init };
})(window.Rounds);
