import { assertEquals } from "jsr:@std/assert@1";
import { buttonsOf, drawsButtons, type Headcount, headcountMessageId, mayHaveButtons } from "./buttons.ts";
import type { Device, Notification } from "./types.ts";

const NONE = new Map<string, Headcount>();
const ZONE = "America/Chicago";

function push(kind: string, data: Record<string, unknown> = {}, eventId: string | null = "e1"): Notification {
  return { id: "n1", user_id: "ana", kind, event_id: eventId, data: { title: "Game night", ...data } };
}

function card(data: Record<string, unknown> = {}): Notification {
  return push("crew_message", { title: undefined, card: "headcount", message_id: "m1", message: "Tacos tonight?", ...data }, null);
}

function phone(platform: string, version: string | null): Device {
  return { token: "t", user_id: "ana", platform, time_zone: ZONE, app_version: version };
}

Deno.test("a new plan and a nudge to answer take answer_plan, named by the plan", () => {
  const plan = { buttons: "answer_plan", user_id: "ana", subject: "Game night" };
  assertEquals(buttonsOf(push("event_new"), NONE, ZONE), plan);
  assertEquals(buttonsOf(push("rsvp_nudge"), NONE, ZONE), plan);
  assertEquals(buttonsOf(push("event_nudge", { asks: ["answer"] }), NONE, ZONE), plan);
  assertEquals(buttonsOf(push("event_nudge", { asks: ["answer", "pay"] }), NONE, ZONE), plan);
});

Deno.test("a plan's time is written for the phone it goes to; a day with no time is the same everywhere", () => {
  const timed = push("event_new", { starts_at: "2026-11-29T02:00:00Z", time_zone: "America/Chicago" });
  assertEquals(buttonsOf(timed, NONE, "America/Chicago")?.when, "Sat, Nov 28 · 8 PM");
  assertEquals(buttonsOf(timed, NONE, "America/Los_Angeles")?.when, "Sat, Nov 28 · 6 PM");
  assertEquals(buttonsOf(push("event_new", { starts_on: "2026-12-12" }), NONE, ZONE)?.when, "Sat, Dec 12");
});

Deno.test("a nudge that asks for no answer, or whose asks can't be read, takes none", () => {
  assertEquals(buttonsOf(push("event_nudge", { asks: ["pay"] }), NONE, ZONE), null);
  assertEquals(buttonsOf(push("event_nudge", { asks: ["bring"] }), NONE, ZONE), null);
  assertEquals(buttonsOf(push("event_nudge", { asks: ["answer", "dance"] }), NONE, ZONE), null);
  assertEquals(buttonsOf(push("event_nudge", {}), NONE, ZONE), null);
});

Deno.test("a plan's push that names no event or no plan takes none", () => {
  assertEquals(buttonsOf(push("event_new", {}, null), NONE, ZONE), null);
  assertEquals(buttonsOf(push("event_new", { title: "  " }), NONE, ZONE), null);
  assertEquals(buttonsOf(push("event_new", { title: 7 }), NONE, ZONE), null);
});

Deno.test("every other kind takes none", () => {
  for (const kind of [
    "event_changed", "event_cancelled", "santa_nudge", "santa_drawn", "reminder", "poll_new", "poll_nudge",
    "poll_picked", "birthday", "chat_message", "expense_new", "balance_paid", "balance_nudge", "slot_removed",
    "guest_answered", "chat_reaction", "chat_mention", "birthday_heads_up", "birthday_last_call", "birthday_card",
    "birthday_today", "photo_ask", "something_new",
  ]) {
    assertEquals(buttonsOf(push(kind, { asks: ["answer"] }), NONE, ZONE), null, kind);
  }
});

Deno.test("an open headcount takes answer_headcount, named by its question and its id", () => {
  const open = new Map([["m1", { id: "h1", open: true }]]);
  assertEquals(buttonsOf(card(), open, ZONE), {
    buttons: "answer_headcount", user_id: "ana", subject: "Tacos tonight?", headcount_id: "h1",
  });
});

Deno.test("a headcount that is closed, unknown or has no question takes none; nor does a message or a poll", () => {
  const open = new Map([["m1", { id: "h1", open: true }]]);
  assertEquals(buttonsOf(card(), new Map([["m1", { id: "h1", open: false }]]), ZONE), null);
  assertEquals(buttonsOf(card(), NONE, ZONE), null);
  assertEquals(buttonsOf(card({ message: "" }), open, ZONE), null);
  assertEquals(buttonsOf(card({ card: "poll" }), open, ZONE), null);
  assertEquals(buttonsOf(card({ card: undefined }), open, ZONE), null);
  assertEquals(buttonsOf(card({ message_id: 5 }), open, ZONE), null);
});

Deno.test("a headcount card is known by its kind, its card and its message", () => {
  assertEquals(headcountMessageId(card()), "m1");
  assertEquals(headcountMessageId(card({ card: "poll" })), null);
  assertEquals(headcountMessageId({ ...card(), kind: "chat_message" }), null);
});

Deno.test("only an iPhone or an Android phone at or above the minimum draws buttons, and only when there is one", () => {
  assertEquals(drawsButtons(phone("ios", "2.0.0"), "2.0.0"), true);
  assertEquals(drawsButtons(phone("android", "2.4.1"), "2.0.0"), true);
  assertEquals(drawsButtons(phone("ios", "1.6.0"), "2.0.0"), false);
  assertEquals(drawsButtons(phone("ios", "1.99.99"), "2.0.0"), false);
  assertEquals(drawsButtons(phone("ios", null), "2.0.0"), false);
  assertEquals(drawsButtons(phone("ios", "two"), "2.0.0"), false);
  assertEquals(drawsButtons(phone("web", "2.0.0"), "2.0.0"), false);
  assertEquals(drawsButtons(phone("ios", "2.0.0"), null), false, "no minimum: nobody");
  assertEquals(drawsButtons(phone("ios", "2.0.0"), "soon"), false, "a minimum that can't be read: nobody");
});

Deno.test("the rows that may carry buttons: a new plan, a nudge to answer, a crew row with a headcount to push", () => {
  assertEquals(mayHaveButtons(push("event_new")), true);
  assertEquals(mayHaveButtons(push("rsvp_nudge")), true);
  assertEquals(mayHaveButtons(push("event_nudge")), true);
  assertEquals(mayHaveButtons(push("reminder")), false);
  const crew = (sending: unknown[]) => push("crew_message", { sending }, null);
  assertEquals(mayHaveButtons(crew([{ message_id: "m1", actor_name: "Priya", card: "headcount" }])), true);
  assertEquals(mayHaveButtons(crew([{ message_id: "m1", actor_name: "Priya" }])), false);
  assertEquals(mayHaveButtons(crew([{ message_id: "m1", actor_name: "Priya", card: "poll" }])), false);
});
