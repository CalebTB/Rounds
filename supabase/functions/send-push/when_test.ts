import { assertEquals } from "jsr:@std/assert@1";
import { dayWords, eventWhen, timeWords } from "./when.ts";

// 8 PM Central on Saturday, Nov 28, 2026 is 02:00 UTC on the 29th.
const eightCentral = { starts_at: "2026-11-29T02:00:00Z", time_zone: "America/Chicago" };

Deno.test("Done when: a phone set to Eastern reads an 8 PM Central event as 9 PM", () => {
  assertEquals(eventWhen(eightCentral, ["America/New_York"]), "Sat, Nov 28 · 9 PM");
});

Deno.test("a phone in the event's own zone reads it as made", () => {
  assertEquals(eventWhen(eightCentral, ["America/Chicago"]), "Sat, Nov 28 · 8 PM");
});

Deno.test("the day follows the phone's date across midnight", () => {
  assertEquals(eventWhen(eightCentral, ["Europe/London"]), "Sun, Nov 29 · 2 AM");
  assertEquals(eventWhen(eightCentral, ["America/Los_Angeles"]), "Sat, Nov 28 · 6 PM");
});

Deno.test("past the hour shows the minutes", () => {
  assertEquals(
    eventWhen({ starts_at: "2026-11-28T23:30:00Z" }, ["America/New_York"]),
    "Sat, Nov 28 · 6:30 PM",
  );
  assertEquals(
    eventWhen({ starts_at: "2026-11-28T23:05:00Z" }, ["America/New_York"]),
    "Sat, Nov 28 · 6:05 PM",
  );
});

Deno.test("a day with no time is the same date everywhere", () => {
  const data = { starts_on: "2026-12-12", time_zone: "America/Chicago" };
  assertEquals(eventWhen(data, ["Pacific/Auckland"]), "Sat, Dec 12");
  assertEquals(eventWhen(data, ["America/New_York"]), "Sat, Dec 12");
});

Deno.test("a zone the runtime doesn't know falls back to the next, then UTC", () => {
  assertEquals(eventWhen(eightCentral, ["Not/AZone", "America/Chicago"]), "Sat, Nov 28 · 8 PM");
  assertEquals(eventWhen(eightCentral, ["Not/AZone"]), "Sun, Nov 29 · 2 AM");
});

Deno.test("no start, or one that can't be read, gives null", () => {
  assertEquals(eventWhen({}, ["UTC"]), null);
  assertEquals(eventWhen({ starts_at: "soon" }, ["UTC"]), null);
  assertEquals(eventWhen({ starts_on: "12/12/2026" }, ["UTC"]), null);
});

Deno.test("12-hour times: midnight, noon and the hours either side", () => {
  assertEquals(timeWords(0, 0), "12 AM");
  assertEquals(timeWords(0, 15), "12:15 AM");
  assertEquals(timeWords(11, 59), "11:59 AM");
  assertEquals(timeWords(12, 0), "12 PM");
  assertEquals(timeWords(13, 0), "1 PM");
  assertEquals(timeWords(23, 45), "11:45 PM");
});

Deno.test("days read like the app's MMMEd", () => {
  assertEquals(dayWords(2026, 11, 28), "Sat, Nov 28");
  assertEquals(dayWords(2030, 6, 20), "Thu, Jun 20");
  assertEquals(dayWords(2027, 1, 1), "Fri, Jan 1");
});
