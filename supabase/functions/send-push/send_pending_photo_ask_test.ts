// photos-2: the push that asks for photos the morning after an event. Its
// words, the chat it opens, its own version gate
// (photo_ask_min_app_version), and what stops it. When it is written and to
// whom is in supabase/tests/photo_ask_test.sql.

import { assertEquals } from "jsr:@std/assert@1";
import { sendPending } from "./send_pending.ts";
import { ANA_EASTERN, FakeSender, FakeStore, row } from "./send_pending_fakes.ts";
import type { Device } from "./types.ts";

const NEW: Device = { ...ANA_EASTERN, token: "token-new", app_version: "2.0.0" };
const OLD: Device = { ...ANA_EASTERN, token: "token-old", app_version: "1.6.0" };
const NONE: Device = { ...ANA_EASTERN, token: "token-none", app_version: null };

const ask = () => row("a1", "ana", "photo_ask", { night: true });

Deno.test("Done when: the ask reads as the card does, and carries its event for the tap", async () => {
  const sender = new FakeSender();
  await sendPending(new FakeStore([ask()], [NEW]), sender);
  assertEquals(sender.sent.map((m) => [m.title, m.body]), [
    ["Holiday party", "Got photos from last night? Add them for everyone."],
  ]);
  assertEquals(sender.sent[0].data, { kind: "photo_ask", notification_id: "a1", event_id: "e1" });
});

Deno.test("a phone below the gate, or one that never told its version, gets none, and the row is handled", async () => {
  const store = new FakeStore([ask()], [OLD, NONE]);
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent, []);
  assertEquals(store.pushed.has("a1"), true);
});

Deno.test("the gate is its own, and is read only for a batch with an ask in it", async () => {
  const store = new FakeStore([ask()], [NEW]);
  store.photoMinVersion = "2.1.0";
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent, []);
  assertEquals([store.askedForPhotoVersion, store.askedForVersion], [1, 0]);

  const other = new FakeStore([row("n1", "ana", "reminder", { lead: "day" })], [OLD]);
  await sendPending(other, sender);
  assertEquals(other.askedForPhotoVersion, 0);
  assertEquals(sender.sent.length, 1);
});

Deno.test("chat messages switched off stops it", async () => {
  const off = {
    user_id: "ana", event_reminders: true, rsvp_nudges: true, chat_messages: false, balance_reminders: true,
  };
  const sender = new FakeSender();
  await sendPending(new FakeStore([ask()], [NEW], [off]), sender);
  assertEquals(sender.sent, []);
});
