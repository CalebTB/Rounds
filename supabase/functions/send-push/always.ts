// The always list (notify-1): the pushes that get past every Rounds mute and
// switch. send-push checks a row against it after the person is known to
// still reach the row (still in the group or the one-off, still in the
// plan's circle) and before the mutes and switches:
//
//   chat_mention     a mention, in an event chat or the crew chat: past the
//                    group's mute, the one-off's (its host's or a claimed
//                    guest's) and the Chat messages switch. The chat's own
//                    mute never held it back (chat-1).
//   event_changed    a new time or place, and a cancel, for a plan the
//   event_cancelled  person said Going or Maybe to at the moment it is sent
//                    (Answer, from rsvps): past the group's mute and the
//                    one-off's. Can't, or no answer, keeps the usual rule.
//                    A cancelled date poll goes to its voters, who have no
//                    answer yet, so it never is on the list.
//   birthday_card    the birthday person's card (bday-1): past the group's
//                    mute. Only the birthday person ever gets one, once.
//
// What the list doesn't get past: the phone's own settings and Focus,
// blocking (a blocked sender's mention is never written), leaving the group
// or the circle, and the crew chat's app version gate (versions.ts). How
// often a mention may break through is the database's, in notify_people:
// it writes a mention born pushed when the same sender mentioned the same
// person in the same chat in the last mention_breakthrough_minutes and it
// would only reach them through this list.
//
// Each later always item (a carpool driver dropping out, Sprint 24) is one
// entry in ALWAYS.

import type { Answer } from "./store.ts";
import type { Notification } from "./types.ts";

type Rule = (row: Notification, answers: Answer[]) => boolean;

/** The answers that count as coming (Caleb's plan, Decided 3): Maybe too. */
const COMING = new Set(["going", "maybe"]);

const comingToIt: Rule = (row, answers) =>
  row.event_id !== null &&
  answers.some((a) => a.event_id === row.event_id && a.user_id === row.user_id && COMING.has(a.response));

const ALWAYS = new Map<string, Rule>([
  ["chat_mention", () => true],
  ["birthday_card", () => true],
  ["event_changed", comingToIt],
  ["event_cancelled", comingToIt],
]);

/** Whether [row] gets past every mute and switch, given the people's [answers]. */
export function isAlways(row: Notification, answers: Answer[]): boolean {
  const rule = ALWAYS.get(row.kind);
  return rule !== undefined && rule(row, answers);
}

/** Whether [row] needs its person's answer to its event to be checked (a change or a cancel). */
export function needsAnswer(row: Notification): boolean {
  return ALWAYS.get(row.kind) === comingToIt && row.event_id !== null;
}
