// Whether a person's notification settings let a push through. All on
// until Settings (Sprint 11), and for anyone with no settings row.
//   rsvp_nudges      gates rsvp_nudge, santa_nudge and poll_nudge
//   event_reminders  gates reminder
// Every other kind goes out. The bell's row is written either way.

import type { Prefs } from "./types.ts";

export function allowsPush(kind: string, prefs: Prefs | undefined): boolean {
  switch (kind) {
    case "reminder":
      return prefs?.event_reminders ?? true;
    case "rsvp_nudge":
    case "santa_nudge":
    case "poll_nudge":
      return prefs?.rsvp_nudges ?? true;
    default:
      return true;
  }
}
