// One wake of send-push: claim the unpushed rows a batch at a time, and
// send each to every phone of its person, in that phone's time zone.
//
// A claimed row counts as handled whatever happens next: its pushed_at is
// set before it is sent, so a push goes out at most once. A row is claimed
// and not sent when its person has left the row's group, has muted it (a
// birthday: every group shared with the birthday person), has the push
// switched off, has no phone, or the row can't be written.
//
// One rule decides every push (notify-1), in this order:
//   1. Does the person still reach the row: still in its group, or still
//      reaching the one-off, and still in the plan's circle? If not, nothing.
//   2. Is it on the always list (always.ts): a mention, or a change or
//      cancel of a plan they said Going or Maybe to? Then it is sent.
//   3. Otherwise it is sent only when the group or one-off isn't muted,
//      nudges aren't turned down for it, and the Settings switch for its
//      kind is on.
// The app version gate (versions.ts) applies after, whatever the rule said.
//
// A chat_message row is one bell row per chat, and sends one push per
// message in its data.sending (chat.ts): none for a muted chat, whose row
// has nothing to send, and none for a message deleted since. A
// chat_reaction or chat_mention row (chat-1) pushes once, with its
// message's words, and not at all when the message has gone. A crew_message
// row (chat-2) is a chat_message row for a group's crew chat.
//
// A crew chat's push, a headcount's and a poll's (chat-2), and an
// event_nudge (nudges-1), go only to the phones on an app version that opens
// them (versions.ts); an older phone gets an event_nudge that asks only for
// an answer as rsvp_nudge. A nudge from a group the person turned nudges
// down for sends nothing (membership.ts).
//
// The birthday plan's pushes (bday-1) go only to phones at or above its own
// minimum (versions.ts); an older phone gets the birthday card's push with
// words that ask for an update. The card's push is on the always list; the
// friends' pushes follow the group's mute. The birthday person's switch is
// the database's: it writes no friends' rows with it off.
//
// A split of the Rounds+ pass (pass_split, plus-3) goes only to phones at or
// above its own minimum (versions.ts), and follows the balance reminders
// switch and the group's mute.
//
// Buttons (act-1, buttons.ts): a new plan, a nudge to answer and a crew
// chat's headcount carry answer buttons on a phone at or above the buttons'
// own minimum version. Whether a push goes out is decided above, as before;
// the buttons only change how a phone that knows them is sent it. A phone
// sent a push as an older phone's kind never gets them.

import { isAlways, needsAnswer } from "./always.ts";
import { buttonsOf, drawsButtons, type Headcount, mayHaveButtons } from "./buttons.ts";
import {
  aboutMessageId,
  chatPushes,
  headcountSendingIds,
  isAboutOneMessage,
  isChatRow,
  messagePushes,
  sendingIds,
} from "./chat.ts";
import { inEventCircle, mutedFor, nudgesOffFor, stillMember } from "./membership.ts";
import { allowsPush } from "./prefs.ts";
import type { PushSender, SendResult } from "./sender.ts";
import type { PushStore } from "./store.ts";
import type { Device, Notification, Prefs, PushMessage } from "./types.ts";
import { isBirthdayPlanKind, legacyKind, olderPhones, olderWordsKey, phonesFor } from "./versions.ts";
import { wordsFor } from "./words.ts";

export type Summary = {
  claimed: number;
  sent: number;
  skipped: number;
  gone: number;
  failed: number;
};

export type Options = { batchSize?: number; maxBatches?: number };

export async function sendPending(
  store: PushStore,
  sender: PushSender,
  { batchSize = 100, maxBatches = 10 }: Options = {},
): Promise<Summary> {
  const summary: Summary = { claimed: 0, sent: 0, skipped: 0, gone: 0, failed: 0 };
  for (let batch = 0; batch < maxBatches; batch++) {
    const ids = await store.unpushedIds(batchSize);
    if (ids.length === 0) break;
    const rows = await store.claim(ids);
    summary.claimed += rows.length;
    await sendBatch(rows, store, sender, summary);
  }
  return summary;
}

