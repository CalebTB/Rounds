// PushStore over the database's REST API (PostgREST), as the service role.
// Plain fetch, no client library. The key is only ever sent to SUPABASE_URL.
//
// Claiming is one PATCH with pushed_at=is.null in its filter: Postgres
// locks each row it updates and, when another claim got there first,
// checks the filter again and skips it. So two overlapping wakes never
// both send a row, with no SQL function of our own.

import { type Headcount, PUSH_BUTTONS_MIN_VERSION_KEY } from "./buttons.ts";
import type { Answer, CircleMember, GuestReach, Membership, PushStore } from "./store.ts";
import type { Device, Notification, Prefs } from "./types.ts";
import {
  BIRTHDAY_PLAN_MIN_VERSION_KEY,
  CREW_PUSHES_MIN_VERSION_KEY,
  PASS_SPLIT_MIN_VERSION_KEY,
  PHOTO_ASK_MIN_VERSION_KEY,
} from "./versions.ts";

export class PostgrestStore implements PushStore {
  private readonly rest: string;
  private readonly headers: Record<string, string>;
  private readonly fetcher: typeof fetch;
  private readonly now: () => Date;

  constructor(supabaseUrl: string, serviceRoleKey: string, fetcher: typeof fetch = fetch, now = () => new Date()) {
    this.rest = `${supabaseUrl.replace(/\/+$/, "")}/rest/v1`;
    this.headers = { apikey: serviceRoleKey, "Content-Type": "application/json" };
    // A legacy service_role JWT also goes as the bearer; a new secret key
    // (sb_secret_...) goes as apikey alone.
    if (serviceRoleKey.split(".").length === 3) {
      this.headers["Authorization"] = `Bearer ${serviceRoleKey}`;
    }
    this.fetcher = fetcher;
    this.now = now;
  }

  async unpushedIds(limit: number): Promise<string[]> {
    const rows = await this.request<{ id: string }[]>(
      "GET",
      `notifications?select=id&pushed_at=is.null&order=created_at.asc,id.asc&limit=${limit}`,
    );
    return rows.map((row) => row.id);
  }

  claim(ids: string[]): Promise<Notification[]> {
    if (ids.length === 0) return Promise.resolve([]);
    return this.request<Notification[]>(
      "PATCH",
      `notifications?select=id,user_id,kind,event_id,actor_id,group_id,data&id=in.(${list(ids)})&pushed_at=is.null`,
      { pushed_at: this.now().toISOString() },
    );
  }

  devices(userIds: string[]): Promise<Device[]> {
    return this.inList<Device>("device_tokens?select=token,user_id,platform,time_zone,app_version", "user_id", userIds);
  }

  prefs(userIds: string[]): Promise<Prefs[]> {
    return this.inList<Prefs>(
      "notification_prefs?select=user_id,event_reminders,rsvp_nudges,chat_messages,balance_reminders",
      "user_id",
      userIds,
    );
  }

  async eventGroups(eventIds: string[]): Promise<Map<string, string>> {
    const rows = await this.inList<{ id: string; group_id: string | null }>(
      "events?select=id,group_id&group_id=not.is.null",
      "id",
      eventIds,
    );
    return new Map(rows.map((row) => [row.id, row.group_id as string]));
  }

  async eventCircles(eventIds: string[]): Promise<Map<string, string>> {
    const rows = await this.inList<{ id: string; circle_id: string }>(
      "events?select=id,circle_id&circle_id=not.is.null",
      "id",
      eventIds,
    );
    return new Map(rows.map((row) => [row.id, row.circle_id]));
  }

  circleMembers(circleIds: string[]): Promise<CircleMember[]> {
    return this.inList<CircleMember>("circle_members?select=circle_id,user_id", "circle_id", circleIds);
  }

