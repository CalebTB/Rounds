// Cloudflare Turnstile: checks the token the page's widget gave the browser,
// with the widget's secret, before an answer reaches the database. Never
// logs the token or the secret.

import type { ErrorCode } from "./outcomes.ts";

export const SITEVERIFY_URL = "https://challenges.cloudflare.com/turnstile/v0/siteverify";

export interface Turnstile {
  /**
   * True when Cloudflare says the token is good, false when it says no.
   * Throws when Cloudflare can't be asked or answers with an error status.
   */
  verify(token: string, address: string): Promise<boolean>;
}

export class CloudflareTurnstile implements Turnstile {
  constructor(
    private readonly secret: string,
    private readonly fetcher: typeof fetch = fetch,
  ) {}

  async verify(token: string, address: string): Promise<boolean> {
    const form = new URLSearchParams({ secret: this.secret, response: token });
    if (address) form.set("remoteip", address);
    const response = await this.fetcher(SITEVERIFY_URL, { method: "POST", body: form });
    if (!response.ok) {
      await response.body?.cancel();
      throw new Error(`siteverify answered ${response.status}`);
    }
    const verdict = await response.json() as { success?: unknown };
    return verdict.success === true;
  }
}

/** Why this token doesn't let the request through, or null when it does. */
export async function turnstileRefusal(
  turnstile: Turnstile | null,
  token: string,
  address: string,
  log: (line: string) => void,
): Promise<ErrorCode | null> {
  if (turnstile === null) return "not_configured";
  try {
    return await turnstile.verify(token, address) ? null : "turnstile_failed";
  } catch (error) {
    log(`guest: turnstile ${(error as Error).message}`);
    return "turnstile_unavailable";
  }
}
