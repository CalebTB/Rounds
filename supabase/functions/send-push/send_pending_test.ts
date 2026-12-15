import { assertEquals } from "jsr:@std/assert@1";
import { sendPending } from "./send_pending.ts";
import type { PushSender, SendResult } from "./sender.ts";
import type { GuestReach, Membership, PushStore } from "./store.ts";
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
  circles = new Map<string, string>();
  circlePeople: { circle_id: string; user_id: string }[] = [];
  eventCircles(eventIds: string[]) {
    return Promise.resolve(new Map([...this.circles].filter(([id]) => eventIds.includes(id))));
  }
  circleMembers(circleIds: string[]) {
    return Promise.resolve(this.circlePeople.filter((m) => circleIds.includes(m.circle_id)));
  }
  memberships(userIds: string[]) {
    return Promise.resolve(this.members.filter((m) => userIds.includes(m.user_id)));
  }
  reach: GuestReach[] = [];
  guestReach(eventIds: string[]) {
    return Promise.resolve(this.reach.filter((r) => eventIds.includes(r.event_id)));
  }
  bodies = new Map<string, string>();
  askedForBodies: string[][] = [];
  messageBodies(messageIds: string[]) {
    this.askedForBodies.push(messageIds);
    return Promise.resolve(new Map([...this.bodies].filter(([id]) => messageIds.includes(id))));
  }
  minVersion: string | null = "1.6.0";
  askedForVersion = 0;
  crewPushesMinVersion() {
    this.askedForVersion++;
    return Promise.resolve(this.minVersion);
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

Deno.test("a circle event reaches only the people still in the circle (Sprint 16.5)", async () => {
  const store = new FakeStore(
    [row("n1", "ana", "event_new"), row("n2", "ben", "event_new")],
    [ANA_EASTERN, BEN],
  );
  store.circles = new Map([["e1", "c1"]]);
  store.circlePeople = [{ circle_id: "c1", user_id: "ben" }];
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
    [{ user_id: "ana", event_reminders: false, rsvp_nudges: false, chat_messages: true, balance_reminders: true }],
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
    [{ user_id: "ben", event_reminders: true, rsvp_nudges: false, chat_messages: true, balance_reminders: true }],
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

// A chat row as the claim hands it over: the messages to push in sending.
function chatRow(id: string, user: string, sending: Array<[string, string]>): Notification {
  return {
    id,
    user_id: user,
    kind: "chat_message",
    event_id: "e1",
    data: {
      title: "Friendsgiving",
      starts_at: "2026-11-29T02:00:00Z",
      time_zone: "America/Chicago",
      actor_name: sending.at(-1)?.[1] ?? "Priya",
      message_count: sending.length,
      sender_ids: [],
      sending: sending.map(([message_id, actor_name]) => ({ message_id, actor_name })),
    },
  };
}

Deno.test("a chat row sends one push per message, each with its sender and words, titled with the event", async () => {
  const store = new FakeStore(
    [chatRow("c1", "ana", [["m1", "Priya"], ["m2", "Jordan"]])],
    [ANA_EASTERN, ANA_CENTRAL],
  );
  store.bodies = new Map([["m1", "Who's bringing pie?"], ["m2", "Me!"]]);
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => [m.token, m.title, m.body]), [
    ["token-ana-eastern", "Friendsgiving", "Priya: Who's bringing pie?"],
    ["token-ana-central", "Friendsgiving", "Priya: Who's bringing pie?"],
    ["token-ana-eastern", "Friendsgiving", "Jordan: Me!"],
    ["token-ana-central", "Friendsgiving", "Jordan: Me!"],
  ]);
  assertEquals(sender.sent[0].data, { kind: "chat_message", notification_id: "c1", event_id: "e1" });
  assertEquals(summary, { claimed: 1, sent: 4, skipped: 0, gone: 0, failed: 0 });
  assertEquals(store.askedForBodies, [["m1", "m2"]]);
});

Deno.test("Done when: a muted chat's row has nothing to send, and no push goes out", async () => {
  const store = new FakeStore([chatRow("c1", "ana", [])], [ANA_EASTERN]);
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent, []);
  assertEquals(summary, { claimed: 1, sent: 0, skipped: 1, gone: 0, failed: 0 });
  assertEquals(store.pushed.has("c1"), true);
});

