import { assertEquals } from "jsr:@std/assert@1";
import { sendPending } from "./send_pending.ts";
import type { PushSender, SendResult } from "./sender.ts";
import type { Membership, PushStore } from "./store.ts";
import type { Device, Notification, Prefs, PushMessage } from "./types.ts";

const EVENT_DATA = {
  title: "Holiday party",
  actor_name: "Marcus",
  starts_at: "2026-11-29T02:00:00Z",
  time_zone: "America/Chicago",
};

/** An in-memory database: the rows, who has which phones, who is in which group. */
class FakeStore implements PushStore {
  pushed = new Set<string>();
  forgotten: string[] = [];
  groups = new Map([["e1", "g1"]]);
  members: Membership[] = [{ user_id: "ana", group_id: "g1" }, { user_id: "ben", group_id: "g1" }];
  rows: Notification[];
  phones: Device[];
  settings: Prefs[];
  constructor(rows: Notification[], phones: Device[], settings: Prefs[] = []) {
    this.rows = rows;
    this.phones = phones;
    this.settings = settings;
  }
  unpushedIds(limit: number) {
    return Promise.resolve(this.rows.filter((r) => !this.pushed.has(r.id)).slice(0, limit).map((r) => r.id));
  }
  claim(ids: string[]) {
    const won = this.rows.filter((r) => ids.includes(r.id) && !this.pushed.has(r.id));
    won.forEach((r) => this.pushed.add(r.id));
    return Promise.resolve(won);
  }
  devices(userIds: string[]) {
    return Promise.resolve(this.phones.filter((d) => userIds.includes(d.user_id)));
  }
  prefs(userIds: string[]) {
    return Promise.resolve(this.settings.filter((p) => userIds.includes(p.user_id)));
  }
  eventGroups(eventIds: string[]) {
    return Promise.resolve(new Map([...this.groups].filter(([id]) => eventIds.includes(id))));
  }
  memberships(userIds: string[]) {
    return Promise.resolve(this.members.filter((m) => userIds.includes(m.user_id)));
  }
  forgetToken(token: string) {
    this.forgotten.push(token);
    this.phones = this.phones.filter((d) => d.token !== token);
    return Promise.resolve();
  }
}

class FakeSender implements PushSender {
  readonly name = "fake";
  sent: PushMessage[] = [];
  answer: (m: PushMessage) => SendResult;
  constructor(answer: (m: PushMessage) => SendResult = () => "sent") {
    this.answer = answer;
  }
  send(message: PushMessage) {
    this.sent.push(message);
    return Promise.resolve(this.answer(message));
  }
}

function row(id: string, user: string, kind: string, extra: Record<string, unknown> = {}): Notification {
  return { id, user_id: user, kind, event_id: "e1", data: { ...EVENT_DATA, ...extra } };
}

const ANA_EASTERN: Device = { token: "token-ana-eastern", user_id: "ana", platform: "ios", time_zone: "America/New_York" };
const ANA_CENTRAL: Device = { token: "token-ana-central", user_id: "ana", platform: "android", time_zone: "America/Chicago" };
const BEN: Device = { token: "token-ben", user_id: "ben", platform: "android", time_zone: "America/Chicago" };

Deno.test("each row goes to every phone of its person, in that phone's zone, with the app's data keys", async () => {
  const store = new FakeStore([row("n1", "ana", "reminder", { lead: "day" })], [ANA_EASTERN, ANA_CENTRAL, BEN]);
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(summary, { claimed: 1, sent: 2, skipped: 0, gone: 0, failed: 0 });
  assertEquals(sender.sent.map((m) => [m.token, m.body]), [
    ["token-ana-eastern", "It’s tomorrow. Sat, Nov 28 · 9 PM."],
    ["token-ana-central", "It’s tomorrow. Sat, Nov 28 · 8 PM."],
  ]);
  assertEquals(sender.sent[0].data, { kind: "reminder", notification_id: "n1", event_id: "e1" });
  assertEquals(store.pushed.has("n1"), true);
});

Deno.test("Done when: someone who has left the group gets nothing, and the row is handled", async () => {
  const store = new FakeStore(
    [row("n1", "ana", "event_new"), row("n2", "ben", "event_new")],
    [ANA_EASTERN, BEN],
  );
  store.members = [{ user_id: "ben", group_id: "g1" }, { user_id: "ana", group_id: "other" }];
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.token), ["token-ben"]);
  assertEquals(summary.skipped, 1);
  assertEquals(store.pushed.has("n1"), true);
});

Deno.test("a row whose event is gone is handled and not sent", async () => {
  const store = new FakeStore([row("n1", "ana", "event_new")], [ANA_EASTERN]);
  store.groups = new Map();
  const sender = new FakeSender();
  assertEquals((await sendPending(store, sender)).skipped, 1);
  assertEquals(sender.sent, []);
});

