// The words of an event_nudge (nudges-1): one push that covers every list a
// person is on for one event, by the host (Nudge all) or by Rounds itself.
//
// Its title and body are picked apart, unlike the other kinds' one key:
//   title  the event's title, or for an automatic nudge before the event's
//          day "Friendsgiving is in 3 days", "… is tomorrow", "… is today"
//   body   from data.asks, the lists it covers (answer, pay, bring): one of
//          the pushNudge*Body keys. By hand it names the host; automatic, it
//          names no one. A bring body names the first two unclaimed things.
// Never an amount: the database doesn't put one in the row (V2NudgePush).

import type { Notification } from "./types.ts";

export type NudgeKeys = { title: string; body: string };

/** The push* keys of an event_nudge row's title and body, or null when it can't be written. */
export function nudgeKeys(row: Notification): NudgeKeys | null {
  const asks = nudgeAsks(row);
  if (asks === null) return null;
  const automatic = row.data["automatic"] === true;
  const body = bodyKey(asks, automatic, row.data);
  if (body === null) return null;
  return { title: automatic ? autoTitleKey(row.data["days_to_go"]) : "pushNudgeTitle", body };
}

/** The extra values a nudge's words fill: days, label and label2. */
export function nudgeValues(row: Notification): Record<string, string | null> {
  const labels = Array.isArray(row.data["labels"]) ? row.data["labels"] : [];
  const days = row.data["days_to_go"];
  return {
    days: typeof days === "number" && Number.isSafeInteger(days) ? `${days}` : null,
    label: typeof labels[0] === "string" ? labels[0] : null,
    label2: typeof labels[1] === "string" ? labels[1] : null,
  };
}

/** The lists an event_nudge covers, or null for none or one this build doesn't know. */
export function nudgeAsks(row: Notification): Set<string> | null {
  const asks = row.data["asks"];
  if (!Array.isArray(asks) || asks.length === 0) return null;
  if (!asks.every((ask) => ask === "answer" || ask === "pay" || ask === "bring")) return null;
  return new Set(asks as string[]);
}

/** Whether an event_nudge asks for an answer and nothing else: a 1.5 phone can open it as rsvp_nudge. */
export function asksOnlyAnswer(row: Notification): boolean {
  const asks = nudgeAsks(row);
  return asks !== null && asks.size === 1 && asks.has("answer");
}

/** Whether an event_nudge asks only for a payment: then it follows the balance reminders switch. */
export function asksOnlyPay(row: Notification): boolean {
  const asks = nudgeAsks(row);
  return asks !== null && asks.size === 1 && asks.has("pay");
}

function autoTitleKey(days: unknown): string {
  if (typeof days !== "number" || !Number.isSafeInteger(days) || days < 0) return "pushNudgeTitle";
  if (days === 0) return "pushNudgeTodayTitle";
  if (days === 1) return "pushNudgeTomorrowTitle";
  return "pushNudgeSoonTitle";
}

// Someone who hasn't answered can't be on the bring list (it is for people
// Going or Maybe), so answer and bring never come together.
function bodyKey(asks: Set<string>, automatic: boolean, data: Record<string, unknown>): string | null {
  const answer = asks.has("answer");
  const pay = asks.has("pay");
  const bring = asks.has("bring");
  const auto = automatic ? "Auto" : "";
  if (answer && pay) return `pushNudge${auto}AnswerAndPayBody`;
  if (answer && !bring) return `pushNudge${auto}AnswerBody`;
  if (answer) return null;
  if (pay && bring) return `pushNudge${auto}PayAndBringBody`;
  if (pay) return automatic ? "pushNudgeAutoPayBody" : typeof data["note"] === "string" ? "pushNudgePayNoteBody" : "pushNudgePayBody";
  return bringKey(data["open_count"]);
}

function bringKey(open: unknown): string | null {
  if (typeof open !== "number" || !Number.isSafeInteger(open) || open < 1) return null;
  if (open === 1) return "pushNudgeBringOneBody";
  if (open === 2) return "pushNudgeBringTwoBody";
  return "pushNudgeBringMoreBody";
}
