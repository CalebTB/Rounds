// Apple's two REST calls: exchange the authorization code for a token, then
// revoke that token. Never logs the code, the tokens or the client secret.

export const APPLE_TOKEN_URL = "https://appleid.apple.com/auth/token";
export const APPLE_REVOKE_URL = "https://appleid.apple.com/auth/revoke";

export type TokenHint = "refresh_token" | "access_token";

export type AppleToken = { token: string; hint: TokenHint };

type Step = "token" | "revoke";

/** Apple refused, answered non-2xx, or couldn't be reached. Carries no secrets. */
export class AppleRefused extends Error {
  readonly step: Step;

  constructor(step: Step) {
    super(`apple ${step} call failed`);
    this.name = "AppleRefused";
    this.step = step;
  }
}

export class AppleClient {
  readonly #fetch: typeof fetch;
  readonly #clientId: string;

  constructor(fetchFn: typeof fetch, clientId: string) {
    this.#fetch = fetchFn;
    this.#clientId = clientId;
  }

  /** The refresh token, or the access token when Apple sends no refresh token. */
  async exchange(code: string, secret: string): Promise<AppleToken> {
    const response = await this.#post(APPLE_TOKEN_URL, {
      client_id: this.#clientId,
      client_secret: secret,
      code,
      grant_type: "authorization_code",
    }, "token");
    let body: { refresh_token?: unknown; access_token?: unknown };
    try {
      body = await response.json();
    } catch {
      throw new AppleRefused("token");
    }
    if (typeof body?.refresh_token === "string" && body.refresh_token !== "") {
      return { token: body.refresh_token, hint: "refresh_token" };
    }
    if (typeof body?.access_token === "string" && body.access_token !== "") {
      return { token: body.access_token, hint: "access_token" };
    }
    throw new AppleRefused("token");
  }

  async revoke(token: AppleToken, secret: string): Promise<void> {
    const response = await this.#post(APPLE_REVOKE_URL, {
      client_id: this.#clientId,
      client_secret: secret,
      token: token.token,
      token_type_hint: token.hint,
    }, "revoke");
    await response.body?.cancel();
  }

  async #post(url: string, form: Record<string, string>, step: Step): Promise<Response> {
    let response: Response;
    try {
      response = await this.#fetch(url, {
        method: "POST",
        headers: { "Content-Type": "application/x-www-form-urlencoded" },
        body: new URLSearchParams(form).toString(),
      });
    } catch {
      throw new AppleRefused(step);
    }
    if (!response.ok) {
      await response.body?.cancel();
      throw new AppleRefused(step);
    }
    return response;
  }
}
