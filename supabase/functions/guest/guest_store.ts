// The guest page's data: the SQL functions for the web (guest_event,
// guest_answer, guest_claim_slot, guest_unclaim_slot; from Sprint 18
// guest_preview, guest_send_code, guest_check_code and account_send_code)
// and two shared limits from app_config, called through the database's REST API (PostgREST) as
// the service role, with plain fetch. The key is only ever sent to
// SUPABASE_URL. The SQL functions are granted to the service role alone.

export type Answer = "going" | "maybe" | "no";

/** What guest_event returns; the page reads it as it is. */
export type GuestPage = { status: "unknown" | "ended" } | {
  status: "live";
  event: Record<string, unknown>;
  counts: { going: number; maybe: number };
  guest: Record<string, unknown> | null;
  people: Record<string, unknown>[] | null;
  slots: Record<string, unknown>[] | null;
};

/** What guest_answer returns. */
export type AnswerResult =
  | { status: "unknown" | "ended" }
  // The event's end has passed: answers are closed. Not a miss.
  | { status: "over" }
  | { status: "saved"; guest_id: string; token: string };

/** What guest_preview returns: the event's name for a live link, else plain. */
export type Preview = { status: "live"; title: string } | { status: "plain" };

/** What guest_send_code and account_send_code return: the code to email. */
export type SentCode = { status: "sent"; email_code: string; event_title?: string };

/** What guest_check_code returns. */
export type CheckedCode = { status: "proven" | "wrong_code" };

/** The app_config values the form needs: the name's length, the plus-ones. */
export type Limits = { name_max_length: number; plus_ones_max: number };

/**
 * A refusal or failure from the database. code is the SQLSTATE PostgREST
 * reports ("RD052", "23514"), or null when the answer had none.
 */
export class StoreError extends Error {
  constructor(readonly fn: string, readonly status: number, readonly code: string | null) {
    super(`rpc ${fn} answered ${status}${code ? ` ${code}` : ""}`);
  }
}

export interface GuestStore {
  event(code: string, token: string | null, address: string): Promise<GuestPage>;
  answer(
    code: string,
    token: string | null,
    name: string,
    answer: Answer,
    plusOnes: number,
    address: string,
  ): Promise<AnswerResult>;
  claim(code: string, token: string, slotId: string): Promise<void>;
  unclaim(code: string, token: string, slotId: string): Promise<void>;
  limits(): Promise<Limits>;
  preview(code: string): Promise<Preview>;
  sendCode(code: string, token: string, email: string, address: string): Promise<SentCode>;
  checkCode(code: string, token: string, email: string, emailCode: string, address: string): Promise<CheckedCode>;
  accountCode(accountId: string, email: string, address: string): Promise<SentCode>;
}

const LIMIT_KEYS = { name_max_length: "guest_name_max_length", plus_ones_max: "plus_ones_max" } as const;

export class PostgrestGuestStore implements GuestStore {
  private readonly base: string;
  private readonly headers: Record<string, string>;
  private readonly fetcher: typeof fetch;

  constructor(supabaseUrl: string, serviceRoleKey: string, fetcher: typeof fetch = fetch) {
    this.base = `${supabaseUrl.replace(/\/+$/, "")}/rest/v1`;
    this.headers = { apikey: serviceRoleKey, "Content-Type": "application/json", Accept: "application/json" };
    // A legacy service_role JWT also goes as the bearer; a new secret key
    // (sb_secret_...) goes as apikey alone. As send-push's PostgrestStore.
    if (serviceRoleKey.split(".").length === 3) {
      this.headers["Authorization"] = `Bearer ${serviceRoleKey}`;
    }
    this.fetcher = fetcher;
  }

  async event(code: string, token: string | null, address: string): Promise<GuestPage> {
    return await this.rpc("guest_event", { code, guest_token: token, address }) as GuestPage;
  }

  async answer(
    code: string,
    token: string | null,
    name: string,
    answer: Answer,
    plusOnes: number,
    address: string,
  ): Promise<AnswerResult> {
    return await this.rpc("guest_answer", {
      code,
      guest_token: token,
      name,
      answer,
      plus_ones: plusOnes,
      address,
    }) as AnswerResult;
  }

  async claim(code: string, token: string, slotId: string): Promise<void> {
    await this.rpc("guest_claim_slot", { code, guest_token: token, slot_id: slotId });
  }

  async unclaim(code: string, token: string, slotId: string): Promise<void> {
    await this.rpc("guest_unclaim_slot", { code, guest_token: token, slot_id: slotId });
  }

  async preview(code: string): Promise<Preview> {
    return await this.rpc("guest_preview", { code }) as Preview;
  }

  async sendCode(code: string, token: string, email: string, address: string): Promise<SentCode> {
    return await this.rpc("guest_send_code", { code, guest_token: token, email, address }) as SentCode;
  }

  async checkCode(
    code: string,
    token: string,
    email: string,
    emailCode: string,
    address: string,
  ): Promise<CheckedCode> {
    return await this.rpc("guest_check_code", {
      code,
      guest_token: token,
      email,
      email_code: emailCode,
      address,
    }) as CheckedCode;
  }

  async accountCode(accountId: string, email: string, address: string): Promise<SentCode> {
    return await this.rpc("account_send_code", { account_id: accountId, email, address }) as SentCode;
  }

  async limits(): Promise<Limits> {
    const keys = Object.values(LIMIT_KEYS).join(",");
    const response = await this.fetcher(`${this.base}/app_config?select=key,value&key=in.(${keys})`, {
      headers: this.headers,
    });
    if (!response.ok) throw await this.failure("app_config", response);
    const rows = await response.json() as Array<{ key: string; value: unknown }>;
    const value = (key: string): number => {
      const found = Number(rows.find((row) => row.key === key)?.value);
      if (!Number.isInteger(found)) throw new StoreError("app_config", 200, null);
      return found;
    };
    return {
      name_max_length: value(LIMIT_KEYS.name_max_length),
      plus_ones_max: value(LIMIT_KEYS.plus_ones_max),
    };
  }

  private async rpc(fn: string, args: Record<string, unknown>): Promise<unknown> {
    const response = await this.fetcher(`${this.base}/rpc/${fn}`, {
      method: "POST",
      headers: this.headers,
      body: JSON.stringify(args),
    });
    if (!response.ok) throw await this.failure(fn, response);
    const text = await response.text();
    return text ? JSON.parse(text) : null;
  }

  /** The SQLSTATE only: never the arguments, which hold the token, the email and the address. */
  private async failure(fn: string, response: Response): Promise<StoreError> {
    let code: string | null = null;
    try {
      const body = await response.json() as { code?: unknown };
      if (typeof body.code === "string" && body.code) code = body.code;
    } catch {
      // No JSON body: the status alone.
    }
    return new StoreError(fn, response.status, code);
  }
}
