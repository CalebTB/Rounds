// act-1: buttons on a push. A new plan, a nudge to answer and a crew chat's
// headcount carry them on a phone on 2.0 or later; every other push, and
// every other phone, is sent as before. The plan's Builds 6 and its "Done
// when" line "a phone on 1.6 gets the plain notification" are covered here;
// what a press does is the database's (supabase/tests/answer_from_push_test.sql).

import { assertEquals } from "jsr:@std/assert@1";
import { fcmMessage } from "./fcm_message.ts";
import { sendPending } from "./send_pending.ts";
import { ANA_CENTRAL, ANA_EASTERN, FakeSender, FakeStore, row } from "./send_pending_fakes.ts";
import type { Device, Notification } from "./types.ts";

const IPHONE_2: Device = { ...ANA_EASTERN, token: "token-iphone-2", app_version: "2.0.0" };
const ANDROID_2: Device = { ...ANA_CENTRAL, token: "token-android-2", app_version: "2.1.3" };
const IPHONE_16: Device = { ...ANA_EASTERN, token: "token-iphone-16", app_version: "1.6.0" };
const ANDROID_16: Device = { ...ANA_CENTRAL, token: "token-android-16", app_version: "1.6.2" };
const IPHONE_15: Device = { ...ANA_EASTERN, token: "token-iphone-15", app_version: null };

/** A row about e1 in g1, to Ana. */
function planRow(id: string, kind: string, extra: Record<string, unknown> = {}): Notification {
  return { ...row(id, "ana", kind, extra), actor_id: "marcus", group_id: "g1" };
}

function nudgeRow(id: string, asks: string[], extra: Record<string, unknown> = {}): Notification {
  return {
    id, user_id: "ana", kind: "event_nudge", event_id: "e1", actor_id: "sam", group_id: "g1",
    data: { title: "Friendsgiving", actor_name: "Caleb", asks, automatic: false, ...extra },
  };
}

function crewRow(id: string, sending: Array<Record<string, string>>): Notification {
  return {
    id, user_id: "ana", kind: "crew_message", event_id: null, group_id: "g1",
    data: { group_name: "The Usuals", actor_name: "Priya", message_count: sending.length, sender_ids: [], sending },
  };
}

async function sent(store: FakeStore) {
  const sender = new FakeSender();
  const summary = await sendPending(store, sender);
  return { messages: sender.sent, summary };
}

Deno.test("a new plan carries Going, Maybe and Can't on a 2.0 phone, with its name and its time on that phone's clock", async () => {
  const { messages } = await sent(new FakeStore([planRow("n1", "event_new")], [IPHONE_2, ANDROID_2]));
  assertEquals(messages.map((m) => [m.token, m.title, m.body]), [
    ["token-iphone-2", "Holiday party", "Marcus invited you. Sat, Nov 28 · 9 PM."],
    ["token-android-2", "Holiday party", "Marcus invited you. Sat, Nov 28 · 8 PM."],
  ]);
  assertEquals(messages[0].data, {
    kind: "event_new", notification_id: "n1", event_id: "e1", group_id: "g1",
    buttons: "answer_plan", user_id: "ana", subject: "Holiday party", when: "Sat, Nov 28 · 9 PM",
  });
  assertEquals(messages[1].data, {
    kind: "event_new", notification_id: "n1", event_id: "e1", group_id: "g1",
    buttons: "answer_plan", user_id: "ana", subject: "Holiday party", when: "Sat, Nov 28 · 8 PM",
  });
});

