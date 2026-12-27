// Buttons on a push (act-1): Going, Maybe and Can't on a new plan and on a
// nudge to answer, and I'm in and Can't on a crew chat's "who's free". A
// press answers with the app closed, through the SQL function
// answer_from_push, as the person signed in on that phone. The push carries
// nothing that can answer for anyone: only which buttons to draw and what
// they are about.
//
// send-push only says which buttons a push takes. The phone draws them:
//   iPhone   the push names them in aps.category, and the phone draws the
//            buttons of the category the app registered under that name
//   Android  the push goes as data alone, with its words in the data, and
//            the app draws the notification and its buttons itself. A push
//            Firebase draws while the app is closed can't carry buttons
// Both get the same data: buttons (the name below), what a press answers
// (event_id, or headcount_id), user_id (who the push was sent to: a press
// answers only for them, so a notification left on a phone someone else
// has since signed in on saves nothing), subject (the plan's name or the
// headcount's question) and, for a plan with a day, when (its start as
// that phone's push writes it), for the phone's own words after a press.
//
// Buttons go only to a phone whose app version is at or above app_config's
// push_buttons_min_app_version (2.0.0). A phone below it, or one that never
// told its version, gets the same push as before, and so does every phone
// when the minimum isn't set: a build that doesn't know the buttons must
// never be sent a data-only push it wouldn't draw.

import { headcountSendingIds } from "./chat.ts";
import { nudgeAsks } from "./nudge_words.ts";
import type { Device, Notification } from "./types.ts";
import { atLeast } from "./versions.ts";
import { whenFor } from "./words.ts";

/** The app_config key of the first version that draws buttons on a push (act-1). */
export const PUSH_BUTTONS_MIN_VERSION_KEY = "push_buttons_min_app_version";

/**
 * The buttons a push carries, as the phones know them: the iPhone category's
 * name and the data's buttons value.
 *   answer_plan       Going, Maybe, Can't (answer_from_push with event_id:
 *                     going, maybe or no)
 *   answer_headcount  I'm in, Can't (answer_from_push with headcount_id: in
 *                     or out)
 */
export type Buttons = "answer_plan" | "answer_headcount";

/** A headcount as send-push reads it for its buttons: its id, and whether it still takes answers. */
export type Headcount = { id: string; open: boolean };

/** What a push with buttons adds to its data. */
export type ButtonData = {
  buttons: Buttons;
  user_id: string;
  subject: string;
  when?: string;
  headcount_id?: string;
};

const PLATFORMS = new Set(["ios", "android"]);

/**
 * Whether a row may send a push with buttons: a new plan, a nudge to
 * answer, or a crew chat's row with a headcount to push.
 */
export function mayHaveButtons(row: Notification): boolean {
  if (row.kind === "crew_message") return headcountSendingIds(row).length > 0;
  return row.kind === "event_new" || row.kind === "rsvp_nudge" || row.kind === "event_nudge";
}

/**
 * The id of the crew message [push] is about when that message is a
 * headcount card, else null. [push] is one message of a crew chat's row
 * (chat.ts chatPushes).
 */
export function headcountMessageId(push: Notification): string | null {
  const id = push.data["message_id"];
  return push.kind === "crew_message" && push.data["card"] === "headcount" && typeof id === "string" ? id : null;
}

/**
 * The buttons [push] takes on a phone in [timeZone] and what they are
 * about, or null for none:
 *   event_new, rsvp_nudge   answer_plan, about the push's event
 *   event_nudge             answer_plan when it asks for an answer, alone
 *                           or with a payment: its words end "Are you
 *                           going?"
 *   crew_message, a         answer_headcount, about that headcount, while
 *   headcount card          it is open ([headcounts], by its message's id)
 * A push with no name for what it is about has none.
 */
export function buttonsOf(
  push: Notification,
  headcounts: Map<string, Headcount>,
  timeZone: string,
): ButtonData | null {
  const card = headcountMessageId(push);
  if (card !== null) {
    const headcount = headcounts.get(card);
    const question = text(push.data["message"]);
    if (headcount === undefined || !headcount.open || question === null) return null;
    return { buttons: "answer_headcount", user_id: push.user_id, subject: question, headcount_id: headcount.id };
  }
  if (!asksForAnAnswer(push) || push.event_id === null) return null;
  const title = text(push.data["title"]);
  if (title === null) return null;
  const when = whenFor(push, timeZone);
  return { buttons: "answer_plan", user_id: push.user_id, subject: title, ...(when === null ? {} : { when }) };
}

/**
 * Whether [phone] draws buttons: an iPhone or Android phone at or above
 * [minVersion]. A minimum that isn't set, or isn't a version, means nobody:
 * atLeast alone would let every phone through.
 */
export function drawsButtons(phone: Device, minVersion: string | null): boolean {
  const minimumIsAVersion = atLeast(minVersion, minVersion);
  return minimumIsAVersion && PLATFORMS.has(phone.platform) && atLeast(phone.app_version ?? null, minVersion);
}

function asksForAnAnswer(push: Notification): boolean {
  if (push.kind === "event_new" || push.kind === "rsvp_nudge") return true;
  return push.kind === "event_nudge" && (nudgeAsks(push)?.has("answer") ?? false);
}

function text(value: unknown): string | null {
  return typeof value === "string" && value.trim() !== "" ? value : null;
}
