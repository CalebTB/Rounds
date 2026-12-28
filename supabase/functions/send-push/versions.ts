// Which phones can open a push (chat-2). A crew chat push, and a headcount
// or poll push, opens a screen version 1.5 doesn't have, so it goes only to
// a phone whose app version is at or above app_config's
// crew_pushes_min_app_version. A phone tells its version when it registers
// (register_device); a 1.5 phone never does, so its version is null and it
// gets none of them. Every other push goes to every phone.
//
// An event_nudge (nudges-1) also needs a newer app. A phone below the
// minimum gets an event_nudge that asks only for an answer as rsvp_nudge,
// the kind 1.5 knows, so its tap opens the event; it gets no other
// event_nudge (legacyKind).
//
// The birthday plan's pushes (bday-1: birthday_heads_up, birthday_last_call,
// birthday_card, birthday_today) open screens only an app at or above
// app_config's birthday_plan_min_app_version has, and are gated on it
// instead. A phone below it gets the birthday card's push
// with words that ask for an update (olderWordsKey), and none of the
// friends' pushes: it still gets the week-ahead birthday push, which the
// database writes for it.
//
// photo_ask (photos-2) opens an event's chat at a card asking for photos,
// which only an app at or above app_config's photo_ask_min_app_version
// draws. An older phone gets nothing for it.
//
// A split of the Rounds+ pass (pass_split, plus-3) opens Settle up with a
// share only an app at or above app_config's pass_split_min_app_version
// shows, so it is gated on that. A phone below it gets nothing.

import { asksOnlyAnswer } from "./nudge_words.ts";
import type { Device, Notification } from "./types.ts";

/** The app_config key of the first version that opens crew, headcount and poll pushes. */
export const CREW_PUSHES_MIN_VERSION_KEY = "crew_pushes_min_app_version";

/** The app_config key of the first version that opens the birthday plan's pushes (bday-1). */
export const BIRTHDAY_PLAN_MIN_VERSION_KEY = "birthday_plan_min_app_version";

/** The app_config key of the first version that opens a photo_ask push (photos-2). */
export const PHOTO_ASK_MIN_VERSION_KEY = "photo_ask_min_app_version";

/** The app_config key of the first version that opens the push about a split of the pass (plus-3). */
export const PASS_SPLIT_MIN_VERSION_KEY = "pass_split_min_app_version";

const BIRTHDAY_PLAN_KINDS = new Set(["birthday_heads_up", "birthday_last_call", "birthday_card", "birthday_today"]);

/** Whether [kind] is one of the birthday plan's pushes (bday-1). */
export function isBirthdayPlanKind(kind: string): boolean {
  return BIRTHDAY_PLAN_KINDS.has(kind);
}

/**
 * Whether [push] needs a newer app: a crew message or card (crew_message),
 * a nudge for one event's lists (event_nudge, nudges-1),
 * a reaction or mention on a crew message (no event), a poll in an
 * event chat (a chat_message push whose card is poll), one of the
 * birthday plan's (bday-1), an ask for photos (photo_ask, photos-2), or a
 * split of the pass (pass_split, plus-3).
 */
export function needsNewApp(push: Notification): boolean {
  if (push.kind === "crew_message" || push.kind === "event_nudge" || isBirthdayPlanKind(push.kind)) return true;
  if (push.kind === "photo_ask" || push.kind === "pass_split") return true;
  if ((push.kind === "chat_reaction" || push.kind === "chat_mention") && push.event_id === null) return true;
  return push.kind === "chat_message" && push.data["card"] !== undefined;
}

/**
 * The phones of [phones] that can open [push]: all of them, unless it
 * needs a newer app, when only those at or above [minVersion]. With no
 * minimum set, any phone that told its version passes.
 */
export function phonesFor(push: Notification, phones: Device[], minVersion: string | null): Device[] {
  if (!needsNewApp(push)) return phones;
  return phones.filter((phone) => atLeast(phone.app_version ?? null, minVersion));
}

/**
 * The kind a phone below the minimum can open [push] as, or null when it
 * gets nothing: an event_nudge asking only for an answer goes as rsvp_nudge
 * (nudges-1), with the same words; the birthday card's push (bday-1) goes as
 * itself, with olderWordsKey's words, and its tap opens the app. Every other
 * push that needs a newer app has none.
 */
export function legacyKind(push: Notification): string | null {
  if (push.kind === "birthday_card") return "birthday_card";
  return push.kind === "event_nudge" && asksOnlyAnswer(push) ? "rsvp_nudge" : null;
}

/**
 * The words key a phone below the minimum gets [push] with, or null for
 * its own: the birthday card's asks for an update (bday-1).
 */
export function olderWordsKey(push: Notification): string | null {
  return push.kind === "birthday_card" ? "pushBirthdayCardUpdate" : null;
}

/**
 * The phones of [phones] that can't open [push] themselves: those
 * [phonesFor] leaves out.
 */
export function olderPhones(push: Notification, phones: Device[], minVersion: string | null): Device[] {
  const able = new Set(phonesFor(push, phones, minVersion).map((phone) => phone.token));
  return phones.filter((phone) => !able.has(phone.token));
}

/**
 * Whether [version] (major.minor.patch) is at or above [min]. A missing or
 * unreadable version is below everything; a missing or unreadable minimum
 * lets any readable version through.
 */
export function atLeast(version: string | null, min: string | null): boolean {
  const have = parts(version);
  if (have === null) return false;
  const want = parts(min);
  if (want === null) return true;
  for (let i = 0; i < 3; i++) {
    if (have[i] !== want[i]) return have[i] > want[i];
  }
  return true;
}

function parts(version: string | null): number[] | null {
  if (typeof version !== "string" || !/^\d{1,4}\.\d{1,4}\.\d{1,4}$/.test(version)) return null;
  return version.split(".").map(Number);
}