Deno.test("a message deleted before its push is never pushed; the rest of the row still is", async () => {
  const store = new FakeStore([chatRow("c1", "ana", [["m1", "Priya"], ["m2", "Jordan"]])], [ANA_EASTERN]);
  store.bodies = new Map([["m2", "Still here"]]);
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.body), ["Jordan: Still here"]);
});

Deno.test("a chat row whose every message is gone is handled and not sent", async () => {
  const store = new FakeStore([chatRow("c1", "ana", [["m1", "Priya"]])], [ANA_EASTERN]);
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent, []);
  assertEquals(summary.skipped, 1);
});

Deno.test("chat messages switched off: no chat push, other kinds still go", async () => {
  const store = new FakeStore(
    [chatRow("c1", "ana", [["m1", "Priya"]]), row("n1", "ana", "event_new")],
    [ANA_EASTERN],
    [{ user_id: "ana", event_reminders: true, rsvp_nudges: true, chat_messages: false, balance_reminders: true }],
  );
  store.bodies = new Map([["m1", "Hi"]]);
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.data.kind), ["event_new"]);
  assertEquals(summary, { claimed: 2, sent: 1, skipped: 1, gone: 0, failed: 0 });
});

Deno.test("someone who left the group gets no chat push", async () => {
  const store = new FakeStore([chatRow("c1", "ana", [["m1", "Priya"]])], [ANA_EASTERN]);
  store.members = [{ user_id: "ana", group_id: "other" }];
  store.bodies = new Map([["m1", "Hi"]]);
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent, []);
});

Deno.test("with no chat rows, the batch asks for no message ids", async () => {
  const store = new FakeStore([row("n1", "ana", "event_new")], [ANA_EASTERN]);
  await sendPending(store, new FakeSender());
  assertEquals(store.askedForBodies, [[]]);
});

Deno.test("a new cost's push names its expense, and a balance nudge's who nudged, so a tap opens them", async () => {
  const cost: Notification = {
    id: "x1",
    user_id: "ana",
    kind: "expense_new",
    event_id: "e1",
    actor_id: "sam",
    data: { ...EVENT_DATA, actor_name: "Sam", expense_id: "cost-1", amount_cents: 9600, share_cents: 1600, note: "Groceries" },
  };
  const nudge: Notification = {
    id: "x2",
    user_id: "ana",
    kind: "balance_nudge",
    event_id: null,
    actor_id: "jordan",
    data: { actor_name: "Jordan", amount_cents: 1800 },
  };
  const paid: Notification = {
    id: "x3",
    user_id: "ana",
    kind: "balance_paid",
    event_id: null,
    actor_id: "jordan",
    data: { actor_name: "Jordan", side: "debtor", amount_cents: 1800, expense_id: "cost-1" },
  };
  const store = new FakeStore([cost, nudge, paid], [ANA_EASTERN]);
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.data), [
    { kind: "expense_new", notification_id: "x1", event_id: "e1", expense_id: "cost-1" },
    { kind: "balance_nudge", notification_id: "x2", actor_id: "jordan" },
    { kind: "balance_paid", notification_id: "x3" },
  ]);
});

// Sprint 16: several groups. A muted group's rows are handled and not sent;
// a birthday waits for every shared group to be muted; the push names its group.

function inGroup(id: string, kind: string, group_id: string, extra: Partial<Notification> = {}): Notification {
  return { id, user_id: "ana", kind, event_id: null, actor_id: "ben", group_id, data: { actor_name: "Ben", amount_cents: 500 }, ...extra };
}

