// When an event is, in the words a push uses: its start on the phone's own
// clock, the way the app writes it (lib/features/event/event_when_words.dart,
// the eventDayAndTime and eventTimeOnTheHour strings):
//   "Sat, Nov 28 · 5 PM"     on the hour
//   "Sat, Nov 28 · 5:30 PM"  past the hour
//   "Sat, Nov 28"            a day with no time, the same date everywhere
// Always 12-hour en-US: the server can't see the phone's 24-hour setting.
// Intl only reads the wall clock as numbers; the names and the layout are
// written here, so the words don't change with the runtime's ICU data.

const WEEKDAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

type WallClock = { year: number; month: number; day: number; hour: number; minute: number };

/** The event's start or day as a push writes it, or null when the data has neither. */
export function eventWhen(data: Record<string, unknown>, timeZones: string[]): string | null {
  const startsAt = data["starts_at"];
  if (typeof startsAt === "string") {
    const moment = new Date(startsAt);
    if (Number.isNaN(moment.getTime())) return null;
    const clock = wallClock(moment, timeZones);
    return `${dayWords(clock.year, clock.month, clock.day)} · ${timeWords(clock.hour, clock.minute)}`;
  }
  const startsOn = data["starts_on"];
  if (typeof startsOn === "string") {
    const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(startsOn);
    if (!match) return null;
    return dayWords(Number(match[1]), Number(match[2]), Number(match[3]));
  }
  return null;
}

/** "Sat, Nov 28": the app's MMMEd in en-US. */
export function dayWords(year: number, month: number, day: number): string {
  const weekday = new Date(Date.UTC(year, month - 1, day)).getUTCDay();
  return `${WEEKDAYS[weekday]}, ${MONTHS[month - 1]} ${day}`;
}

/** "5 PM" on the hour, "5:30 PM" past it, "12 AM" at midnight. */
export function timeWords(hour: number, minute: number): string {
  const period = hour < 12 ? "AM" : "PM";
  const h = hour % 12 === 0 ? 12 : hour % 12;
  return minute === 0 ? `${h} ${period}` : `${h}:${String(minute).padStart(2, "0")} ${period}`;
}

/** The moment on the clock in the first of [timeZones] this runtime knows, else UTC. */
export function wallClock(moment: Date, timeZones: string[]): WallClock {
  for (const zone of [...timeZones, "UTC"]) {
    const format = formatterFor(zone);
    if (!format) continue;
    const parts: Record<string, number> = {};
    for (const part of format.formatToParts(moment)) {
      if (part.type !== "literal") parts[part.type] = Number(part.value);
    }
    return {
      year: parts.year,
      month: parts.month,
      day: parts.day,
      hour: parts.hour % 24,
      minute: parts.minute,
    };
  }
  throw new Error("unreachable: UTC is always known");
}

function formatterFor(zone: string): Intl.DateTimeFormat | null {
  try {
    return new Intl.DateTimeFormat("en-US", {
      timeZone: zone,
      year: "numeric",
      month: "numeric",
      day: "numeric",
      hour: "numeric",
      minute: "numeric",
      hourCycle: "h23",
    });
  } catch {
    return null;
  }
}