Deno.test("Done when: a phone on 1.6, and one that never told its version, get the plain notification", async () => {
  const store = new FakeStore([planRow("n1", "event_new")], [IPHONE_16, ANDROID_16, IPHONE_15, IPHONE_2]);
  const { messages } = await sent(store);
  const plain = { kind: "event_new", notification_id: "n1", event_id: "e1", group_id: "g1" };
  assertEquals(messages.map((m) => [m.token, m.data.buttons]), [
    ["token-iphone-16", undefined],
    ["token-android-16", undefined],
    ["token-iphone-15", undefined],
    ["token-iphone-2", "answer_plan"],
  ]);
  assertEquals(messages[0].data, plain);
  assertEquals(messages[1].data, plain);
  assertEquals(messages[2].data, plain);
  // And it leaves as it always has: a notification Firebase draws, on Android too.
  assertEquals(fcmMessage(messages[1]), {
    message: {
      token: "token-android-16",
      notification: { title: "Holiday party", body: "Marcus invited you. Sat, Nov 28 · 8 PM." },
      data: plain,
      android: { priority: "high", notification: { sound: "default" } },
      apns: { headers: { "apns-priority": "10" }, payload: { aps: { sound: "default" } } },
    },
  });
});

Deno.test("with no minimum set, no phone gets buttons: a data-only push is never sent to a build that may not draw it", async () => {
  const store = new FakeStore([planRow("n1", "event_new")], [IPHONE_2, ANDROID_2]);
  store.buttonsMinVersion = null;
  const { messages } = await sent(store);
  assertEquals(messages.map((m) => m.data.buttons), [undefined, undefined]);
  assertEquals(messages.length, 2, "and both still get the push");
});

Deno.test("the minimum is the buttons' own: raising it holds them back from a 2.0 phone and nothing else", async () => {
  const store = new FakeStore([planRow("n1", "event_new")], [IPHONE_2, ANDROID_2]);
  store.buttonsMinVersion = "2.1.0";
  const { messages } = await sent(store);
  assertEquals(messages.map((m) => [m.token, m.data.buttons]), [
    ["token-iphone-2", undefined],
    ["token-android-2", "answer_plan"],
  ]);
});

Deno.test("a phone that is neither an iPhone nor an Android phone gets no buttons", async () => {
  const other: Device = { ...IPHONE_2, token: "token-other", platform: "web" };
  const { messages } = await sent(new FakeStore([planRow("n1", "event_new")], [other]));
  assertEquals(messages.map((m) => m.data.buttons), [undefined]);
});

Deno.test("a nudge to answer carries them: the one nudge, Nudge all, and the automatic one, alone or with a payment", async () => {
  const store = new FakeStore(
    [
      planRow("r1", "rsvp_nudge"),
      nudgeRow("u1", ["answer"]),
      nudgeRow("u2", ["answer", "pay"]),
      nudgeRow("u3", ["answer"], { automatic: true, days_to_go: 1 }),
    ],
    [IPHONE_2],
  );
  const { messages } = await sent(store);
  assertEquals(messages.map((m) => [m.data.kind, m.data.buttons, m.data.subject, m.title, m.body]), [
    ["rsvp_nudge", "answer_plan", "Holiday party", "Holiday party", "Marcus nudged you to reply. Sat, Nov 28 · 9 PM."],
    ["event_nudge", "answer_plan", "Friendsgiving", "Friendsgiving", "Caleb is checking who’s in. Are you going?"],
    ["event_nudge", "answer_plan", "Friendsgiving", "Friendsgiving", "Caleb is checking who’s in and about your share. Are you going?"],
    ["event_nudge", "answer_plan", "Friendsgiving", "Friendsgiving is tomorrow", "You haven’t answered yet. Are you going?"],
  ]);
  assertEquals(messages[0].data.when, "Sat, Nov 28 · 9 PM", "a nudge that names the time carries it");
  assertEquals(messages[1].data, {
    kind: "event_nudge", notification_id: "u1", event_id: "e1", group_id: "g1",
    buttons: "answer_plan", user_id: "ana", subject: "Friendsgiving",
  }, "one that doesn't has no when, and its subject is the plan's name, not the push's title");
  assertEquals(messages[3].data.subject, "Friendsgiving");
});

