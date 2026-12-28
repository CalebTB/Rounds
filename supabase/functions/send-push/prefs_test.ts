import { assertEquals } from "jsr:@std/assert@1";
import { allowsPush } from "./prefs.ts";
import type { Prefs } from "./types.ts";

const ALL_ON: Prefs = {
  user_id: "u1",
  event_reminders: true,
  rsvp_nudges: true,
  chat_messages: true,
  balance_reminders: true,
};

Deno.test("everything goes out with every switch on, or with no settings row", () => {
  for (const kind of [
    "event_new", "event_changed", "event_cancelled", "rsvp_nudge", "santa_nudge", "santa_drawn", "reminder",
    "poll_new", "poll_nudge", "poll_picked", "birthday", "chat_message",
    "expense_new", "balance_paid", "balance_nudge", "slot_removed", "chat_reaction", "chat_mention",
    "photo_ask",
  ]) {
    assertEquals(allowsPush(kind, ALL_ON), true, kind);
    assertEquals(allowsPush(kind, undefined), true, kind);
  }
});

Deno.test("event reminders off stops reminders only", () => {
  const prefs = { ...ALL_ON, event_reminders: false };
  assertEquals(allowsPush("reminder", prefs), false);
  assertEquals(allowsPush("rsvp_nudge", prefs), true);
  assertEquals(allowsPush("event_new", prefs), true);
});

Deno.test("RSVP nudges off stops the three nudges only", () => {
  const prefs = { ...ALL_ON, rsvp_nudges: false };
  assertEquals(allowsPush("rsvp_nudge", prefs), false);
  assertEquals(allowsPush("santa_nudge", prefs), false);
  assertEquals(allowsPush("poll_nudge", prefs), false);
  assertEquals(allowsPush("reminder", prefs), true);
  assertEquals(allowsPush("santa_drawn", prefs), true);
  assertEquals(allowsPush("poll_new", prefs), true);
  assertEquals(allowsPush("poll_picked", prefs), true);
});

Deno.test("chat messages off stops the chat push only", () => {
  const prefs = { ...ALL_ON, chat_messages: false };
  assertEquals(allowsPush("chat_message", prefs), false);
  assertEquals(allowsPush("chat_reaction", prefs), false);
  assertEquals(allowsPush("chat_mention", prefs), false);
  assertEquals(allowsPush("photo_ask", prefs), false, "photos-2: it lands in the chat");
  assertEquals(allowsPush("event_new", prefs), true);
  assertEquals(allowsPush("reminder", prefs), true);
  assertEquals(allowsPush("rsvp_nudge", prefs), true);
});

Deno.test("the other switches leave the chat push alone", () => {
  assertEquals(allowsPush("chat_message", { ...ALL_ON, event_reminders: false, rsvp_nudges: false }), true);
});

Deno.test("balance reminders off stops the nudge and paid you back, not a new cost", () => {
  const prefs = { ...ALL_ON, balance_reminders: false };
  assertEquals(allowsPush("balance_nudge", prefs), false);
  assertEquals(allowsPush("balance_paid", prefs), false);
  assertEquals(allowsPush("pass_split", prefs), false, "your share of the Rounds+ pass (plus-3)");
  assertEquals(allowsPush("expense_new", prefs), true);
  assertEquals(allowsPush("rsvp_nudge", prefs), true);
  assertEquals(allowsPush("chat_message", prefs), true);
});

Deno.test("the other switches leave the money pushes alone", () => {
  const prefs = { ...ALL_ON, event_reminders: false, rsvp_nudges: false, chat_messages: false };
  assertEquals(allowsPush("balance_nudge", prefs), true);
  assertEquals(allowsPush("expense_new", prefs), true);
  assertEquals(allowsPush("balance_paid", prefs), true);
});

Deno.test("a thing taken off the bring list always goes, as a cancel does (Sprint 12)", () => {
  const allOff = {
    ...ALL_ON,
    event_reminders: false,
    rsvp_nudges: false,
    chat_messages: false,
    balance_reminders: false,
  };
  assertEquals(allowsPush("slot_removed", allOff), true);
});
