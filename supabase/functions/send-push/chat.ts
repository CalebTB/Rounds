// A chat_message row is one bell row per chat, but each message in it is
// pushed once. A crew_message row (chat-2) is the same for a crew chat.
// An item's card (chat-2) is headcount or poll when the message is a card:
// its words are the card's question, and wordsFor words it as one. The database hands send-push the messages to push in the
// row's data.sending: [{message_id, actor_name}], moved there from pending
// by the claim itself (claim_chat_pushes). The row never holds a message's
// words; send-push reads them when it sends, so a message deleted before
// its push is never pushed.

import type { Notification } from "./types.ts";

/**
 * The most of a message a push carries, in characters as a person counts
 * them. FCM refuses a payload over 4,096 bytes with INVALID_ARGUMENT, which
 * send-push reads as a dead token; a whole 1,000-character message of emoji
 * would be about 4,000 bytes. A phone shows a few lines of a push anyway.
 */
export const PUSH_MESSAGE_MAX = 200;

type Sending = { message_id: string; actor_name: string; card?: string };

/** Whether [row] is one bell row per chat: chat_message, or crew_message (chat-2). */
export function isChatRow(row: Notification): boolean {
  return row.kind === "chat_message" || row.kind === "crew_message";
}

/** The ids of the messages a claimed row has to push that are headcount cards (act-1: their buttons). */
export function headcountSendingIds(row: Notification): string[] {
  return sending(row).filter((item) => item.card === "headcount").map((item) => item.message_id);
}

/** The ids of the messages a claimed row has to push. */
export function sendingIds(row: Notification): string[] {
  return sending(row).map((item) => item.message_id);
}

/**
 * One row per message to push, as wordsFor reads it: the row's data with
 * that message's sender as actor_name, its words, shortened, as message,
 * and its id as message_id (act-1: a headcount's buttons are found by it).
 * A message no longer in [bodies] (deleted, or cleared with the chat) is
 * left out.
 */
export function chatPushes(row: Notification, bodies: Map<string, string>): Notification[] {
  return sending(row).flatMap((item) => {
    const body = bodies.get(item.message_id);
    if (body === undefined) return [];
    const data: Record<string, unknown> = {
      ...row.data,
      actor_name: item.actor_name,
      message: shorten(body),
      message_id: item.message_id,
    };
    if (typeof item.card === "string") data.card = item.card;
    return [{ ...row, data }];
  });
}

/** [text] cut to PUSH_MESSAGE_MAX characters, with an ellipsis when cut. */
export function shorten(text: string, max = PUSH_MESSAGE_MAX): string {
  const characters = [...new Intl.Segmenter("en", { granularity: "grapheme" }).segment(text)];
  if (characters.length <= max) return text;
  return `${characters.slice(0, max).map((c) => c.segment).join("").trimEnd()}…`;
}

/**
 * A chat_reaction or chat_mention row (chat-1) is one push about one
 * message, its data.message_id. Like a chat_message row, it never holds the
 * message's words: send-push reads them as it sends.
 */
export function isAboutOneMessage(row: Notification): boolean {
  return row.kind === "chat_reaction" || row.kind === "chat_mention";
}

/** The message a chat_reaction or chat_mention row is about, or null. */
export function aboutMessageId(row: Notification): string | null {
  const id = row.data["message_id"];
  return isAboutOneMessage(row) && typeof id === "string" ? id : null;
}

/**
 * The row as wordsFor reads it, with its message's words, shortened, as
 * message; none when the message is no longer in [bodies] (deleted, or
 * cleared with the chat).
 */
export function messagePushes(row: Notification, bodies: Map<string, string>): Notification[] {
  const id = aboutMessageId(row);
  const body = id === null ? undefined : bodies.get(id);
  if (body === undefined) return [];
  return [{ ...row, data: { ...row.data, message: shorten(body) } }];
}

function sending(row: Notification): Sending[] {
  const list = row.data["sending"];
  if (!Array.isArray(list)) return [];
  return list.filter(
    (item): item is Sending =>
      typeof item?.message_id === "string" && typeof item?.actor_name === "string",
  );
}