async function sendBatch(rows: Notification[], store: PushStore, sender: PushSender, summary: Summary) {
  if (rows.length === 0) return;
  const people = unique(rows.map((row) => row.user_id));
  // A birthday's mute is read across the groups shared with the birthday
  // person, so their memberships are read too; and a balance nudge's
  // nudges_off across the groups shared with the sender (nudges-1).
  const birthdayPeople = unique(
    rows.flatMap((row) =>
      (row.kind === "birthday" || row.kind === "balance_nudge") && row.actor_id ? [row.actor_id] : []
    ),
  );
  const events = unique(rows.flatMap((row) => (row.event_id === null ? [] : [row.event_id])));
  const messages = unique(rows.flatMap((row) => {
    if (isChatRow(row)) return sendingIds(row);
    const id = aboutMessageId(row);
    return id === null ? [] : [id];
  }));
  // The answers are read as the batch is sent, and only when it has a change
  // or a cancel in it (notify-1).
  const answerEvents = unique(rows.flatMap((row) => (needsAnswer(row) ? [row.event_id as string] : [])));
  const answerPeople = unique(rows.flatMap((row) => (needsAnswer(row) ? [row.user_id] : [])));
  // A headcount's buttons need its id, and only an open one takes them (act-1).
  const headcountCards = unique(rows.flatMap((row) => (row.kind === "crew_message" ? headcountSendingIds(row) : [])));
  const [
    devices,
    prefs,
    eventGroups,
    eventCircles,
    memberships,
    bodies,
    reach,
    crewMin,
    birthdayMin,
    photoAskMin,
    passSplitMin,
    answers,
    buttonsMin,
    headcounts,
  ] = await Promise.all([

      store.devices(people),
      store.prefs(people),
      store.eventGroups(events),
      store.eventCircles(events),
      store.memberships(unique([...people, ...birthdayPeople])),
      store.messageBodies(messages),
      store.guestReach(events),
      rows.some(mayNeedNewApp) ? store.crewPushesMinVersion() : Promise.resolve(null),
      rows.some((row) => isBirthdayPlanKind(row.kind)) ? store.birthdayPlanMinVersion() : Promise.resolve(null),
      rows.some((row) => row.kind === "photo_ask") ? store.photoAskMinVersion() : Promise.resolve(null),
      rows.some((row) => row.kind === "pass_split") ? store.passSplitMinVersion() : Promise.resolve(null),
      answerEvents.length > 0 ? store.answers(answerEvents, answerPeople) : Promise.resolve([]),
      rows.some(mayHaveButtons) ? store.pushButtonsMinVersion() : Promise.resolve(null),
      headcountCards.length > 0 ? store.headcounts(headcountCards) : Promise.resolve(new Map<string, Headcount>()),
    ]);
  const withButtons: WithButtons = { minVersion: buttonsMin, headcounts };
  const circleMembers = await store.circleMembers(unique([...eventCircles.values()]));
  const phones = byUser(devices);
  const settings = new Map<string, Prefs>(prefs.map((p) => [p.user_id, p]));
  const dead = new Set<string>();

  for (const row of rows) {
    const reaches = stillMember(row, eventGroups, memberships, reach) &&
      inEventCircle(row, eventCircles, circleMembers, reach);
    const heldBack = !isAlways(row, answers) && (
      mutedFor(row, eventGroups, memberships, reach) ||
      nudgesOffFor(row, eventGroups, memberships) ||
      !allowsPush(row.kind, settings.get(row.user_id), row)
    );
    if (!reaches || heldBack) {
      summary.skipped++;
      continue;
    }
    const pushes = isChatRow(row)
      ? chatPushes(row, bodies)
      : isAboutOneMessage(row)
      ? messagePushes(row, bodies)
      : [row];
    if (pushes.length === 0) {
      summary.skipped++;
      continue;
    }
    for (const push of pushes) {
      const mine = phones.get(row.user_id) ?? [];
      const minVersion = push.kind === "photo_ask"
        ? photoAskMin
        : push.kind === "pass_split"
        ? passSplitMin
        : isBirthdayPlanKind(push.kind)
        ? birthdayMin
        : crewMin;
      await sendToPhones(push, phonesFor(push, mine, minVersion), dead, store, sender, summary, withButtons);
      const asKind = legacyKind(push);
      if (asKind !== null) {
        const older = { asKind, wordsKey: olderWordsKey(push) ?? undefined };
        await sendToPhones(push, olderPhones(push, mine, minVersion), dead, store, sender, summary, null, older);
      }
    }
  }
}