Deno.test("a muted group's rows are handled and not sent; another group's are, with their group_id", async () => {
  const store = new FakeStore(
    [inGroup("m1", "balance_nudge", "g1"), inGroup("m2", "balance_nudge", "g2"), row("m3", "ana", "event_new")],
    [ANA_EASTERN],
  );
  store.members = [
    { user_id: "ana", group_id: "g1", muted: true },
    { user_id: "ana", group_id: "g2", muted: false },
  ];
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.data), [
    { kind: "balance_nudge", notification_id: "m2", actor_id: "ben", group_id: "g2" },
  ]);
  assertEquals(summary, { claimed: 3, sent: 1, skipped: 2, gone: 0, failed: 0 });
  assertEquals(store.pushed.size, 3);
});

Deno.test("a birthday push stops only when every group shared with the birthday person is muted", async () => {
  const birthday = (id: string) =>
    inGroup(id, "birthday", "g1", { data: { actor_name: "Ben", year: 2026, days_before: 7 } });
  const shared = (g2Muted: boolean): Membership[] => [
    { user_id: "ana", group_id: "g1", muted: true },
    { user_id: "ana", group_id: "g2", muted: g2Muted },
    { user_id: "ben", group_id: "g1" },
    { user_id: "ben", group_id: "g2" },
  ];

  const open = new FakeStore([birthday("b1")], [ANA_EASTERN]);
  open.members = shared(false);
  const heard = new FakeSender();
  await sendPending(open, heard);
  assertEquals(heard.sent.map((m) => m.data), [
    { kind: "birthday", notification_id: "b1", group_id: "g1" },
  ]);

  const closed = new FakeStore([birthday("b2")], [ANA_EASTERN]);
  closed.members = shared(true);
  const quiet = new FakeSender();
  assertEquals((await sendPending(closed, quiet)).skipped, 1);
  assertEquals(quiet.sent, []);
});

// Sprint 17: one-offs and guests. A one-off has no group; its rows reach its
// host and its claimed guests, as event_guest_reach says.

Deno.test("a one-off's row goes to its host and claimed guests still on it, not to anyone who left", async () => {
  const store = new FakeStore(
    [row("n1", "ana", "guest_answered", { actor_name: "Pat", answer: "going" }), row("n2", "ben", "event_changed",
      { changed: ["place"] })],
    [ANA_EASTERN, BEN],
  );
  store.groups = new Map();
  store.members = [];
  store.reach = [{ event_id: "e1", user_id: "ana", muted: false }];
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => [m.token, m.title, m.body]), [
    ["token-ana-eastern", "Holiday party", "Pat is going."],
  ]);
  assertEquals(sender.sent[0].data.group_id, undefined);
  assertEquals(summary.skipped, 1);
});

Deno.test("a guest on a group event is told, even outside the group and its circle; a muted guest isn't", async () => {
  const store = new FakeStore(
    [row("n1", "ana", "event_new"), row("n2", "ben", "event_new")],
    [ANA_EASTERN, BEN],
  );
  store.members = [];
  store.circles = new Map([["e1", "c1"]]);
  store.reach = [
    { event_id: "e1", user_id: "ana", muted: false },
    { event_id: "e1", user_id: "ben", muted: true },
  ];
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.token), ["token-ana-eastern"]);
  assertEquals(summary.skipped, 1);
});

// chat-2: the crew chat ----------------------------------------------------------------

function crewRow(id: string, user: string, sending: Array<Record<string, string>>): Notification {
  return {
    id,
    user_id: user,
    kind: "crew_message",
    event_id: null,
    group_id: "g1",
    data: { group_name: "The Usuals", actor_name: "Priya", message_count: sending.length, sender_ids: [], sending },
  };
}

const ANA_NEW: Device = { ...ANA_EASTERN, token: "token-ana-new", app_version: "1.6.0" };
const ANA_OLD: Device = { ...ANA_CENTRAL, token: "token-ana-old", app_version: null };

