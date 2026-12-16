// notify-1: the always list. A mention, and a change or cancel of a plan the
// person said Going or Maybe to, get past every Rounds mute and switch; but
// not past leaving the group or the circle, or the crew chat's app version.
// The plan's "Done when" lines are named as they are covered here; the
// database's half (the one-off's mute, the mention limit, blocks) is in
// supabase/tests/always_pushes_test.sql.

import { assertEquals } from "jsr:@std/assert@1";
import { sendPending } from "./send_pending.ts";
import { ANA_EASTERN, BEN, FakeSender, FakeStore, row } from "./send_pending_fakes.ts";
import type { Membership } from "./store.ts";
import type { Device, Notification, Prefs } from "./types.ts";

const ANA_NEW: Device = { ...ANA_EASTERN, token: "token-ana-new", app_version: "1.6.0" };
const ANA_OLD: Device = { ...ANA_EASTERN, token: "token-ana-old", app_version: null };
const MUTED: Membership[] = [{ user_id: "ana", group_id: "g1", muted: true }, { user_id: "ben", group_id: "g1" }];
const CHAT_OFF: Prefs = { user_id: "ana", event_reminders: true, rsvp_nudges: true, chat_messages: false, balance_reminders: true };

/** A mention of Ana in the event chat of e1. */
function mention(id = "m1"): Notification {
  return { ...row(id, "ana", "chat_mention", { actor_name: "Priya", message_id: "msg1" }), actor_id: "priya", group_id: "g1" };
}

/** A mention of Ana in g1's crew chat. */
function crewMention(id = "m2"): Notification {
  return {
    id, user_id: "ana", kind: "chat_mention", event_id: null, actor_id: "priya", group_id: "g1",
    data: { group_name: "The Usuals", actor_name: "Priya", message_id: "msg2" },
  };
}

function storeWith(rows: Notification[], phones: Device[] = [ANA_NEW], prefs: Prefs[] = []): FakeStore {
  const store = new FakeStore(rows, phones, prefs);
  store.bodies = new Map([["msg1", "Ana, plates?"], ["msg2", "Ana, lake?"]]);
  return store;
}

Deno.test("Done when 1: a mention reaches someone who muted the group, in its event chat and its crew chat", async () => {
  const store = storeWith([mention(), crewMention()]);
  store.members = MUTED;
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => [m.title, m.body]), [
    ["Holiday party", "Priya mentioned you: Ana, plates?"],
    ["The Usuals", "Priya mentioned you: Ana, lake?"],
  ]);
  assertEquals(summary.skipped, 0);
});

Deno.test("Done when 2: a mention reaches a one-off's host who muted it, and a claimed guest who muted it", async () => {
  const forBen: Notification = { ...mention("m3"), user_id: "ben", group_id: null };
  const store = storeWith([{ ...mention(), group_id: null }, forBen], [ANA_NEW, BEN]);
  store.groups = new Map();
  store.members = [];
  store.reach = [
    { event_id: "e1", user_id: "ana", muted: true },
    { event_id: "e1", user_id: "ben", muted: true },
  ];
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.token), ["token-ana-new", "token-ben"]);
});

Deno.test("Done when 3: a mention reaches someone with Chat messages switched off; their chat pushes don't", async () => {
  const chat: Notification = {
    ...row("c1", "ana", "chat_message", { sending: [{ message_id: "msg1", actor_name: "Priya" }] }),
    group_id: "g1",
  };
  const store = storeWith([mention(), crewMention(), chat], [ANA_NEW], [CHAT_OFF]);
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.data.kind), ["chat_mention", "chat_mention"]);
  assertEquals(summary.skipped, 1);
});

/** A change or a cancel of e1, to [user]. */
function change(id: string, user: string, kind = "event_changed"): Notification {
  const extra = kind === "event_changed" ? { changed: ["time"] } : {};
  return { ...row(id, user, kind, extra), actor_id: "sam", group_id: "g1" };
}

Deno.test("Done when 5: a change and a cancel reach Going and Maybe through a muted group", async () => {
  const store = storeWith(
    [change("x1", "ana"), change("x2", "ana", "event_cancelled"), change("x3", "ben"), change("x4", "ben", "event_cancelled")],
    [ANA_EASTERN, BEN],
  );
  store.members = [{ user_id: "ana", group_id: "g1", muted: true }, { user_id: "ben", group_id: "g1", muted: true }];
  store.answered = [
    { event_id: "e1", user_id: "ana", response: "going" },
    { event_id: "e1", user_id: "ben", response: "maybe" },
  ];
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => [m.token, m.data.kind]), [
    ["token-ana-eastern", "event_changed"],
    ["token-ana-eastern", "event_cancelled"],
    ["token-ben", "event_changed"],
    ["token-ben", "event_cancelled"],
  ]);
  assertEquals(summary.skipped, 0);
  assertEquals(store.askedForAnswers, [[["e1"], ["ana", "ben"]]]);
});

Deno.test("Done when 5: a change and a cancel reach Going through a muted one-off, as its host or a guest", async () => {
  const oneOff = (n: Notification): Notification => ({ ...n, group_id: null });
  const store = storeWith(
    [oneOff(change("x1", "ana")), oneOff(change("x2", "ben", "event_cancelled"))],
    [ANA_EASTERN, BEN],
  );
  store.groups = new Map();
  store.members = [];
  store.reach = [
    { event_id: "e1", user_id: "ana", muted: true },
    { event_id: "e1", user_id: "ben", muted: true },
  ];
  store.answered = [
    { event_id: "e1", user_id: "ana", response: "going" },
    { event_id: "e1", user_id: "ben", response: "going" },
  ];
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.token), ["token-ana-eastern", "token-ben"]);
});

