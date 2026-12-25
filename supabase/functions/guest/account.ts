// Who is calling, for a request that carries a signed-in person's access
// token (Authorization: Bearer <jwt>): their account id, read from Supabase
// Auth (GET /auth/v1/user), as apple-revoke reads it. The guest function
// takes no JWT at the gateway (verify_jwt = false), so its account_code
// action asks here; the host function does the same. Never logs the token.

export interface AccountLookup {
  /** The account's id, or null when the token is missing, expired or not a user's. */
  idFor(authorization: string | null): Promise<string | null>;
}

const BEARER = /^Bearer\s+(\S+)$/i;

export class AuthAccountLookup implements AccountLookup {
  private readonly url: string;

  constructor(
    supabaseUrl: string,
    private readonly apiKey: string,
    private readonly fetcher: typeof fetch = fetch,
  ) {
    this.url = `${supabaseUrl.replace(/\/+$/, "")}/auth/v1/user`;
  }

  async idFor(authorization: string | null): Promise<string | null> {
    const jwt = authorization?.trim().match(BEARER)?.[1];
    if (!jwt) return null;
    let response: Response;
    try {
      response = await this.fetcher(this.url, { headers: { Authorization: `Bearer ${jwt}`, apikey: this.apiKey } });
    } catch {
      return null;
    }
    if (!response.ok) {
      await response.body?.cancel();
      return null;
    }
    try {
      const user = await response.json() as { id?: unknown } | null;
      return user && typeof user.id === "string" && user.id !== "" ? user.id : null;
    } catch {
      return null;
    }
  }
}
