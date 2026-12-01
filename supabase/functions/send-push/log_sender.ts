// The sender used while there is no Firebase project: it logs what it would
// send and sends nothing. The log holds the words, the push data and the
// token's last characters, never a whole token, key or secret.

import { type PushSender, type SendResult, tokenTail } from "./sender.ts";
import type { PushMessage } from "./types.ts";

export class LogSender implements PushSender {
  readonly name = "log";
  private readonly log: (line: string) => void;

  constructor(log: (line: string) => void = console.log) {
    this.log = log;
  }

  send(message: PushMessage): Promise<SendResult> {
    this.log(
      `send-push (log only, nothing sent): ${message.platform} ${tokenTail(message.token)} ` +
        `"${message.title}" / "${message.body}" ${JSON.stringify(message.data)}`,
    );
    return Promise.resolve("sent");
  }
}