Deno.test("a nudge that doesn't ask for an answer carries none", async () => {
  const store = new FakeStore(
    [
      nudgeRow("u1", ["pay"], { note: "Groceries" }),
      nudgeRow("u2", ["bring"], { open_count: 1, labels: ["Ice"] }),
      nudgeRow("u3", ["pay", "bring"]),
      planRow("s1", "santa_nudge"),
      planRow("p1", "poll_nudge"),
    ],
    [IPHONE_2],
  );
  const { messages } = await sent(store);
  assertEquals(messages.map((m) => [m.data.kind, m.data.buttons]), [
    ["event_nudge", undefined],
    ["event_nudge", undefined],
    ["event_nudge", undefined],
    ["santa_nudge", undefined],
    ["poll_nudge", undefined],
  ]);
});

Deno.test("no other push about a plan carries buttons", async () => {
  const store = new FakeStore(
    [
      planRow("a", "event_changed", { changed: ["time"] }),
      planRow("b", "event_cancelled"),
      planRow("c", "reminder", { lead: "day" }),
      planRow("d", "poll_new"),
      planRow("e", "poll_picked"),
      planRow("f", "santa_drawn"),
      planRow("g", "guest_answered", { answer: "going" }),
    ],
    [IPHONE_2, ANDROID_2],
  );
  const { messages } = await sent(store);
  assertEquals(messages.length, 14);
  assertEquals(messages.filter((m) => m.data.buttons !== undefined), []);
  assertEquals(
    messages.filter((m) => m.data.subject !== undefined || m.data.when !== undefined || m.data.user_id !== undefined),
    [],
  );
});

Deno.test("a 1.5 phone still gets an answer-only nudge as rsvp_nudge, with no buttons, beside a 2.0 phone that has them", async () => {
  const { messages } = await sent(new FakeStore([nudgeRow("u1", ["answer"])], [IPHONE_2, IPHONE_15]));
  assertEquals(messages.map((m) => [m.token, m.data.kind, m.data.buttons]), [
    ["token-iphone-2", "event_nudge", "answer_plan"],
    ["token-iphone-15", "rsvp_nudge", undefined],
  ]);
  assertEquals(messages[1].data, { kind: "rsvp_nudge", notification_id: "u1", event_id: "e1", group_id: "g1" });
});

Deno.test("an open headcount carries I'm in and Can't, with its id and its question; a message and a poll beside it carry none", async () => {
  const store = new FakeStore(
    [crewRow("c1", [
      { message_id: "m1", actor_name: "Priya" },
      { message_id: "m2", actor_name: "Jordan", card: "headcount" },
      { message_id: "m3", actor_name: "Jordan", card: "poll" },
    ])],
    [IPHONE_2, IPHONE_16],
  );
  store.bodies = new Map([["m1", "Lake?"], ["m2", "Tacos tonight?"], ["m3", "Which pie?"]]);
  store.cards = new Map([["m2", { id: "h2", open: true }]]);
  const { messages } = await sent(store);
  assertEquals(messages.map((m) => [m.token, m.body, m.data.buttons]), [
    ["token-iphone-2", "Priya: Lake?", undefined],
    ["token-iphone-16", "Priya: Lake?", undefined],
    ["token-iphone-2", "Jordan asked who’s free: Tacos tonight?", "answer_headcount"],
    ["token-iphone-16", "Jordan asked who’s free: Tacos tonight?", undefined],
    ["token-iphone-2", "Jordan started a poll: Which pie?", undefined],
    ["token-iphone-16", "Jordan started a poll: Which pie?", undefined],
  ]);
  assertEquals(messages[2].data, {
    kind: "crew_message", notification_id: "c1", group_id: "g1",
    buttons: "answer_headcount", user_id: "ana", subject: "Tacos tonight?", headcount_id: "h2",
  });
  assertEquals(messages[0].data, { kind: "crew_message", notification_id: "c1", group_id: "g1" });
  assertEquals(messages[3].data, { kind: "crew_message", notification_id: "c1", group_id: "g1" });
  assertEquals(store.askedForHeadcounts, [["m2"]], "only the headcount's card is asked about");
});

