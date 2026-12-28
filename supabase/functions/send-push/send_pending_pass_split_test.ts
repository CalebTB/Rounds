// plus-3 Part N: the push that the Rounds+ pass was split. Its words
// (V2PlusSplitPush), who gets it (the balance reminders switch, the group's
// mute), the version gate of its own (pass_split_min_app_version) and what a
// tap opens. The database's half (who gets a row, with which share, and the
// row going with the split) is in supabase/tests/pass_split_notice_test.sql.

import { assertEquals } from "jsr:@std/assert@1";
import { sendPending } from "./send_pending.ts";
import { ANA_EASTERN, BEN, FakeSender, FakeStore, row } from "./send_pending_fakes.ts";
import type { Device, Notification, Prefs } from "./types.ts";

const ANA_2_0: Device = { ...ANA_EASTERN, token: "token-ana-2-0", app_version: "2.0.0" };
const ANA_1_6: Device = { ...ANA_EASTERN, token: "token-ana-1-6", app_version: "1.6.0" };
const ANA_1_5: Device = { ...ANA_EASTERN, token: "token-ana-1-5", app_version: null };
const BEN_2_1: Device = { ...BEN, app_version: "2.1.0" };

/** Sam split g1's pass, and [user] is in it. */
function split(id: string, user: string, data: Record<string, unknown> = {}): Notification {
  return {
    id, user_id: user, kind: "pass_split", event_id: null, actor_id: "sam", group_id: "g1",
    data: {
      actor_name: "Sam", group_name: "The Usuals", expense_id: "x1",
      amount_cents: 2499, people_count: 7, share_cents: 357, ...data,
    },
  };
}

async function send(rows: Notification[], phones: Device[], settings: Prefs[] = [], muted = false) {
  const store = new FakeStore(rows, phones, settings);
  store.members = ["ana", "ben"].map((user_id) => ({ user_id, group_id: "g1", muted }));
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  return { store, sender, summary };
}

Deno.test("it reads as the board's: the group, who split it, among how many, and your own share", async () => {
  const { sender } = await send(
    [split("s1", "ana"), split("s2", "ben", { people_count: 4, share_cents: 600 })],
    [ANA_2_0, BEN_2_1],
  );
  assertEquals(sender.sent.map((m) => [m.token, m.title, m.body]), [
    ["token-ana-2-0", "The Usuals", "Sam split Rounds+ among 7 of you. Your share is $3.57."],
    ["token-ben", "The Usuals", "Sam split Rounds+ among 4 of you. Your share is $6."],
  ]);
});

Deno.test("its data names the group, the cost and the buyer, so a tap can open Settle up with them", async () => {
  const { sender } = await send([split("s1", "ana")], [ANA_2_0]);
  assertEquals(sender.sent[0].data, {
    kind: "pass_split", notification_id: "s1", group_id: "g1", expense_id: "x1", actor_id: "sam",
  });
});

Deno.test("Done when: an old phone is sent no push", async () => {
  const { store, sender } = await send([split("s1", "ana")], [ANA_1_6, ANA_1_5, ANA_2_0]);
  assertEquals(sender.sent.map((m) => m.token), ["token-ana-2-0"]);
  assertEquals(store.askedForPassSplitVersion, 1);
  assertEquals(store.askedForVersion, 0, "the crew chat's minimum isn't its gate");
  assertEquals(store.pushed.has("s1"), true, "the row counts as handled");
});

Deno.test("the gate is the setting's, and a batch with no split doesn't read it", async () => {
  const store = new FakeStore([split("s1", "ana")], [ANA_2_0]);
  store.passSplitMin = "2.1.0";
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent, []);

  const other = await send([row("n1", "ana", "event_new")], [ANA_1_5]);
  assertEquals(other.store.askedForPassSplitVersion, 0);
  assertEquals(other.sender.sent.length, 1);
});

Deno.test("balance reminders off stops it, and so does muting the group", async () => {
  const off: Prefs = {
    user_id: "ana", event_reminders: true, rsvp_nudges: true, chat_messages: true, balance_reminders: false,
  };
  assertEquals((await send([split("s1", "ana")], [ANA_2_0], [off])).sender.sent, []);
  assertEquals((await send([split("s1", "ana")], [ANA_2_0], [], true)).sender.sent, []);
  const others: Prefs = { ...off, event_reminders: false, rsvp_nudges: false, chat_messages: false, balance_reminders: true };
  assertEquals((await send([split("s1", "ana")], [ANA_2_0], [others])).sender.sent.length, 1);
});

Deno.test("someone who has left the group since gets nothing", async () => {
  const store = new FakeStore([split("s1", "ana")], [ANA_2_0]);
  store.members = [{ user_id: "ben", group_id: "g1" }];
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent, []);
});

Deno.test("a row missing the share or the count isn't sent", async () => {
  const { sender, summary } = await send(
    [split("s1", "ana", { share_cents: undefined }), split("s2", "ana", { people_count: undefined })],
    [ANA_2_0],
  );
  assertEquals(sender.sent, []);
  assertEquals(summary.skipped, 2);
});