Deno.test("Done when 6: muted, Can't or no answer gets no push about a change or cancel; unmuted, they're pushed", async () => {
  const rows = () => [change("x1", "ana"), change("x2", "ana", "event_cancelled"), change("x3", "ben")];
  const muted = storeWith(rows(), [ANA_EASTERN, BEN]);
  muted.members = [{ user_id: "ana", group_id: "g1", muted: true }, { user_id: "ben", group_id: "g1", muted: true }];
  muted.answered = [{ event_id: "e1", user_id: "ana", response: "no" }];
  const quiet = new FakeSender();
  assertEquals((await sendPending(muted, quiet)).skipped, 3);
  assertEquals(quiet.sent, []);

  const open = storeWith(rows(), [ANA_EASTERN, BEN]);
  open.answered = [{ event_id: "e1", user_id: "ana", response: "no" }];
  const heard = new FakeSender();
  await sendPending(open, heard);
  assertEquals(heard.sent.length, 3);
});

Deno.test("the answer is read as the push is sent: Going when told, Can't by the push, gets nothing through a mute", async () => {
  // The row was written while Ana was going (the database told her); her
  // answer by the time send-push claims it is Can't.
  const store = storeWith([change("x1", "ana")], [ANA_EASTERN]);
  store.members = MUTED;
  store.answered = [{ event_id: "e1", user_id: "ana", response: "no" }];
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent, []);
});

Deno.test("a batch with no change or cancel in it doesn't read answers", async () => {
  const store = storeWith([mention(), row("n1", "ana", "event_new")]);
  await sendPending(store, new FakeSender());
  assertEquals(store.askedForAnswers, []);
});

/** One row of every other kind, about e1 or g1, that pushes when nothing is muted. */
function everythingElse(): Notification[] {
  const inG1 = (n: Notification): Notification => ({ ...n, group_id: "g1" });
  return [
    inG1(row("o1", "ana", "event_new")),
    inG1(row("o2", "ana", "reminder", { lead: "day" })),
    inG1(row("o3", "ana", "chat_message", { sending: [{ message_id: "msg1", actor_name: "Priya" }] })),
    inG1({ ...row("o4", "ana", "chat_reaction", { reaction: "love", message_id: "msg1" }), actor_id: "priya" }),
    inG1(row("o5", "ana", "rsvp_nudge")),
    inG1({
      ...row("o6", "ana", "event_nudge", { title: "Friendsgiving", asks: ["answer"], automatic: false }),
      actor_id: "sam",
    }),
    inG1({
      ...row("o7", "ana", "expense_new", { expense_id: "cost-1", amount_cents: 9600, share_cents: 1600, note: "Groceries" }),
      actor_id: "sam",
    }),
    {
      id: "o8", user_id: "ana", kind: "balance_paid", event_id: null, actor_id: "ben", group_id: "g1",
      data: { actor_name: "Ben", side: "debtor", amount_cents: 1800 },
    },
    {
      id: "o9", user_id: "ana", kind: "birthday", event_id: null, actor_id: "ben", group_id: "g1",
      data: { actor_name: "Ben", year: 2026, days_before: 7 },
    },
    inG1(row("o10", "ana", "santa_drawn")),
    inG1(row("o11", "ana", "event_cancelled")),
  ];
}

Deno.test("Done when 7: nothing else gets past a muted group", async () => {
  const open = storeWith(everythingElse(), [ANA_NEW]);
  const heard = new FakeSender();
  await sendPending(open, heard);
  assertEquals(heard.sent.length, everythingElse().length, "each one pushes while nothing is muted");

  const muted = storeWith(everythingElse(), [ANA_NEW]);
  muted.members = MUTED;
  const quiet = new FakeSender();
  const summary = await sendPending(muted, quiet);
  assertEquals(quiet.sent, []);
  assertEquals(summary.skipped, everythingElse().length);
});

Deno.test("Done when 8: nothing on the list reaches someone who left the group or is outside the circle", async () => {
  const going = [{ event_id: "e1", user_id: "ana", response: "going" }];
  const left = storeWith([mention(), crewMention(), change("x1", "ana")]);
  left.members = [{ user_id: "ana", group_id: "other" }];
  left.answered = going;
  const outside = storeWith([mention(), change("x1", "ana")]);
  outside.circles = new Map([["e1", "c1"]]);
  outside.circlePeople = [{ circle_id: "c1", user_id: "ben" }];
  outside.answered = going;
  for (const store of [left, outside]) {
    const sender = new FakeSender();
    await sendPending(store, sender);
    assertEquals(sender.sent, []);
  }
});

Deno.test("Done when 8: a crew mention through a mute still skips a phone on 1.5", async () => {
  const store = storeWith([crewMention()], [ANA_NEW, ANA_OLD]);
  store.members = MUTED;
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.token), ["token-ana-new"]);
});

Deno.test("a mention gets past nudges turned down too, which never applied to it", async () => {
  const store = storeWith([mention()]);
  store.members = [{ user_id: "ana", group_id: "g1", muted: true, nudges_off: true }];
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent.length, 1);
  assertEquals(sender.sent[0].data, {
    kind: "chat_mention", notification_id: "m1", event_id: "e1", group_id: "g1", message_id: "msg1",
  });
});