Deno.test("a headcount already closed, or one that can't be found, is pushed with no buttons", async () => {
  const store = new FakeStore(
    [crewRow("c1", [
      { message_id: "m1", actor_name: "Jordan", card: "headcount" },
      { message_id: "m2", actor_name: "Jordan", card: "headcount" },
    ])],
    [ANDROID_2],
  );
  store.bodies = new Map([["m1", "Tacos tonight?"], ["m2", "Lake day?"]]);
  store.cards = new Map([["m1", { id: "h1", open: false }]]);
  const { messages } = await sent(store);
  assertEquals(messages.map((m) => [m.body, m.data.buttons, m.data.headcount_id]), [
    ["Jordan asked who’s free: Tacos tonight?", undefined, undefined],
    ["Jordan asked who’s free: Lake day?", undefined, undefined],
  ]);
});

Deno.test("the buttons' setting and the headcounts are read only for a batch that may carry buttons", async () => {
  const quiet = new FakeStore(
    [
      planRow("a", "reminder", { lead: "day" }),
      crewRow("c1", [{ message_id: "m1", actor_name: "Priya" }, { message_id: "m3", actor_name: "Priya", card: "poll" }]),
    ],
    [IPHONE_2],
  );
  quiet.bodies = new Map([["m1", "Lake?"], ["m3", "Which pie?"]]);
  await sent(quiet);
  assertEquals(quiet.askedForButtonsVersion, 0);
  assertEquals(quiet.askedForHeadcounts, []);

  const plan = new FakeStore([planRow("n1", "event_new")], [IPHONE_2]);
  await sent(plan);
  assertEquals(plan.askedForButtonsVersion, 1);
  assertEquals(plan.askedForHeadcounts, [], "a plan needs no headcount");
});

Deno.test("buttons never change who gets a push: a muted group, a switch off and someone who left still get nothing", async () => {
  const muted = new FakeStore([planRow("n1", "event_new")], [IPHONE_2]);
  muted.members = [{ user_id: "ana", group_id: "g1", muted: true }];
  assertEquals((await sent(muted)).summary, { claimed: 1, sent: 0, skipped: 1, gone: 0, failed: 0 });

  const off = new FakeStore(
    [planRow("r1", "rsvp_nudge")],
    [IPHONE_2],
    [{ user_id: "ana", event_reminders: true, rsvp_nudges: false, chat_messages: true, balance_reminders: true }],
  );
  assertEquals((await sent(off)).summary, { claimed: 1, sent: 0, skipped: 1, gone: 0, failed: 0 });

  const left = new FakeStore([planRow("n1", "event_new")], [IPHONE_2]);
  left.members = [];
  assertEquals((await sent(left)).summary, { claimed: 1, sent: 0, skipped: 1, gone: 0, failed: 0 });
});

Deno.test("a push carries nothing that could answer for someone: its data is ids and words the notification already shows", async () => {
  const store = new FakeStore(
    [planRow("n1", "event_new"), crewRow("c1", [{ message_id: "m2", actor_name: "Jordan", card: "headcount" }])],
    [IPHONE_2, ANDROID_2],
  );
  store.bodies = new Map([["m2", "Tacos tonight?"]]);
  store.cards = new Map([["m2", { id: "h2", open: true }]]);
  const { messages } = await sent(store);
  const allowed = new Set([
    "kind", "notification_id", "event_id", "group_id", "buttons", "user_id", "subject", "when", "headcount_id",
  ]);
  for (const message of messages) {
    assertEquals(Object.keys(message.data).filter((key) => !allowed.has(key)), []);
    assertEquals(Object.values(message.data).filter((value) => typeof value !== "string"), []);
  }
  assertEquals(messages.length, 4);
  assertEquals(messages.map((m) => m.data.user_id), ["ana", "ana", "ana", "ana"], "and who it was sent to");
});