  guestReach(eventIds: string[]): Promise<GuestReach[]> {
    if (eventIds.length === 0) return Promise.resolve([]);
    return this.request<GuestReach[]>("POST", "rpc/event_guest_reach", { event_ids: [...new Set(eventIds)] });
  }

  answers(eventIds: string[], userIds: string[]): Promise<Answer[]> {
    if (eventIds.length === 0 || userIds.length === 0) return Promise.resolve([]);
    return this.request<Answer[]>(
      "GET",
      `rsvps?select=event_id,user_id,response&event_id=in.(${list(eventIds)})&user_id=in.(${list(userIds)})`,
    );
  }

  memberships(userIds: string[]): Promise<Membership[]> {
    return this.inList<Membership>("memberships?select=user_id,group_id,muted,nudges_off&left_at=is.null", "user_id", userIds);
  }

  /** From the SQL function push_message_texts, which reads both chats and the cards (chat-2). */
  async messageBodies(messageIds: string[]): Promise<Map<string, string>> {
    if (messageIds.length === 0) return new Map();
    const rows = await this.request<{ id: string; body: string }[]>(
      "POST",
      "rpc/push_message_texts",
      { message_ids: [...new Set(messageIds)] },
    );
    return new Map(rows.map((row) => [row.id, row.body]));
  }

  crewPushesMinVersion(): Promise<string | null> {
    return this.configVersion(CREW_PUSHES_MIN_VERSION_KEY);
  }

  birthdayPlanMinVersion(): Promise<string | null> {
    return this.configVersion(BIRTHDAY_PLAN_MIN_VERSION_KEY);
  }

  photoAskMinVersion(): Promise<string | null> {
    return this.configVersion(PHOTO_ASK_MIN_VERSION_KEY);
  }

  passSplitMinVersion(): Promise<string | null> {
    return this.configVersion(PASS_SPLIT_MIN_VERSION_KEY);
  }

  pushButtonsMinVersion(): Promise<string | null> {
    return this.configVersion(PUSH_BUTTONS_MIN_VERSION_KEY);
  }

  async headcounts(messageIds: string[]): Promise<Map<string, Headcount>> {
    const rows = await this.inList<{ id: string; message_id: string; closed_at: string | null }>(
      "headcounts?select=id,message_id,closed_at",
      "message_id",
      messageIds,
    );
    return new Map(rows.map((row) => [row.message_id, { id: row.id, open: row.closed_at === null }]));
  }

  /** An app_config version: its value when it is a string, else null. */
  private async configVersion(key: string): Promise<string | null> {
    const rows = await this.request<{ value: unknown }[]>("GET", `app_config?select=value&key=eq.${key}`);
    const value = rows[0]?.value;
    return typeof value === "string" ? value : null;
  }

  async forgetToken(token: string): Promise<void> {
    await this.request("DELETE", `device_tokens?token=eq.${encodeURIComponent(token)}`);
  }

  private inList<T>(path: string, column: string, values: string[]): Promise<T[]> {
    if (values.length === 0) return Promise.resolve([]);
    return this.request<T[]>("GET", `${path}&${column}=in.(${list(values)})`);
  }

  private async request<T>(method: string, path: string, body?: unknown): Promise<T> {
    const headers = { ...this.headers };
    if (method === "PATCH") headers["Prefer"] = "return=representation";
    const response = await this.fetcher(`${this.rest}/${path}`, {
      method,
      headers,
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    if (!response.ok) {
      // The table and the status only: the URL may carry ids and tokens.
      await response.body?.cancel();
      throw new Error(`send-push: ${method} ${path.split("?")[0]} answered ${response.status}`);
    }
    if (method === "DELETE") {
      await response.body?.cancel();
      return undefined as T;
    }
    return await response.json() as T;
  }
}

/** Ids for an in.(...) filter. uuids need no quoting; each is encoded anyway. */
function list(values: string[]): string {
  return [...new Set(values)].map((value) => `"${encodeURIComponent(value)}"`).join(",");
}
