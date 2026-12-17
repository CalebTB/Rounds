// The website's one write: web_create_event, called through the database's
// REST API (PostgREST) as the service role, with plain fetch. The key is only
// ever sent to SUPABASE_URL. The SQL function is granted to the service role
// alone; it makes the one-off as the host, within the web's limits.

import { StoreError } from "../guest/guest_store.ts";
import type { EventForm, HostForm } from "./shapes.ts";

export { StoreError };

/** What web_create_event returns: the event and its live link code. */
export type Made = { status: "made"; event_id: string; code: string };

export interface HostStore {
  create(hostId: string, host: HostForm, event: EventForm, address: string): Promise<Made>;
}

export class PostgrestHostStore implements HostStore {
  private readonly url: string;
  private readonly headers: Record<string, string>;

  constructor(supabaseUrl: string, serviceRoleKey: string, private readonly fetcher: typeof fetch = fetch) {
    this.url = `${supabaseUrl.replace(/\/+$/, "")}/rest/v1/rpc/web_create_event`;
    this.headers = { apikey: serviceRoleKey, "Content-Type": "application/json", Accept: "application/json" };
    // A legacy service_role JWT also goes as the bearer; a new secret key
    // (sb_secret_...) goes as apikey alone, as the guest function sends it.
    if (serviceRoleKey.split(".").length === 3) this.headers["Authorization"] = `Bearer ${serviceRoleKey}`;
  }

  async create(hostId: string, host: HostForm, event: EventForm, address: string): Promise<Made> {
    const response = await this.fetcher(this.url, {
      method: "POST",
      headers: this.headers,
      body: JSON.stringify({
        host_id: hostId,
        host_name: host.name,
        host_birth_month: host.birth_month,
        host_birth_day: host.birth_day,
        address,
        event_title: event.title,
        event_starts_at: event.starts_at,
        event_time_zone: event.time_zone,
        event_place_name: event.place_name,
        event_address: event.address,
        event_note: event.note,
        bring_list_on: event.bring_list_on,
        new_event_id: event.id,
      }),
    });
    if (!response.ok) {
      let code: string | null = null;
      try {
        const body = await response.json() as { code?: unknown };
        if (typeof body.code === "string" && body.code) code = body.code;
      } catch {
        // No JSON body: the status alone.
      }
      throw new StoreError("web_create_event", response.status, code);
    }
    return await response.json() as Made;
  }
}
