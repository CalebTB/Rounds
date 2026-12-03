import { assert, assertEquals, assertStringIncludes } from "jsr:@std/assert@1";
import type { Feed, FeedEvent } from "./feed_store.ts";
import { buildCalendar, escapeText, foldLine, utcStamp } from "./ics_text.ts";

const NOW = new Date("2026-12-02T10:00:00Z");

const EVENT: FeedEvent = {
  id: "11111111-1111-1111-1111-111111111111",
  title: "Dinner",
  note: null,
  place_name: null,
  address: null,
  starts_at: "2026-12-24T18:30:00+00:00",
  starts_on: null,
  ends_at: "2026-12-24T20:30:00+00:00",
  time_zone: "Europe/London",
  updated_at: "2026-12-01T09:15:30.123456+00:00",
};

function feed(overrides: Partial<Feed> = {}): Feed {
  return { display_name: "Caleb", events: [], birthdays: [], ...overrides };
}

/** The unfolded content lines, for checking one property at a time. */
function lines(calendar: string): string[] {
  return calendar.replace(/\r\n /g, "").split("\r\n");
}

Deno.test("text values escape backslash, semicolon, comma and newline", () => {
  assertEquals(escapeText("a\\b;c,d\ne\r\nf\rg"), "a\\\\b\\;c\\,d\\ne\\nf\\ng");
  assertEquals(escapeText("tab\tkept, bell\u0007 dropped"), "tab\tkept\\, bell dropped");
});

Deno.test("a short line is left alone", () => {
  assertEquals(foldLine("SUMMARY:Dinner"), "SUMMARY:Dinner");
  assertEquals(foldLine("x".repeat(75)), "x".repeat(75));
});

Deno.test("a long line folds at 75 octets, continuations start with a space", () => {
  const folded = foldLine("x".repeat(160));
  const parts = folded.split("\r\n");
  assertEquals(parts.map((part) => part.length), [75, 75, 12]);
  assert(parts.slice(1).every((part) => part.startsWith(" ")));
  assertEquals(folded.replace(/\r\n /g, ""), "x".repeat(160));
});

Deno.test("folding never splits a multi-byte character", () => {
  // 74 octets, then é (2 octets) would make 76: it moves whole to the next line.
  const line = "SUMMARY:" + "a".repeat(66) + "é!";
  const parts = foldLine(line).split("\r\n");
  assertEquals(parts, ["SUMMARY:" + "a".repeat(66), " é!"]);

  const emoji = "SUMMARY:" + "🎄é’".repeat(40);
  const encoder = new TextEncoder();
  const folded = foldLine(emoji);
  for (const part of folded.split("\r\n")) assert(encoder.encode(part).length <= 75, part);
  assertEquals(folded.replace(/\r\n /g, ""), emoji);
});

Deno.test("an empty feed is a valid calendar with no events", () => {
  const calendar = buildCalendar(feed(), NOW);
  assertEquals(calendar, [
    "BEGIN:VCALENDAR",
    "VERSION:2.0",
    "PRODID:-//Rounds//Calendar feed//EN",
    "CALSCALE:GREGORIAN",
    "METHOD:PUBLISH",
    "X-WR-CALNAME:Rounds",
    "REFRESH-INTERVAL;VALUE=DURATION:PT1H",
    "X-PUBLISHED-TTL:PT1H",
    "END:VCALENDAR",
    "",
  ].join("\r\n"));
});

Deno.test("every line ends in CRLF, with no bare newline", () => {
  const calendar = buildCalendar(feed({ events: [{ ...EVENT, note: "line one\nline two" }] }), NOW);
  assert(calendar.endsWith("\r\n"));
  assertEquals(calendar.replace(/\r\n/g, "").includes("\n"), false);
});

Deno.test("a timed event starts in UTC and runs two hours", () => {
  const out = lines(buildCalendar(feed({ events: [{ ...EVENT, starts_at: "2026-12-24T19:30:00+01:00" }] }), NOW));
  assertEquals(out.slice(out.indexOf("BEGIN:VEVENT"), out.indexOf("END:VEVENT") + 1), [
    "BEGIN:VEVENT",
    "UID:11111111-1111-1111-1111-111111111111@rounds",
    "DTSTAMP:20261201T091530Z",
    "LAST-MODIFIED:20261201T091530Z",
    "DTSTART:20261224T183000Z",
    "DTEND:20261224T203000Z",
    "SUMMARY:Dinner",
    "END:VEVENT",
  ]);
});