Deno.test("a crew row sends one push per message and card, titled with the group, to the phones that open it", async () => {
  const store = new FakeStore(
    [crewRow("c1", "ana", [
      { message_id: "m1", actor_name: "Priya" },
      { message_id: "m2", actor_name: "Jordan", card: "headcount" },
      { message_id: "m3", actor_name: "Jordan", card: "poll" },
    ])],
    [ANA_NEW, ANA_OLD],
  );
  store.bodies = new Map([["m1", "Lake?"], ["m2", "Lake day Saturday?"], ["m3", "Which pie?"]]);
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => [m.token, m.title, m.body]), [
    ["token-ana-new", "The Usuals", "Priya: Lake?"],
    ["token-ana-new", "The Usuals", "Jordan asked who’s free: Lake day Saturday?"],
    ["token-ana-new", "The Usuals", "Jordan started a poll: Which pie?"],
  ]);
  assertEquals(sender.sent[0].data, { kind: "crew_message", notification_id: "c1", group_id: "g1" });
  assertEquals(summary, { claimed: 1, sent: 3, skipped: 0, gone: 0, failed: 0 });
  assertEquals(store.askedForBodies, [["m1", "m2", "m3"]]);
});

Deno.test("Done when (chat-2, 7): a poll in an event chat skips a 1.5 phone; its other messages reach it", async () => {
  const row1 = chatRow("c1", "ana", [["m1", "Priya"], ["m2", "Jordan"]]);
  (row1.data.sending as Array<Record<string, string>>)[1].card = "poll";
  const store = new FakeStore([row1], [ANA_NEW, ANA_OLD]);
  store.bodies = new Map([["m1", "Pie?"], ["m2", "Which pie?"]]);
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => [m.token, m.body]), [
    ["token-ana-new", "Priya: Pie?"],
    ["token-ana-old", "Priya: Pie?"],
    ["token-ana-new", "Jordan started a poll: Which pie?"],
  ]);
});

Deno.test("a reaction on a crew message goes to the new phone only, with the group and the message", async () => {
  const reaction: Notification = {
    id: "r1", user_id: "ana", kind: "chat_reaction", event_id: null, group_id: "g1",
    data: { group_name: "The Usuals", actor_name: "Priya", reaction: "love", message_id: "m1" },
  };
  const store = new FakeStore([reaction], [ANA_NEW, ANA_OLD]);
  store.bodies = new Map([["m1", "Lake?"]]);
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => [m.token, m.title, m.body]), [["token-ana-new", "The Usuals", "Priya loved: Lake?"]]);
  assertEquals(sender.sent[0].data, { kind: "chat_reaction", notification_id: "r1", group_id: "g1", message_id: "m1" });
});

Deno.test("a crew row of a muted group, or of a group left, sends nothing; crew pushes follow the chat switch", async () => {
  const sending = [{ message_id: "m1", actor_name: "Priya" }];
  const muted = new FakeStore([crewRow("c1", "ana", sending)], [ANA_NEW]);
  muted.members = [{ user_id: "ana", group_id: "g1", muted: true }];
  muted.bodies = new Map([["m1", "Lake?"]]);
  const left = new FakeStore([crewRow("c1", "ana", sending)], [ANA_NEW]);
  left.members = [{ user_id: "ana", group_id: "other" }];
  left.bodies = new Map([["m1", "Lake?"]]);
  const off = new FakeStore(
    [crewRow("c1", "ana", sending)],
    [ANA_NEW],
    [{ user_id: "ana", event_reminders: true, rsvp_nudges: true, chat_messages: false, balance_reminders: true }],
  );
  off.bodies = new Map([["m1", "Lake?"]]);
  for (const store of [muted, left, off]) {
    const sender = new FakeSender();
    const summary = await sendPending(store, sender);
    assertEquals(sender.sent, []);
    assertEquals(summary.skipped, 1);
  }
});

Deno.test("with no chat rows, the batch doesn't read the app version setting", async () => {
  const store = new FakeStore([row("n1", "ana", "event_new")], [ANA_EASTERN]);
  await sendPending(store, new FakeSender());
  assertEquals(store.askedForVersion, 0);
});

// Nudges (nudges-1) ------------------------------------------------------------