/** Whether a row's pushes may need a newer app (versions.ts): the chat kinds and event_nudge. */
function mayNeedNewApp(row: Notification): boolean {
  return isChatRow(row) || isAboutOneMessage(row) || row.kind === "event_nudge";
}

/** How an older phone gets a push (versions.ts): the kind its data names, and its own words. */
type Older = { asKind: string; wordsKey?: string };

/** What deciding a push's buttons takes (buttons.ts): their minimum app version and the batch's headcounts. */
type WithButtons = { minVersion: string | null; headcounts: Map<string, Headcount> };

/**
 * One push to each of a person's phones, in that phone's zone. [withButtons]
 * is what deciding its buttons takes, or null for a push that never has
 * any. [older], when given, is how an older phone gets it: the kind the
 * push's data names in place of the row's, and the words key in place of
 * its own.
 */
async function sendToPhones(
  row: Notification,
  phones: Device[],
  dead: Set<string>,
  store: PushStore,
  sender: PushSender,
  summary: Summary,
  withButtons: WithButtons | null,
  older?: Older,
) {
  for (const phone of phones) {
    if (dead.has(phone.token)) continue;
    const words = wordsFor(row, phone.time_zone, undefined, older?.wordsKey);
    if (!words) {
      summary.skipped++;
      return;
    }
    const buttons = withButtons !== null && drawsButtons(phone, withButtons.minVersion)
      ? buttonsOf(row, withButtons.headcounts, phone.time_zone)
      : null;
    const data = {
      ...pushData(row),
      ...(older === undefined ? {} : { kind: older.asKind }),
      ...(buttons ?? {}),
    };
    const result = await sendOne(sender, { token: phone.token, platform: phone.platform, ...words, data });
    summary[result]++;
    if (result === "gone") {
      dead.add(phone.token);
      await store.forgetToken(phone.token);
    }
  }
}

/**
 * The push's data, what the app's PushTarget opens: the kind, the row and
 * its event; a new cost's expense_id, and a balance nudge's actor_id, so
 * the tap opens the cost, or Settle up with whoever nudged (Sprint 10);
 * and the row's group_id, so it opens in that group (Sprint 16); a
 * reaction's or mention's message_id, so it opens at that message (chat-1);
 * a birthday plan's plan_id, so it opens that plan (bday-1); a split of the
 * pass's expense_id and the buyer's actor_id, so it opens Settle up with
 * them (plus-3).
 */
function pushData(row: Notification): PushMessage["data"] {
  const data: PushMessage["data"] = { kind: row.kind, notification_id: row.id };
  if (row.event_id) data.event_id = row.event_id;
  if (row.group_id) data.group_id = row.group_id;
  const expense = row.data.expense_id;
  if ((row.kind === "expense_new" || row.kind === "pass_split") && typeof expense === "string") data.expense_id = expense;
  if ((row.kind === "balance_nudge" || row.kind === "pass_split") && row.actor_id) data.actor_id = row.actor_id;
  const message = aboutMessageId(row);
  if (message !== null) data.message_id = message;
  const plan = row.data.plan_id;
  if (isBirthdayPlanKind(row.kind) && typeof plan === "string") data.plan_id = plan;
  return data;
}

/** One push; a sender that throws (no network, no access token) counts as failed. */
async function sendOne(sender: PushSender, message: PushMessage): Promise<SendResult> {
  try {
    return await sender.send(message);
  } catch (error) {
    console.error(`send-push: ${sender.name} couldn't send: ${(error as Error).name}`);
    return "failed";
  }
}

function byUser(devices: Device[]): Map<string, Device[]> {
  const map = new Map<string, Device[]>();
  for (const device of devices) {
    map.set(device.user_id, [...(map.get(device.user_id) ?? []), device]);
  }
  return map;
}

function unique(values: string[]): string[] {
  return [...new Set(values)];
}
