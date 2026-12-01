import { assertEquals } from "jsr:@std/assert@1";
import pushWords from "./push_words.json" with { type: "json" };
import type { Notification } from "./types.ts";
import { fill, wordsFor, wordsKey } from "./words.ts";

const EVENT = {
  title: "Holiday party",
  actor_name: "Marcus",
  starts_at: "2026-11-29T02:00:00Z",
  time_zone: "America/Chicago",
};

function row(kind: string, extra: Record<string, unknown> = {}): Notification {
  return { id: "n1", user_id: "u1", kind, event_id: "e1", data: { ...EVENT, ...extra } };
}

const EASTERN = "America/New_York";

Deno.test("Done when: the reminder for an 8 PM Central event reads 9 PM on an Eastern phone", () => {
  assertEquals(wordsFor(row("reminder", { lead: "day" }), EASTERN), {
    title: "Holiday party",
    body: "It’s tomorrow. Sat, Nov 28 · 9 PM.",
  });
});

Deno.test("every kind reads in the house voice", () => {
  const body = (r: Notification) => wordsFor(r, EASTERN)?.body;
  assertEquals(body(row("event_new")), "Marcus invited you. Sat, Nov 28 · 9 PM.");
  assertEquals(body(row("event_changed", { changed: ["time"] })), "Marcus moved it to Sat, Nov 28 · 9 PM.");
  assertEquals(body(row("event_changed", { changed: ["place"] })), "Marcus changed the place. Sat, Nov 28 · 9 PM.");
  assertEquals(
    body(row("event_changed", { changed: ["time", "place"] })),
    "Marcus moved it to Sat, Nov 28 · 9 PM and changed the place.",
  );
  assertEquals(body(row("event_cancelled")), "Marcus cancelled it.");
  assertEquals(body(row("rsvp_nudge")), "Marcus nudged you to reply. Sat, Nov 28 · 9 PM.");
  assertEquals(body(row("santa_nudge")), "Marcus nudged you about Secret Santa. Are you in?");
  assertEquals(body(row("santa_drawn")), "Names are drawn for Secret Santa. See who you got.");
  assertEquals(body(row("reminder", { lead: "week" })), "A week to go. Sat, Nov 28 · 9 PM.");
  assertEquals(body(row("reminder", { lead: "hours" })), "Starts in 2 hours. Sat, Nov 28 · 9 PM.");
});

Deno.test("a day with no time reads its day alone", () => {
  const dayOnly = row("reminder", { lead: "week", starts_at: undefined, starts_on: "2026-12-12" });
  assertEquals(wordsFor(dayOnly, EASTERN)?.body, "A week to go. Sat, Dec 12.");
});

Deno.test("the title is the event's title", () => {
  assertEquals(wordsFor(row("event_cancelled"), EASTERN)?.title, "Holiday party");
});

Deno.test("kinds and details this build doesn't know have no words", () => {
  assertEquals(wordsKey(row("poll_opened")), null);
  assertEquals(wordsKey(row("event_changed", { changed: [] })), null);
  assertEquals(wordsKey(row("reminder", { lead: "month" })), null);
  assertEquals(wordsFor(row("poll_opened"), EASTERN), null);
});

Deno.test("a row missing a word it needs isn't written", () => {
  assertEquals(wordsFor(row("event_new", { actor_name: undefined }), EASTERN), null);
  assertEquals(wordsFor(row("reminder", { lead: "day", title: "" }), EASTERN), null);
});

Deno.test("every key a row can need is in push_words.json", () => {
  const keys = [
    "pushEventNew", "pushEventChangedTime", "pushEventChangedPlace", "pushEventChangedTimeAndPlace",
    "pushEventCancelled", "pushRsvpNudge", "pushSantaNudge", "pushSantaDrawn",
    "pushReminderWeek", "pushReminderDay", "pushReminderHours",
  ];
  const words: Record<string, string> = pushWords.words;
  for (const key of keys) {
    assertEquals(typeof words[`${key}Title`], "string", `${key}Title`);
    assertEquals(typeof words[`${key}Body`], "string", `${key}Body`);
  }
});

Deno.test("fill puts each value in its place, and refuses a missing one", () => {
  assertEquals(fill("{name} moved {title}.", { name: "Jordan", title: "Game night" }), "Jordan moved Game night.");
  assertEquals(fill("{name} moved it.", { name: null }), null);
  assertEquals(fill(undefined, {}), null);
  assertEquals(fill("No placeholders.", {}), "No placeholders.");
});
