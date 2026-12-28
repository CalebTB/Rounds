// What a push says: the push* words from the strings file (exported to
// push_words.json by scripts/export_push_words.py), filled in for one row
// and one phone.

import pushWords from "./push_words.json" with { type: "json" };
import { nudgeKeys, nudgeValues } from "./nudge_words.ts";
import type { Notification, Words } from "./types.ts";
import { voicedBody } from "./voice.ts";
import { eventWhen } from "./when.ts";

export type WordList = Record<string, string>;

const WORDS: WordList = pushWords.words;

/**
 * The strings-file key a row's words start with, before Title or Body, or
 * null for a kind or detail this build doesn't know.
 */
export function wordsKey(row: Notification): string | null {
  switch (row.kind) {
    case "event_new":
      return "pushEventNew";
    case "event_changed":
      return changedKey(row.data["changed"]);
    case "event_cancelled":
      return "pushEventCancelled";
    case "rsvp_nudge":
      return "pushRsvpNudge";
    case "santa_nudge":
      return "pushSantaNudge";
    case "santa_drawn":
      return "pushSantaDrawn";
    case "reminder":
      return reminderKey(row.data["lead"]);
    case "poll_new":
      return "pushPollNew";
    case "poll_nudge":
      return "pushPollNudge";
    case "poll_picked":
      return "pushPollPicked";
    case "birthday":
      return "pushBirthday";
    case "birthday_heads_up":
      return "pushBirthdayHeadsUp";
    case "birthday_last_call":
      return "pushBirthdayLastCall";
    case "birthday_card":
      return "pushBirthdayCard";
    case "birthday_today":
      return todayKey(row.data["sent"], row.data["note_count"]);
    case "chat_message":
      return cardKey(row.data["card"], "pushChatMessage");
    case "crew_message":
      return cardKey(row.data["card"], "pushCrewMessage");
    case "chat_reaction":
      return reactionKey(row.data["reaction"]);
    case "chat_mention":
      return "pushChatMention";
    case "expense_new":
      return "pushExpenseNew";
    case "balance_paid":
      return paidKey(row.data["side"]);
    case "balance_nudge":
      return "pushBalanceNudge";
    case "pass_split":
      return "pushPassSplit";
    case "slot_removed":
      return "pushSlotRemoved";
    case "guest_answered":
      return guestKey(row.data["answer"]);
    // photos-2: "last night" only for an event that started in the evening.
    case "photo_ask":
      return row.data["night"] === true ? "pushPhotoAsk" : "pushPhotoAskDay";
    // An event_nudge picks its title and body apart (nudge_words.ts).
    case "event_nudge":
      return null;
    default:
      return null;
  }
}

/**
 * A chat push (chat-2): a message's own key, or a card's: a headcount
 * (crew chat only) or a poll (either chat). An unknown card has none.
 */
function cardKey(card: unknown, message: string): string | null {
  switch (card) {
    case undefined:
      return message;
    case "headcount":
      return message === "pushCrewMessage" ? "pushCrewHeadcount" : null;
    case "poll":
      return "pushChatPoll";
    default:
      return null;
  }
}

/**
 * A friend's birthday today (bday-1): with the card's sentence when the
 * card went out, in its one-note form for one note, and without it when no
 * card went (or the count is unreadable).
 */
function todayKey(sent: unknown, notes: unknown): string {
  if (sent !== true) return "pushBirthdayToday";
  if (notes === 1) return "pushBirthdayTodayCardOne";
  return typeof notes === "number" && Number.isSafeInteger(notes) && notes > 1
    ? "pushBirthdayTodayCard"
    : "pushBirthdayToday";
}

/** A web guest's answer (Sprint 17): going, maybe or no. */
function guestKey(answer: unknown): string | null {
  switch (answer) {
    case "going":
      return "pushGuestGoing";
    case "maybe":
      return "pushGuestMaybe";
    case "no":
      return "pushGuestCantGo";
    default:
      return null;
  }
}

/**
 * A reaction to your message: one of the six Rounds reactions (chat-1),
 * or any emoji from a group with Rounds+ (limits-1), whose words carry
 * the emoji itself.
 */
function reactionKey(reaction: unknown): string | null {
  switch (reaction) {
    case "like":
      return "pushChatReactionLike";
    case "love":
      return "pushChatReactionLove";
    case "dislike":
      return "pushChatReactionDislike";
    case "haha":
      return "pushChatReactionHaha";
    case "wow":
      return "pushChatReactionWow";
    case "question":
      return "pushChatReactionQuestion";
    default:
      return emoji(reaction) === null ? null : "pushChatReactionEmoji";
  }
}

// is_emoji allows 24 characters, each at most two UTF-16 units.
const EMOJI_MAX_UNITS = 48;
const EMOJI_MARK = /\p{Extended_Pictographic}|\p{Regional_Indicator}|\u20E3/u;
const LETTER = /\p{L}/u;

/**
 * [value] when it is an emoji and not a name this build doesn't know, or
 * null. The database let it in as exactly one emoji (is_emoji, limits-1),
 * so this only tells the two apart: a picture, a flag's letters or a
 * keycap's box in it, no letter of any alphabet, and short.
 */
