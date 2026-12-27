// The one question asked before Geoapify is: may this person look up an
// address for this group now? allow_place_search answers it in the
// database, called through its REST API (PostgREST) with the caller's own
// token and the public key, so it runs as the signed-in person. The service
// key is never used here. The token is only ever sent to SUPABASE_URL.

/** The lengths a result's name and address are cut to (app_config). */
export type Limits = { nameMax: number; addressMax: number };

/** allow_place_search refused, or couldn't be asked. code is its SQLSTATE when it gave one. */
export class GateError extends Error {
  constructor(readonly status: number, readonly code: string | null) {
    super(`allow_place_search ${status}${code ? ` ${code}` : ""}`);
  }
}

export interface SearchGate {
  /** Counts one lookup and returns the limits, or throws a GateError. */
  allow(token: string, groupId: string): Promise<Limits>;
}

const isLength = (value: unknown): value is number => typeof value === "number" && Number.isInteger(value) && value > 0;

export class PostgrestSearchGate implements SearchGate {
  private readonly url: string;

  constructor(supabaseUrl: string, private readonly apiKey: string, private readonly fetcher: typeof fetch = fetch) {
    this.url = `${supabaseUrl.replace(/\/+$/, "")}/rest/v1/rpc/allow_place_search`;
  }

  async allow(token: string, groupId: string): Promise<Limits> {
    let response: Response;
    try {
      response = await this.fetcher(this.url, {
        method: "POST",
        headers: {
          apikey: this.apiKey,
          Authorization: `Bearer ${token}`,
          "Content-Type": "application/json",
          Accept: "application/json",
        },
        body: JSON.stringify({ group_id: groupId }),
      });
    } catch {
      throw new GateError(0, null);
    }
    if (!response.ok) {
      let code: string | null = null;
      try {
        const body = await response.json() as { code?: unknown };
        if (typeof body.code === "string" && body.code) code = body.code;
      } catch {
        // No JSON body: the status alone.
      }
      throw new GateError(response.status, code);
    }
    let limits: { place_name_max_length?: unknown; address_max_length?: unknown } | null;
    try {
      limits = await response.json();
    } catch {
      limits = null;
    }
    if (!limits || !isLength(limits.place_name_max_length) || !isLength(limits.address_max_length)) {
      throw new GateError(response.status, null);
    }
    return { nameMax: limits.place_name_max_length, addressMax: limits.address_max_length };
  }
}