Deno.test("an all-day event is a date, ending the next day", () => {
  const out = lines(buildCalendar(feed({ events: [{ ...EVENT, starts_at: null, starts_on: "2026-12-31" }] }), NOW));
  assert(out.includes("DTSTART;VALUE=DATE:20261231"));
  assert(out.includes("DTEND;VALUE=DATE:20270101"));
  assertEquals(out.some((line) => line.startsWith("DTSTART:")), false);
});

Deno.test("an event with no start is left out", () => {
  const out = lines(buildCalendar(feed({ events: [{ ...EVENT, starts_at: null, starts_on: null }] }), NOW));
  assertEquals(out.includes("BEGIN:VEVENT"), false);
});

Deno.test("place, address and note are escaped, and only there when set", () => {
  const out = lines(buildCalendar(
    feed({ events: [{ ...EVENT, title: "Tacos; then bowling", place_name: "Joe's", address: "1 Main St, Leeds", note: "Bring cash\nand a coat" }] }),
    NOW,
  ));
  assert(out.includes("SUMMARY:Tacos\\; then bowling"));
  assert(out.includes("LOCATION:Joe's\\, 1 Main St\\, Leeds"));
  assert(out.includes("DESCRIPTION:Bring cash\\nand a coat"));

  const placeOnly = lines(buildCalendar(feed({ events: [{ ...EVENT, place_name: "Joe's" }] }), NOW));
  assert(placeOnly.includes("LOCATION:Joe's"));
  assertEquals(placeOnly.some((line) => line.startsWith("DESCRIPTION")), false);
});

Deno.test("a birthday is a yearly all-day event, with no birth year", () => {
  const out = lines(buildCalendar(
    feed({ birthdays: [{ person_id: "p1", display_name: "Priya", birth_month: 12, birth_day: 31 }] }),
    NOW,
  ));
  assertEquals(out.slice(out.indexOf("BEGIN:VEVENT"), out.indexOf("END:VEVENT") + 1), [
    "BEGIN:VEVENT",
    "UID:birthday-p1@rounds",
    "DTSTAMP:20261202T100000Z",
    "DTSTART;VALUE=DATE:20001231",
    "DTEND;VALUE=DATE:20010101",
    "RRULE:FREQ=YEARLY",
    "SUMMARY:Priya’s birthday",
    "TRANSP:TRANSPARENT",
    "END:VEVENT",
  ]);
});

Deno.test("a Feb 29 birthday lands on the last day of February", () => {
  const out = lines(buildCalendar(
    feed({ birthdays: [{ person_id: "p2", display_name: "Sam", birth_month: 2, birth_day: 29 }] }),
    NOW,
  ));
  assert(out.includes("DTSTART;VALUE=DATE:20000229"));
  assert(out.includes("DTEND;VALUE=DATE:20000301"));
  assert(out.includes("RRULE:FREQ=YEARLY;BYMONTH=2;BYMONTHDAY=-1"));
});

Deno.test("a birthday on a day that doesn't exist is left out", () => {
  const calendar = buildCalendar(
    feed({ birthdays: [{ person_id: "p3", display_name: "Ana", birth_month: 4, birth_day: 31 }] }),
    NOW,
  );
  assertEquals(calendar.includes("BEGIN:VEVENT"), false);
});

Deno.test("a name with a comma is escaped in the birthday title", () => {
  const calendar = buildCalendar(
    feed({ birthdays: [{ person_id: "p4", display_name: "Jo, Jr", birth_month: 6, birth_day: 1 }] }),
    NOW,
  );
  assertStringIncludes(calendar, "SUMMARY:Jo\\, Jr’s birthday");
});

Deno.test("UTC stamps drop the separators and fractions", () => {
  assertEquals(utcStamp("2026-12-01T09:15:30.123456+00:00"), "20261201T091530Z");
  assertEquals(utcStamp("2026-06-01T01:00:00-07:00"), "20260601T080000Z");
});