function emoji(value: unknown): string | null {
  if (typeof value !== "string" || value.length > EMOJI_MAX_UNITS) return null;
  return EMOJI_MARK.test(value) && !LETTER.test(value) ? value : null;
}

/** Who marked it paid: the person who owed it, or the person owed. */
function paidKey(side: unknown): string | null {
  switch (side) {
    case "debtor":
      return "pushBalancePaidByDebtor";
    case "creditor":
      return "pushBalancePaidByCreditor";
    default:
      return null;
  }
}

function changedKey(changed: unknown): string | null {
  const list = Array.isArray(changed) ? changed : [];
  const time = list.includes("time");
  const place = list.includes("place");
  if (time && place) return "pushEventChangedTimeAndPlace";
  if (time) return "pushEventChangedTime";
  if (place) return "pushEventChangedPlace";
  return null;
}

function reminderKey(lead: unknown): string | null {
  switch (lead) {
    case "week":
      return "pushReminderWeek";
    case "day":
      return "pushReminderDay";
    case "hours":
      return "pushReminderHours";
    default:
      return null;
  }
}

/**
 * The title and body of [row] for a phone in [timeZone], or null when the
 * row can't be written: an unknown kind, or a word it needs that it lacks.
 * A time is written in the phone's zone, then the event's. [key], when
 * given, is the key its words start with in place of its wordsKey: an older
 * phone's (versions.ts olderWordsKey). A nudge's body is in the voice the
 * row was written with (voice.ts).
 */
export function wordsFor(
  row: Notification,
  timeZone: string,
  words: WordList = WORDS,
  key?: string,
): Words | null {
  const keys = key === undefined ? keysFor(row) : { title: `${key}Title`, body: `${key}Body` };
  if (!keys) return null;
  const values: Record<string, string | null> = {
    // A crew chat's row (chat-2) and a split of the pass (plus-3) have no
    // event: their title is the group's name.
    title: text(row.data["title"]) ?? (row.event_id === null ? text(row.data["group_name"]) : null),
    // A birthday card's push (bday-1) has no actor: its name is the
    // birthday person's own, person_name.
    name: text(row.data["actor_name"]) ?? text(row.data["person_name"]),
    group: text(row.data["group_name"]),
    signed: count(row.data["signed_count"]),
    total: count(row.data["group_size"]),
    // How many notes a birthday card has, or people a split of the pass.
    count: count(row.data["note_count"] ?? row.data["people_count"]),
    message: text(row.data["message"]),
    emoji: emoji(row.data["reaction"]),
    note: text(row.data["note"]),
    label: text(row.data["label"]),
    amount: dollars(row.data["amount_cents"]),
    share: dollars(row.data["share_cents"]),
    when: whenFor(row, timeZone),
    ...(row.kind === "event_nudge" ? nudgeValues(row) : {}),
  };
  const title = fill(words[keys.title], values);
  const body = fill(words[voicedBody(row, keys.body, words)], values);
  return title === null || body === null ? null : { title, body };
}

/**
 * When [row]'s event is, as a push to a phone in [timeZone] writes it: in
 * the phone's zone, then the event's. Null when the row names no time.
 */
export function whenFor(row: Notification, timeZone: string): string | null {
  return eventWhen(row.data, zones(timeZone, row.data["time_zone"]));
}

/** The keys of a row's title and body: its wordsKey's Title and Body, or an event_nudge's own. */
function keysFor(row: Notification): { title: string; body: string } | null {
  if (row.kind === "event_nudge") return nudgeKeys(row);
  const key = wordsKey(row);
  return key ? { title: `${key}Title`, body: `${key}Body` } : null;
}

/** [template] with each {placeholder} filled, or null when one has no value. */
export function fill(template: string | undefined, values: Record<string, string | null>): string | null {
  if (template === undefined) return null;
  let missing = false;
  const filled = template.replace(/\{([A-Za-z][A-Za-z0-9]*)\}/g, (_, name: string) => {
    const value = values[name];
    if (value === null || value === undefined) {
      missing = true;
      return "";
    }
    return value;
  });
  return missing ? null : filled;
}

/**
 * Whole cents as US dollars, the way the money screens write them: "$18"
 * for whole dollars, "$18.50" otherwise, with thousands grouped
 * ("$1,234.50"). Null for anything but a whole number of cents, zero or
 * more. The database only ever stores cents (Sprint 10).
 */
export function dollars(cents: unknown): string | null {
  if (typeof cents !== "number" || !Number.isSafeInteger(cents) || cents < 0) return null;
  const whole = Math.floor(cents / 100).toString().replace(/\B(?=(\d{3})+(?!\d))/g, ",");
  const part = cents % 100;
  return part === 0 ? `$${whole}` : `$${whole}.${part.toString().padStart(2, "0")}`;
}

/** A whole number, zero or more, as written; null for anything else. */
function count(value: unknown): string | null {
  return typeof value === "number" && Number.isSafeInteger(value) && value >= 0 ? String(value) : null;
}

function text(value: unknown): string | null {
  return typeof value === "string" && value.trim() !== "" ? value : null;
}

function zones(phone: string, event: unknown): string[] {
  return typeof event === "string" ? [phone, event] : [phone];
}
