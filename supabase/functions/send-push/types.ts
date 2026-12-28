// The shapes send-push reads from the database and hands to a sender.
// Column names are the create_pushes migration's.

/** A claimed row of public.notifications. */
export type Notification = {
  id: string;
  user_id: string;
  kind: string;
  event_id: string | null;
  /** Who did it, or null: a balance nudge's push names them (Sprint 10). */
  actor_id?: string | null;
  /** The group it belongs to (Sprint 16); null on a row from before. */
  group_id?: string | null;
  data: Record<string, unknown>;
};

/** A row of public.device_tokens: one phone that can get pushes. */
export type Device = {
  token: string;
  user_id: string;
  platform: string;
  time_zone: string;
  /**
   * The app's version, major.minor.patch (chat-2); null or missing for a
   * build before 1.6.0, which doesn't send it.
   */
  app_version?: string | null;
};

/** The switches of public.notification_prefs that gate a push. */
export type Prefs = {
  user_id: string;
  event_reminders: boolean;
  rsvp_nudges: boolean;
  chat_messages: boolean;
  balance_reminders: boolean;
};

/** What a push says. */
export type Words = { title: string; body: string };

/** One push to one phone. */
export type PushMessage = {
  token: string;
  platform: string;
  title: string;
  body: string;
  /**
   * The push data's keys, the same as the app's PushTarget reads: a new
   * cost adds its expense_id, a balance nudge who nudged (actor_id), so a
   * tap opens the cost, or Settle up with them (Sprint 10); a split of the
   * pass both, its actor_id the buyer (plus-3). Every row's
   * group_id, so the tap opens that group (Sprint 16). A reaction's or a
   * mention's message_id, so the tap opens at that message (chat-1). A crew
   * chat's push (crew_message, and a reaction or mention with no event_id)
   * carries group_id and no event_id: the tap opens that group's crew chat
   * (chat-2). A birthday plan's push (bday-1) carries its plan_id and
   * group_id, and no event_id: the tap opens the plan, or for the card
   * Home with the envelope up. A push with buttons (act-1, buttons.ts)
   * adds buttons (which ones), user_id (who it was sent to), subject (the
   * plan's name or the headcount's question), when (a plan's start, as
   * this phone's push writes it) and, for a headcount, its headcount_id.
   */
  data: {
    kind: string;
    event_id?: string;
    notification_id: string;
    expense_id?: string;
    actor_id?: string;
    group_id?: string;
    message_id?: string;
    plan_id?: string;
    buttons?: string;
    user_id?: string;
    subject?: string;
    when?: string;
    headcount_id?: string;
  };
};
