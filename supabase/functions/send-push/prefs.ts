// Whether a person's notification settings let a push through. All on
// until Settings (Sprint 11), and for anyone with no settings row.
//   rsvp_nudges      gates rsvp_nudge, santa_nudge and poll_nudge
//   event_reminders  gates reminder
//   chat_messages    gates chat_message (Sprint 9), and chat_reaction and
//                    chat_mention (chat-1); and the crew chat's
//                    crew_message (chat-2). A mention gets past a muted
//                    chat, and from notify-1 past this switch too;
//                    and photo_ask, the event chat's ask (photos-2)
//   event_nudge      (nudges-1) follows rsvp_nudges, unless it asks only
//                    for a payment: then balance_reminders
//   balance_reminders  gates balance_nudge (Sprint 10) and balance_paid,
//                    "paid you back" (Sprint 11), and pass_split, your
//                    share of the Rounds+ pass (plus-3). A new cost
//                    (expense_new) always goes, as a new event does.
// Every other kind goes out. The bell's row is written either way.
// A row on the always list (notify-1, always.ts) isn't asked: a mention
// goes out with chat_messages off. allowsPush still says what the switch
// alone would do.

import { asksOnlyPay } from "./nudge_words.ts";
import type { Notification, Prefs } from "./types.ts";

export function allowsPush(kind: string, prefs: Prefs | undefined, row?: Notification): boolean {
  switch (kind) {
    case "event_nudge":
      return row !== undefined && asksOnlyPay(row)
        ? prefs?.balance_reminders ?? true
        : prefs?.rsvp_nudges ?? true;
    case "reminder":
      return prefs?.event_reminders ?? true;
    case "rsvp_nudge":
    case "santa_nudge":
    case "poll_nudge":
      return prefs?.rsvp_nudges ?? true;
    case "chat_message":
    case "crew_message":
    case "chat_reaction":
    case "chat_mention":
    case "photo_ask":
      return prefs?.chat_messages ?? true;
    case "balance_nudge":
    case "balance_paid":
    case "pass_split":
      return prefs?.balance_reminders ?? true;
    default:
      return true;
  }
}
