// Cloudflare Turnstile: checks the token the page's widget gave the browser,
// with the widget's secret, before an answer reaches the database. Never
// logs the token or the secret.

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