Deno.test("a switch turned off stops its push, but the row is still handled", async () => {
  const store = new FakeStore(
    [row("n1", "ana", "reminder", { lead: "hours" }), row("n2", "ana", "rsvp_nudge"), row("n3", "ana", "event_new")],
    [ANA_EASTERN],
    [{ user_id: "ana", event_reminders: false, rsvp_nudges: false }],
  );
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.data.notification_id), ["n3"]);
  assertEquals(summary, { claimed: 3, sent: 1, skipped: 2, gone: 0, failed: 0 });
  assertEquals(store.pushed.size, 3);
});

Deno.test("a poll's rows go out in each phone's zone, and a tap opens the event; the nudge switch stops the poll nudge", async () => {
  const poll = { title: "Game night", actor_name: "Sam", time_zone: "America/Chicago" };
  const store = new FakeStore(
    [
      { id: "p1", user_id: "ana", kind: "poll_new", event_id: "e1", data: poll },
      { id: "p2", user_id: "ana", kind: "poll_picked", event_id: "e1", data: { ...poll, starts_at: "2026-12-06T02:00:00Z" } },
      { id: "p3", user_id: "ben", kind: "poll_nudge", event_id: "e1", data: poll },
    ],
    [ANA_EASTERN, BEN],
    [{ user_id: "ben", event_reminders: true, rsvp_nudges: false }],
  );
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => [m.token, m.body]), [
    ["token-ana-eastern", "Sam wants to find a date. Which days work for you?"],
    ["token-ana-eastern", "Sam set the date. Sat, Dec 5 · 9 PM."],
  ]);
  assertEquals(sender.sent.map((m) => m.data), [
    { kind: "poll_new", notification_id: "p1", event_id: "e1" },
    { kind: "poll_picked", notification_id: "p2", event_id: "e1" },
  ]);
  assertEquals(summary, { claimed: 3, sent: 2, skipped: 1, gone: 0, failed: 0 });
});

Deno.test("a token FCM calls gone is deleted, and not tried again in the same wake", async () => {
  const store = new FakeStore(
    [row("n1", "ana", "event_new"), row("n2", "ana", "event_cancelled")],
    [ANA_EASTERN, ANA_CENTRAL],
  );
  const sender = new FakeSender((m) => (m.token === "token-ana-eastern" ? "gone" : "sent"));
  const summary = await sendPending(store, sender);
  assertEquals(store.forgotten, ["token-ana-eastern"]);
  assertEquals(sender.sent.filter((m) => m.token === "token-ana-eastern").length, 1);
  assertEquals(summary, { claimed: 2, sent: 2, skipped: 0, gone: 1, failed: 0 });
});

Deno.test("a failed send keeps the token; a sender that throws counts as failed", async () => {
  const store = new FakeStore([row("n1", "ana", "event_new"), row("n2", "ben", "event_new")], [ANA_EASTERN, BEN]);
  const sender = new FakeSender((m) => {
    if (m.token === "token-ben") throw new Error("offline");
    return "failed";
  });
  const summary = await sendPending(store, sender);
  assertEquals(summary.failed, 2);
  assertEquals(store.forgotten, []);
  assertEquals(store.pushed.size, 2);
});

Deno.test("a row that can't be written, or a person with no phone, is handled and not sent", async () => {
  const store = new FakeStore(
    [row("n1", "ana", "not_a_kind"), row("n2", "ben", "event_new")],
    [ANA_EASTERN],
  );
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent, []);
  assertEquals(summary.claimed, 2);
  assertEquals(store.pushed.size, 2);
});

Deno.test("rows another wake claimed first are not sent twice", async () => {
  const store = new FakeStore([row("n1", "ana", "event_new"), row("n2", "ana", "event_new")], [ANA_EASTERN]);
  const first = new FakeSender();
  const second = new FakeSender();
  const [a, b] = await Promise.all([sendPending(store, first), sendPending(store, second)]);
  assertEquals(a.claimed + b.claimed, 2);
  assertEquals(first.sent.length + second.sent.length, 2);
});

Deno.test("it works in batches until nothing is left, up to its limit", async () => {
  const rows = Array.from({ length: 5 }, (_, i) => row(`n${i}`, "ana", "event_new"));
  const store = new FakeStore(rows, [ANA_EASTERN]);
  const summary = await sendPending(store, new FakeSender(), { batchSize: 2 });
  assertEquals(summary.claimed, 5);
  const capped = new FakeStore(rows.map((r) => ({ ...r })), [ANA_EASTERN]);
  assertEquals((await sendPending(capped, new FakeSender(), { batchSize: 2, maxBatches: 2 })).claimed, 4);
});