function nudgeRow(id: string, user: string, asks: string[], extra: Record<string, unknown> = {}): Notification {
  return {
    id,
    user_id: user,
    kind: "event_nudge",
    event_id: "e1",
    actor_id: "sam",
    group_id: "g1",
    data: { title: "Friendsgiving", actor_name: "Caleb", asks, automatic: false, ...extra },
  };
}

Deno.test("Done when 8: a 1.5 phone gets an answer-only nudge as rsvp_nudge, and nothing else (nudges-1)", async () => {
  const store = new FakeStore(
    [nudgeRow("u1", "ana", ["answer"]), nudgeRow("u2", "ana", ["pay"], { note: "Groceries" })],
    [ANA_NEW, ANA_OLD],
  );
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => [m.token, m.data.kind, m.body]), [
    ["token-ana-new", "event_nudge", "Caleb is checking who’s in. Are you going?"],
    ["token-ana-old", "rsvp_nudge", "Caleb is checking who’s in. Are you going?"],
    ["token-ana-new", "event_nudge", "Caleb sent a reminder about Groceries. Open Rounds to see your share."],
  ]);
  assertEquals(sender.sent[1].data, { kind: "rsvp_nudge", notification_id: "u1", event_id: "e1", group_id: "g1" });
});

Deno.test("Done when 5: a nudge from a group the person turned nudges down for sends nothing; a reminder still goes (nudges-1)", async () => {
  const store = new FakeStore(
    [
      nudgeRow("u1", "ana", ["answer"]),
      row("u2", "ana", "rsvp_nudge"),
      row("u3", "ana", "reminder", { lead: "day" }),
    ],
    [ANA_NEW],
  );
  store.members = [{ user_id: "ana", group_id: "g1", nudges_off: true }];
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => m.data.kind), ["reminder"]);
  assertEquals(summary.skipped, 2);
});

Deno.test("a balance nudge is held back only when every group shared with the sender has nudges down (nudges-1)", async () => {
  const balance = (id: string): Notification => ({
    id, user_id: "ana", kind: "balance_nudge", event_id: null, actor_id: "ben", group_id: "g1",
    data: { actor_name: "Ben", amount_cents: 1800 },
  });
  const store = new FakeStore([balance("b1")], [ANA_NEW]);
  store.members = [
    { user_id: "ana", group_id: "g1", nudges_off: true },
    { user_id: "ana", group_id: "g2" },
    { user_id: "ben", group_id: "g1" },
    { user_id: "ben", group_id: "g2" },
  ];
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent.length, 1, "nudges are still on in g2, which Ana shares with Ben");

  const held = new FakeStore([balance("b2")], [ANA_NEW]);
  held.members = [
    { user_id: "ana", group_id: "g1", nudges_off: true },
    { user_id: "ana", group_id: "g2", nudges_off: true },
    { user_id: "ben", group_id: "g1" },
    { user_id: "ben", group_id: "g2" },
  ];
  const quiet = new FakeSender();
  await sendPending(held, quiet);
  assertEquals(quiet.sent.length, 0);
});

Deno.test("a nudge only about a payment follows balance reminders; the rest follow RSVP nudges (nudges-1)", async () => {
  const off = (over: Partial<Prefs>): Prefs => ({
    user_id: "ana", event_reminders: true, rsvp_nudges: true, chat_messages: true, balance_reminders: true, ...over,
  });
  const rows = [nudgeRow("p1", "ana", ["pay"]), nudgeRow("p2", "ana", ["pay", "bring"], { labels: ["Rolls"], open_count: 1 })];
  const noBalance = new FakeSender();
  await sendPending(new FakeStore(rows, [ANA_NEW], [off({ balance_reminders: false })]), noBalance);
  assertEquals(noBalance.sent.map((m) => m.data.notification_id), ["p2"]);
  const noRsvp = new FakeSender();
  await sendPending(new FakeStore(rows, [ANA_NEW], [off({ rsvp_nudges: false })]), noRsvp);
  assertEquals(noRsvp.sent.map((m) => m.data.notification_id), ["p1"]);
});
