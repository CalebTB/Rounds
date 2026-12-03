// The calendar feed's data: what the SQL function calendar_feed(token)
// returns, and where it comes from. PostgrestFeedStore calls it through the
// database's REST API (PostgREST) as the service role, with plain fetch.
// The key is only ever sent to SUPABASE_URL.

export type FeedEvent = {
  id: string;
  title: string;
  note: string | null;
  place_name: string | null;
  address: string | null;
  /** A timed event. Exactly one of starts_at and starts_on is set. */
  starts_at: string | null;
  /** An all-day event, YYYY-MM-DD. */
  starts_on: string | null;
  ends_at: string;
  time_zone: string;
  updated_at: string;
};

export type FeedBirthday = {
  person_id: string;
  display_name: string;
  birth_month: number;
  birth_day: number;
};

export type Feed = {
  display_name: string;
  events: FeedEvent[];
  birthdays: FeedBirthday[];
};

export interface FeedStore {
  /** The feed for a link's token, or null for an unknown or replaced token. */
  feed(token: string): Promise<Feed | null>;
}

export class PostgrestFeedStore implements FeedStore {
  private readonly rpc: string;
  private readonly headers: Record<string, string>;
  private readonly fetcher: typeof fetch;

  constructor(supabaseUrl: string, serviceRoleKey: string, fetcher: typeof fetch = fetch) {
    this.rpc = `${supabaseUrl.replace(/\/+$/, "")}/rest/v1/rpc/calendar_feed`;
    this.headers = { apikey: serviceRoleKey, "Content-Type": "application/json", Accept: "application/json" };
    // A legacy service_role JWT also goes as the bearer; a new secret key
    // (sb_secret_...) goes as apikey alone. As send-push's PostgrestStore.
    if (serviceRoleKey.split(".").length === 3) {
      this.headers["Authorization"] = `Bearer ${serviceRoleKey}`;
    }
    this.fetcher = fetcher;
  }

  async feed(token: string): Promise<Feed | null> {
    const response = await this.fetcher(this.rpc, {
      method: "POST",
      headers: this.headers,
      body: JSON.stringify({ token }),
    });
    if (!response.ok) {
      // The status only: never the token.
      await response.body?.cancel();
      throw new Error(`ics: rpc calendar_feed answered ${response.status}`);
    }
    return await response.json() as Feed | null;
  }
}
