// How a push leaves: one interface, two senders. FcmSender sends through
// Firebase Cloud Messaging; LogSender, used until Firebase exists, only logs.

import type { PushMessage } from "./types.ts";

/**
 * What became of one push:
 *   sent    handed to FCM
 *   gone    FCM says the phone's token is dead; send-push deletes it
 *   failed  anything else; the token is kept
 */
export type SendResult = "sent" | "gone" | "failed";

export interface PushSender {
  readonly name: string;
  send(message: PushMessage): Promise<SendResult>;
}

/** The end of a token, for a log line: never the whole token. */
export function tokenTail(token: string): string {
  return `…${token.slice(-6)}`;
}
