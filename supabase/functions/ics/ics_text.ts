// The feed as RFC 5545 text. Pure: no clock, no network.
// Times go out in UTC, so the calendar needs no VTIMEZONE. Never a birth year.

import type { Feed, FeedBirthday, FeedEvent } from "./feed_store.ts";

const CRLF = "\r\n";
/** Rounds has no end time: a timed event shows as two hours long. */
const TIMED_EVENT_MS = 2 * 60 * 60 * 1000;
/** A leap year, so a Feb 29 birthday has a real first date. */
const BIRTHDAY_START_YEAR = 2000;

/** A TEXT value: backslash, semicolon, comma and newline escaped; other control characters dropped. */
export function escapeText(value: string): string {
  return value
    .replace(/\\/g, "\\\\")
    .replace(/;/g, "\\;")
    .replace(/,/g, "\\,")
    .replace(/\r\n|\r|\n/g, "\\n")
    .replace(/[\u0000-\u0008\u000B-\u001F\u007F]/g, "");
}

/** One content line folded at 75 octets, never inside a UTF-8 character. Lines joined by CRLF. */
export function foldLine(line: string): string {
  const parts: string[] = [];
  let current = "";
  let octets = 0;
  for (const char of line) {
    const size = utf8Size(char.codePointAt(0)!);
    if (octets + size > 75) {
      parts.push(current);
      // A continuation line starts with one space, which counts.
      current = " ";
      octets = 1;
    }
    current += char;
    octets += size;
  }
  parts.push(current);
  return parts.join(CRLF);
}

function utf8Size(codePoint: number): number {
  if (codePoint < 0x80) return 1;
  if (codePoint < 0x800) return 2;
  if (codePoint < 0x10000) return 3;
  return 4;
}

/** 2026-12-02T18:30:00Z (or any ISO time) as 20261202T183000Z. */
export function utcStamp(iso: string): string {
  return new Date(iso).toISOString().replace(/[-:]/g, "").replace(/\.\d{3}/, "");
}

/** A UTC midnight date as YYYYMMDD. */
function dateValue(date: Date): string {
  return date.toISOString().slice(0, 10).replace(/-/g, "");
}

function addDays(date: Date, days: number): Date {
  return new Date(date.getTime() + days * 24 * 60 * 60 * 1000);
}

function eventLines(event: FeedEvent): string[] | null {
  let when: string[];
  if (event.starts_at) {
    const start = new Date(event.starts_at);
    when = [
      `DTSTART:${utcStamp(start.toISOString())}`,
      `DTEND:${utcStamp(new Date(start.getTime() + TIMED_EVENT_MS).toISOString())}`,
    ];
  } else if (event.starts_on && /^\d{4}-\d{2}-\d{2}$/.test(event.starts_on)) {
    const day = new Date(`${event.starts_on}T00:00:00Z`);
    when = [`DTSTART;VALUE=DATE:${dateValue(day)}`, `DTEND;VALUE=DATE:${dateValue(addDays(day, 1))}`];
  } else {
    return null;
  }
  const lines = [
    "BEGIN:VEVENT",
    `UID:${event.id}@rounds`,
    `DTSTAMP:${utcStamp(event.updated_at)}`,
    `LAST-MODIFIED:${utcStamp(event.updated_at)}`,
    ...when,
    `SUMMARY:${escapeText(event.title)}`,
  ];
  const location = [event.place_name, event.address].filter((part) => part && part.trim()).join(", ");
  if (location) lines.push(`LOCATION:${escapeText(location)}`);
  if (event.note && event.note.trim()) lines.push(`DESCRIPTION:${escapeText(event.note)}`);
  lines.push("END:VEVENT");
  return lines;
}

function birthdayLines(birthday: FeedBirthday, stamp: string): string[] | null {
  const day = new Date(Date.UTC(BIRTHDAY_START_YEAR, birthday.birth_month - 1, birthday.birth_day));
  // A day that doesn't exist (Apr 31) would roll over: leave it out.
  if (day.getUTCMonth() !== birthday.birth_month - 1 || day.getUTCDate() !== birthday.birth_day) return null;
  const leapDay = birthday.birth_month === 2 && birthday.birth_day === 29;
  return [
    "BEGIN:VEVENT",
    `UID:birthday-${birthday.person_id}@rounds`,
    `DTSTAMP:${stamp}`,
    `DTSTART;VALUE=DATE:${dateValue(day)}`,
    `DTEND;VALUE=DATE:${dateValue(addDays(day, 1))}`,
    // Feb 29 lands on the last day of February, so Feb 28 in other years.
    leapDay ? "RRULE:FREQ=YEARLY;BYMONTH=2;BYMONTHDAY=-1" : "RRULE:FREQ=YEARLY",
    `SUMMARY:${escapeText(`${birthday.display_name}’s birthday`)}`,
    "TRANSP:TRANSPARENT",
    "END:VEVENT",
  ];
}

/** The whole calendar. `now` stamps the birthdays, which have no updated_at. */
export function buildCalendar(feed: Feed, now: Date): string {
  const stamp = utcStamp(now.toISOString());
  const lines = [
    "BEGIN:VCALENDAR",
    "VERSION:2.0",
    "PRODID:-//Rounds//Calendar feed//EN",
    "CALSCALE:GREGORIAN",
    "METHOD:PUBLISH",
    "X-WR-CALNAME:Rounds",
    "REFRESH-INTERVAL;VALUE=DURATION:PT1H",
    "X-PUBLISHED-TTL:PT1H",
  ];
  for (const event of feed.events ?? []) lines.push(...(eventLines(event) ?? []));
  for (const birthday of feed.birthdays ?? []) lines.push(...(birthdayLines(birthday, stamp) ?? []));
  lines.push("END:VCALENDAR");
  return lines.map(foldLine).join(CRLF) + CRLF;
}
