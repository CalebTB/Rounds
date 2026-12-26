// The one write: record_plus_transaction, called through the database's
// REST API (PostgREST) as the service role, with plain fetch. The key is
// only ever sent to SUPABASE_URL. The SQL function is granted to the
// service role alone. It hands the pass to record_plus_notice, which holds
// every rule about what a transaction does to a pass, answers what that
// answered, and keeps what Apple charged (plus-3).

import type { PassNotice } from "./notice.ts";

/** What record_plus_transaction returns: record_plus_notice's own answer. */
export type Recorded = "recorded" | "noted" | "stale" | "unknown_token" | "unknown_product";
const RECORDED: readonly string[] = ["recorded", "noted", "stale", "unknown_token", "unknown_product"];

/** The database refused or couldn't be reached. status is PostgREST's, or 0. */
export class StoreError extends Error {
  constructor(readonly status: number, readonly code: string | null) {
    super(`rpc record_plus_transaction answered ${status}${code ? ` ${code}` : ""}`);
  }
}

export interface PassStore {
  record(notice: PassNotice): Promise<Recorded>;
}

export class PostgrestPassStore implements PassStore {
  private readonly url: string;
  private readonly headers: Record<string, string>;

  constructor(supabaseUrl: string, serviceRoleKey: string, private readonly fetcher: typeof fetch = fetch) {
    this.url = `${supabaseUrl.replace(/\/+$/, "")}/rest/v1/rpc/record_plus_transaction`;
    this.headers = { apikey: serviceRoleKey, "Content-Type": "application/json", Accept: "application/json" };
    // A legacy service_role JWT also goes as the bearer; a new secret key
    // (sb_secret_...) goes as apikey alone, as the guest function sends it.
    if (serviceRoleKey.split(".").length === 3) this.headers["Authorization"] = `Bearer ${serviceRoleKey}`;
  }

  async record(notice: PassNotice): Promise<Recorded> {
    let response: Response;
    try {
      response = await this.fetcher(this.url, { method: "POST", headers: this.headers, body: JSON.stringify(notice) });
    } catch {
      throw new StoreError(0, null);
    }
    if (!response.ok) {
      let code: string | null = null;
      try {
        const body = await response.json() as { code?: unknown };
        if (typeof body.code === "string" && body.code) code = body.code;
      } catch {
        // No JSON body: the status alone.
      }
      throw new StoreError(response.status, code);
    }
    const outcome: unknown = await response.json().catch(() => null);
    if (typeof outcome !== "string" || !RECORDED.includes(outcome)) throw new StoreError(response.status, null);
    return outcome as Recorded;
  }
}
