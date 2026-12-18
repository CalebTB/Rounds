// bday-1: the birthday plan's four pushes. Their words, the card's push on
// the always list, the friends' pushes following the group's mute, the
// version gate (birthday_plan_min_app_version) and the "Update Rounds" words
// for a phone below it, and the plan_id a tap opens. The database's half
// (when each is written, to whom, the birthday person's switch) is in
// supabase/tests/birthday_plans_job_test.sql.

import { assertEquals } from "jsr:@std/assert@1";
import { sendPending } from "./send_pending.ts";
import { ANA_EASTERN, BEN, FakeSender, FakeStore } from "./send_pending_fakes.ts";
import type { Device, Notification } from "./types.ts";

const ANA_NEW: Device = { ...ANA_EASTERN, token: "token-ana-new", app_version: "1.7.0" };
const ANA_OLD: Device = { ...ANA_EASTERN, token: "token-ana-old", app_version: "1.6.0" };
const ANA_NONE: Device = { ...ANA_EASTERN, token: "token-ana-none", app_version: null };
const BEN_NEW: Device = { ...BEN, app_version: "1.7.1" };

/** A birthday plan row for [user] in g1, about Priya's plan p1. */
function plan(id: string, user: string, kind: string, data: Record<string, unknown> = {}): Notification {
  return {
    id, user_id: user, kind, event_id: null, actor_id: "priya", group_id: "g1",
    data: { actor_name: "Priya", plan_id: "p1", ...data },
  };
}

/** Ana's own card: no actor, her own name and the group's. */
function card(id = "c1"): Notification {
  return {
    id, user_id: "ana", kind: "birthday_card", event_id: null, actor_id: null, group_id: "g1",
    data: { plan_id: "p1", person_name: "Ana", group_name: "The Usuals" },
  };
}

function words(sender: FakeSender) {
  return sender.sent.map((m) => [m.title, m.body]);
}

Deno.test("Done when 10: the heads-up and the last call read as the board's, and open the plan", async () => {
  const store = new FakeStore([
    plan("h1", "ana", "birthday_heads_up", { birthday: "2026-12-15" }),
    plan("l1", "ben", "birthday_last_call", { signed_count: 5, group_size: 7 }),
  ], [ANA_NEW, BEN_NEW]);
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(words(sender), [
    ["Priya’s birthday is in 2 weeks", "There’s a card to sign and a wishlist to look at. Priya can’t see any of it."],
    ["Priya’s card goes out tomorrow", "5 of 7 have signed. Add yours before it goes."],
  ]);
  assertEquals(sender.sent[0].data, {
    kind: "birthday_heads_up", notification_id: "h1", group_id: "g1", plan_id: "p1",
  });
  assertEquals(sender.sent[1].data.plan_id, "p1");
});

Deno.test("Done when 18: the day's push says how many messages went, or leaves the card out", async () => {
  const store = new FakeStore([
    plan("t1", "ana", "birthday_today", { sent: true, note_count: 7 }),
    plan("t2", "ana", "birthday_today", { sent: true, note_count: 1 }),
    plan("t3", "ana", "birthday_today", { sent: false }),
  ], [ANA_NEW]);
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(words(sender), [
    ["It’s Priya’s birthday", "The card went out with 7 messages. Say happy birthday in crew chat."],
    ["It’s Priya’s birthday", "The card went out with 1 message. Say happy birthday in crew chat."],
    ["It’s Priya’s birthday", "Say happy birthday in crew chat."],
  ]);
});

Deno.test("Done when 12: the card's push names the birthday person and the group, and carries the plan", async () => {
  const store = new FakeStore([card()], [ANA_NEW]);
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(words(sender), [["Happy birthday, Ana", "The Usuals signed a card for you. Open it."]]);
  assertEquals(sender.sent[0].data, { kind: "birthday_card", notification_id: "c1", group_id: "g1", plan_id: "p1" });
});

Deno.test("Done when 7, 12: the card's push gets past the group's mute; the friends' pushes don't", async () => {
  const store = new FakeStore([card(), plan("h1", "ana", "birthday_heads_up"), plan("t1", "ana", "birthday_today")], [
    ANA_NEW,
  ]);
  store.members = [{ user_id: "ana", group_id: "g1", muted: true }];
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.data.kind), ["birthday_card"]);
  assertEquals(summary.skipped, 2);
});

Deno.test("Done when 7: a phone below the gate gets the card's push asking for an update, and no friends' push", async () => {
  const store = new FakeStore([card(), plan("h1", "ana", "birthday_heads_up"), plan("t1", "ana", "birthday_today")], [
    ANA_NEW,
    ANA_OLD,
    ANA_NONE,
  ]);
  const sender = new FakeSender();
  await sendPending(store, sender);
  const sent = sender.sent.map((m) => [m.token, m.data.kind, m.body]);
  assertEquals(sent, [
    ["token-ana-new", "birthday_card", "The Usuals signed a card for you. Open it."],
    ["token-ana-old", "birthday_card", "The Usuals signed a card for you. Update Rounds to open it."],
    ["token-ana-none", "birthday_card", "The Usuals signed a card for you. Update Rounds to open it."],
    ["token-ana-new", "birthday_heads_up", "There’s a card to sign and a wishlist to look at. Priya can’t see any of it."],
    ["token-ana-new", "birthday_today", "Say happy birthday in crew chat."],
  ]);
  assertEquals(sender.sent[1].title, "Happy birthday, Ana");
});

Deno.test("the birthday gate is its own: a 1.6.0 phone that opens crew pushes still waits for the plan's", async () => {
  const store = new FakeStore([plan("h1", "ana", "birthday_heads_up")], [ANA_OLD]);
  store.minVersion = "1.6.0";
  store.birthdayMinVersion = "1.7.0";
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent, []);
  assertEquals(store.askedForBirthdayVersion, 1);
  assertEquals(store.askedForVersion, 0, "no crew push in the batch, so the crew minimum isn't read");
});

Deno.test("a batch with no birthday plan row doesn't read the birthday gate", async () => {
  const store = new FakeStore([{ ...plan("b1", "ana", "birthday"), data: { actor_name: "Priya", year: 2026 } }], [
    ANA_OLD,
  ]);
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(store.askedForBirthdayVersion, 0);
  assertEquals(sender.sent.length, 1, "the week-ahead birthday push still goes to an older phone");
});

Deno.test("a friend who left the group since gets no birthday push", async () => {
  const store = new FakeStore([plan("h1", "ana", "birthday_heads_up")], [ANA_NEW]);
  store.members = [{ user_id: "ben", group_id: "g1" }];
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent, []);
});
