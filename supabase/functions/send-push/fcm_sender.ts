// Sends a push through the FCM HTTP v1 API (iPhone through APNs, by FCM).
// A token FCM calls UNREGISTERED (the app was removed, or the token
// replaced) comes back "gone", and send-push deletes it. So does
// INVALID_ARGUMENT, but only when FCM says it is the token that isn't
// valid: FCM gives the same code for a push it can't take, which says
// nothing about the phone. Anything else is "failed" and the token is kept.
// Logs say what went wrong, never a token, key or secret.

import type { AccessTokens } from "./google_auth.ts";
import { fcmMessage } from "./fcm_message.ts";
import { type PushSender, type SendResult, tokenTail } from "./sender.ts";
import type { PushMessage } from "./types.ts";

export class FcmSender implements PushSender {
  readonly name = "fcm";
  private readonly projectId: string;
  private readonly tokens: AccessTokens;
  private readonly fetcher: typeof fetch;
  private readonly log: (line: string) => void;

  constructor(
    projectId: string,
    tokens: AccessTokens,
    fetcher: typeof fetch = fetch,
    log: (line: string) => void = console.error,
  ) {
    this.projectId = projectId;
    this.tokens = tokens;
    this.fetcher = fetcher;
    this.log = log;
  }

  async send(message: PushMessage): Promise<SendResult> {
    const url = `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(this.projectId)}/messages:send`;
    const response = await this.fetcher(url, {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${await this.tokens.token()}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(fcmMessage(message)),
    });
    if (response.ok) {
      await response.body?.cancel();
      return "sent";
    }
    const error = await response.json().catch(() => null);
    this.log(`send-push: FCM answered ${response.status} ${errorCode(error) ?? "?"} for ${tokenTail(message.token)}`);
    return tokenGone(error) ? "gone" : "failed";
  }
}

/**
 * Whether an error body says the token is dead: UNREGISTERED, or an
 * INVALID_ARGUMENT whose message names the registration token ("The
 * registration token is not a valid FCM registration token").
 */
export function tokenGone(body: unknown): boolean {
  const code = errorCode(body);
  if (code === "UNREGISTERED") return true;
  const message = (body as { error?: { message?: unknown } } | null)?.error?.message;
  return code === "INVALID_ARGUMENT" && typeof message === "string" && /registration token/i.test(message);
}

/**
 * The FCM error code of an error body: the errorCode in its FcmError
 * details when there is one, else the error's status.
 */
export function errorCode(body: unknown): string | null {
  const error = (body as { error?: { status?: unknown; details?: unknown } } | null)?.error;
  if (!error) return null;
  if (Array.isArray(error.details)) {
    for (const detail of error.details) {
      if (typeof detail?.errorCode === "string") return detail.errorCode;
    }
  }
  return typeof error.status === "string" ? error.status : null;
}
