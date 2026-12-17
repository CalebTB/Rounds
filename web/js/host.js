/* roundsapp.net: the host's page for one event (/events/<CODE>; boards SiteHost and
   SiteHostPhone) and Your events (/events; SiteYourEvents), from the Rounds Website preview's
   host.js (Sprint 18 Part B). Both read with the host's own token (store.js). */
(function (R) {
  'use strict';

  var $ = R.$;
  var h = R.h;
  var f = R.format;
  var ui = R.ui;
  var limits = R.config.limits;
  var GROUPS = [['going', 'Going'], ['maybe', 'Maybe'], ['no', 'Can’t go']];

  var WORDS = {
    hosting: 'You’re hosting',
    yourEvents: 'Your events',
    guests: 'Guests',
    noAnswers: 'No answers yet. Share the link and they show up here as they come in.',
    bringList: 'Bring list',
    nothingYet: 'Nothing on it yet',
    claimed: function (n, of) { return n + ' of ' + of + ' claimed'; },
    notClaimed: 'Not claimed',
    somethingToBring: 'Something to bring',
    add: 'Add',
    bringFull: 'A bring list holds ' + limits.slots + ' things at most.',
    bringFailed: 'Couldn’t change the bring list. Try again.',
    inviteLink: 'Invite link',
    copy: 'Copy link',
    copied: 'Copied',
    copyFailed: 'Couldn’t copy. Select the link and copy it.',
    anyone: 'Anyone with the link can answer. No account and no app needed.',
    openGuestPage: 'Open the guest page',
    edit: 'Edit event',
    remove: 'Remove event',
    removeAsk: 'Remove this event? Anyone who opens the link sees it’s off. You can’t undo this.',
    removeYes: 'Remove',
    keep: 'Keep it',
    removed: 'Event removed',
    removeFailed: 'Couldn’t remove the event. Try again.',
    missingTitle: 'That event isn’t here',
    missingBody: 'It isn’t one you host, or its link was changed in the app. Your events lists every event you host.',
    goneTitle: 'This event was removed',
    goneBody: 'Its link no longer works.',
    offlineTitle: 'Couldn’t load this page',
    offlineBody: 'Check your connection and try again.',
    tryAgain: 'Try again',
    create: 'Create an event',
    noEventsTitle: 'No events yet',
    noEventsBody: 'Events you make show up on this page, and in the Rounds app when you sign in there.',
    listLede: 'Every event you host. They’re in the Rounds app too, when you sign in with the same account.',
    going: function (n) { return n + ' going'; },
    over: 'Over',
    signedInAs: function (email) { return email ? 'Signed in as ' + email + '.' : 'Signed in.'; },
    signOut: 'Sign out'
  };

  function blockHead(title, meta) {
    return h('div', { class: 'block-head' },
      h('h2', { class: 'title-2' }, title),
      h('span', { class: 'callout muted' }, meta));
  }

  // Everyone who answered, grouped by answer. The host leads the Going list.
  function guests(ev, cascade) {
    var totals = f.counts(ev);
    var answered = ev.people.filter(function (p) { return p.answer; });
    var block = h('section', { class: cascade ? 'card block cascade-in' : 'card block' }, blockHead(WORDS.guests, f.countsLine(ev)));
    GROUPS.forEach(function (group) {
      var rows = answered.filter(function (p) { return p.answer === group[0]; });
      if (group[0] !== 'going' && !rows.length) { return; }
      var list = h('ul', { class: 'people' });
      if (group[0] === 'going') { list.appendChild(ui.person('You', 0, 'Host', ev.hostName)); }
      rows.forEach(function (p) { list.appendChild(ui.person(p.name, answered.indexOf(p) + 1, f.plusTag(p.plusOnes))); });
      block.appendChild(h('h3', { class: 'overline group-label' }, group[1] + ' · ' + totals[group[0]]));
      block.appendChild(list);
    });
    if (!answered.length) { block.appendChild(h('p', { class: 'callout muted' }, WORDS.noAnswers)); }
    return block;
  }

  function bringList(ev, root) {
    if (!ev.bringListOn) { return null; }
    var claimed = ev.slots.filter(function (slot) { return slot.claimedBy || slot.claimedByGuest; }).length;
    var input = h('input', { id: 'host-slot', type: 'text', maxlength: limits.slotLabel, placeholder: 'A bag of ice', autocomplete: 'off' });

    function add() {
      var label = input.value.trim();
      if (!label) { input.focus(); return; }
      if (ev.slots.length >= limits.slots) { R.toast(WORDS.bringFull); return; }
      R.store.addSlot(ev.id, label).then(function () { return reload(root, ev.code); }).then(function () {
        var next = $('host-slot');
        if (next) { next.focus(); }
      }, function (error) { R.toast(error.code === 'RD044' ? WORDS.bringFull : WORDS.bringFailed); });
    }
    input.addEventListener('keydown', function (event) {
      if (event.key === 'Enter') { event.preventDefault(); add(); }
    });

    var rows = ev.slots.map(function (slot) {
      return h('div', { class: 'row' },
        h('span', { class: 'row-text body' }, slot.label),
        h('span', { class: 'callout muted' }, ui.claimerName(ev, slot) || WORDS.notClaimed),
        h('button', {
          type: 'button', class: 'icon-btn', 'aria-label': 'Remove ' + slot.label,
          onclick: function () {
            R.store.removeSlot(slot.id).then(function () { return reload(root, ev.code); }, function () { R.toast(WORDS.bringFailed); });
          }
        }, R.icon('x', true)));
    });

    return h('section', { class: 'card block' },
      blockHead(WORDS.bringList, ev.slots.length ? WORDS.claimed(claimed, ev.slots.length) : WORDS.nothingYet),
      rows.length ? h('div', { class: 'rows' }, rows) : null,
      h('div', { class: 'add-line' },
        h('label', { class: 'field', for: 'host-slot' }, h('span', null, WORDS.somethingToBring), input),
        h('button', { type: 'button', class: 'btn btn-quiet', onclick: add }, WORDS.add)));
  }

  // Copy the link. The button itself says it worked, then goes back to normal.
  function copyLink(text, button) {
    var sorry = function () { R.toast(WORDS.copyFailed); };
    var copied = function () {
      button.textContent = WORDS.copied;
      button.classList.add('btn-done');
      R.motion.replay(button, 'bump');
      R.motion.later(R.config.toastMs, function () {
        button.textContent = WORDS.copy;
        button.classList.remove('btn-done');
      });
    };
    try { navigator.clipboard.writeText(text).then(copied, sorry); }
    catch (e) { sorry(); }
  }

  // The invite link and what the host can do with the event.
  function shareCard(ev, fresh) {
    var link = f.link(ev.code);
    var removeSpot = h('div');
    var copyButton = h('button', { type: 'button', class: 'btn btn-block', onclick: function () { copyLink('https://' + link, copyButton); } }, WORDS.copy);

    function offerRemove() {
      R.clear(removeSpot).appendChild(h('button', { type: 'button', class: 'linklike danger', onclick: confirmRemove }, WORDS.remove));
    }
    function confirmRemove() {
      var yes = h('button', {
        type: 'button', class: 'btn btn-danger',
        onclick: function () {
          yes.disabled = true;
          R.store.cancelEvent(ev.id).then(function () {
            try { window.sessionStorage.setItem('rounds.toast', WORDS.removed); } catch (e) { /* No toast. */ }
            window.location.assign('/events');
          }, function () { yes.disabled = false; R.toast(WORDS.removeFailed); });
        }
      }, WORDS.removeYes);
      R.clear(removeSpot).appendChild(h('div', { class: 'confirm' },
        h('p', { class: 'callout' }, WORDS.removeAsk),
        h('div', { class: 'confirm-actions' }, yes, h('button', { type: 'button', class: 'btn btn-quiet', onclick: offerRemove }, WORDS.keep))));
    }
    offerRemove();

    return h('div', { class: 'card answer' },
      h('h2', { class: 'title-2' }, WORDS.inviteLink),
      h('div', { class: fresh ? 'link-line pop-in' : 'link-line' }, h('span', { class: 'link-text' }, link)),
      h('p', { class: 'footnote muted' }, WORDS.anyone),
      h('div', { class: 'stack gap-2' },
        copyButton,
        h('a', { class: 'btn btn-quiet btn-block', href: '/e/' + ev.code, target: '_blank', rel: 'noopener' }, WORDS.openGuestPage)),
      h('div', { class: 'divider', role: 'presentation' }),
      h('a', { class: 'btn btn-quiet btn-block', href: '/create?edit=' + ev.code }, WORDS.edit),
      removeSpot);
  }

  // fx.arrive: the page was just opened, so the guest list cascades in. fx.fresh: the event was just made.
  function draw(root, ev, fx) {
    fx = fx || {};
    R.clear(root);
    document.title = 'Rounds · ' + ev.title;
    root.appendChild(h('a', { class: 'back', href: '/events' }, R.icon('back', true), WORDS.yourEvents));
    root.appendChild(h('div', { class: 'event-layout' },
      h('div', { class: 'event-main' }, ui.hero(ev, WORDS.hosting), ui.facts(ev), guests(ev, fx.arrive), bringList(ev, root)),
      h('aside', { class: 'event-side', 'aria-label': 'Share this event' }, shareCard(ev, fx.fresh))));
  }

  function failed(root, retry) {
    R.clear(root).appendChild(ui.empty(WORDS.offlineTitle, WORDS.offlineBody,
      [h('button', { type: 'button', class: 'btn', onclick: retry }, WORDS.tryAgain)]));
  }

  function missing(root, gone) {
    R.clear(root).appendChild(ui.empty(gone ? WORDS.goneTitle : WORDS.missingTitle, gone ? WORDS.goneBody : WORDS.missingBody,
      [h('a', { class: 'btn', href: '/events' }, WORDS.yourEvents), h('a', { class: 'btn btn-quiet', href: '/create' }, WORDS.create)]));
  }

  // Draws the event again, keeping the page where it is (after a change, or coming back to the tab).
  function reload(root, code) {
    return R.store.getEvent(code).then(function (ev) {
      if (!ev || ev.cancelled) { missing(root, ev && ev.cancelled); return; }
      var y = window.scrollY;
      draw(root, ev, {});
      window.scrollTo(0, y);
    });
  }

  // Resolves to the event drawn, or null.
  function show(root, code, fresh) {
    return R.store.getEvent(code).then(function (ev) {
      if (!ev || ev.cancelled) { missing(root, ev && ev.cancelled); return null; }
      draw(root, ev, { arrive: true, fresh: fresh });
      return ev;
    }, function (error) {
      if (error.code === 'not_signed_in') { throw error; }
      failed(root, function () { show(root, code, false); });
      return null;
    });
  }

  function list(root) {
    return R.store.listHosting().then(function (events) {
      R.clear(root);
      if (!events.length) {
        root.appendChild(ui.empty(WORDS.noEventsTitle, WORDS.noEventsBody, [h('a', { class: 'btn', href: '/create' }, WORDS.create)]));
      } else {
        root.appendChild(h('div', { class: 'page-head' },
          h('h1', { class: 'title-1', tabindex: '-1' }, WORDS.yourEvents),
          h('p', { class: 'callout muted' }, WORDS.listLede)));
        root.appendChild(h('div', { class: 'card rows event-list' }, events.map(function (ev) {
          var tail = f.isOver(ev) ? WORDS.over : WORDS.going(f.counts(ev).going);
          return h('a', { class: 'row', href: '/events/' + ev.code },
            ui.dateTile(ev),
            h('span', { class: 'row-text' },
              h('span', { class: 'body-strong' }, ev.title),
              h('span', { class: 'footnote muted' }, f.whenLine(ev) + ' · ' + tail)),
            R.icon('chevron', true));
        })));
      }
      root.appendChild(h('p', { class: 'footnote muted signed-in-as' },
        WORDS.signedInAs(R.auth.email()), ' ',
        h('button', { type: 'button', class: 'linklike', onclick: function () { R.auth.signOut(); window.location.assign('/'); } }, WORDS.signOut)));
    }, function (error) {
      if (error.code === 'not_signed_in') { throw error; }
      failed(root, function () { list(root); });
    });
  }

  R.host = { show: show, reload: reload, list: list };
})(window.Rounds);
