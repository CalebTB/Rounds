// A chat_message row is one bell row per chat, but each message in it is
// pushed once. The database hands send-push the messages to push in the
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

type Sending = { message_id: string; actor_name: string };

/** The ids of the messages a claimed row has to push. */
export function sendingIds(row: Notification): string[] {
  return sending(row).map((item) => item.message_id);
}

/**
 * One row per message to push, as wordsFor reads it: the row's data with
 * that message's sender as actor_name and its words, shortened, as message.
 * A message no longer in [bodies] (deleted, or cleared with the chat) is
 * left out.
 */
export function chatPushes(row: Notification, bodies: Map<string, string>): Notification[] {
  return sending(row).flatMap((item) => {
    const body = bodies.get(item.message_id);
    if (body === undefined) return [];
    return [{ ...row, data: { ...row.data, actor_name: item.actor_name, message: shorten(body) } }];
  });
}

/** [text] cut to PUSH_MESSAGE_MAX characters, with an ellipsis when cut. */
export function shorten(text: string, max = PUSH_MESSAGE_MAX): string {
  const characters = [...new Intl.Segmenter("en", { granularity: "grapheme" }).segment(text)];
  if (characters.length <= max) return text;
  return `${characters.slice(0, max).map((c) => c.segment).join("").trimEnd()}…`;
}

function sending(row: Notification): Sending[] {
  const list = row.data["sending"];
  if (!Array.isArray(list)) return [];
  return list.filter(
    (item): item is Sending =>
      typeof item?.message_id === "string" && typeof item?.actor_name === "string",
  );
}
