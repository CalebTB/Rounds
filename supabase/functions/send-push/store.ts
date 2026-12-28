// What send-push reads and writes in the database. One interface, so the
// sending loop can be tested without one.

import type { Headcount } from "./buttons.ts";
import type { Device, Notification, Prefs } from "./types.ts";

/**
 * An active membership: a memberships row with no left_at. muted: the
 * person muted the group (Sprint 16); missing reads as not muted.
 * nudges_off: the person turned nudges down for the group (nudges-1);
 * missing reads as on.
 */
export type Membership = { user_id: string; group_id: string; muted?: boolean; nudges_off?: boolean };

/** One person in one circle: a circle_members row (Sprint 16.5). */
export type CircleMember = { circle_id: string; user_id: string };

/**
 * Someone who reaches an event other than as a member of its group (Sprint
 * 17): a one-off's host who hasn't left it, or a guest who claimed their row
 * and hasn't left. muted: their mute on that event (events.host_muted or
 * event_guests.muted). From the SQL function event_guest_reach, which
 * follows can_see_event's rule.
 */
export type GuestReach = { event_id: string; user_id: string; muted: boolean };

/**
 * One person's answer to one event: an rsvps row (going, maybe or no). No
 * row means no answer. A one-off's host and a claimed guest answer in rsvps
 * too (Sprint 17). Read as a change or cancel is sent (notify-1), so the
 * always list (always.ts) goes by the answer at that moment.
 */
export type Answer = { event_id: string; user_id: string; response: string };

export interface PushStore {
  /** The ids of up to [limit] rows with no pushed_at, oldest first. */
  unpushedIds(limit: number): Promise<string[]>;

  /**
   * Sets pushed_at on those of [ids] that still have none, in one update,
   * and returns the rows it set. Two wakes claiming at once each get only
   * the rows they set, so a row is sent once.
   */
  claim(ids: string[]): Promise<Notification[]>;

  devices(userIds: string[]): Promise<Device[]>;
  prefs(userIds: string[]): Promise<Prefs[]>;

  /** Each event's group: event id to group id. A one-off (no group) isn't in it. */
  eventGroups(eventIds: string[]): Promise<Map<string, string>>;

  /** Each of [eventIds] made for a circle: event id to circle id. Group events aren't in it. */
  eventCircles(eventIds: string[]): Promise<Map<string, string>>;

  /** The people in [circleIds]. */
  circleMembers(circleIds: string[]): Promise<CircleMember[]>;

  /** Who reaches each of [eventIds] outside its group: a one-off's host, its claimed guests. */
  guestReach(eventIds: string[]): Promise<GuestReach[]>;

  /**
   * The answers in rsvps of [userIds] to [eventIds] (notify-1). Asked only
   * for a batch with a change or a cancel in it.
   */
  answers(eventIds: string[], userIds: string[]): Promise<Answer[]>;

  /** The active memberships of [userIds], with muted. */
  memberships(userIds: string[]): Promise<Membership[]>;

  /**
   * The words of those of [messageIds] still there, in an event chat or a
   * crew chat (chat-2): message id to its body, or for a headcount's or
   * poll's card its question. A deleted message isn't there.
   */
  messageBodies(messageIds: string[]): Promise<Map<string, string>>;

  /**
   * app_config's crew_pushes_min_app_version (chat-2): the first app version
   * that opens crew, headcount and poll pushes. Null when it isn't set.
   */
  crewPushesMinVersion(): Promise<string | null>;

  /**
   * app_config's birthday_plan_min_app_version (bday-1): the first app
   * version that opens the birthday plan's pushes. Null when it isn't set.
   */
  birthdayPlanMinVersion(): Promise<string | null>;

  /**
   * app_config's photo_ask_min_app_version (photos-2): the first app
   * version that opens an ask for photos. Null when it isn't set.
   */
  photoAskMinVersion(): Promise<string | null>;

  /**
   * app_config's pass_split_min_app_version (plus-3): the first app version
   * that opens the push about a split of the pass. Null when it isn't set.
   */
  passSplitMinVersion(): Promise<string | null>;

  /**
   * app_config's push_buttons_min_app_version (act-1): the first app
   * version that draws buttons on a push. Null when it isn't set.
   */
  pushButtonsMinVersion(): Promise<string | null>;

  /**
   * The headcounts whose cards are [messageIds] (act-1): message id to the
   * headcount's id and whether it is open. Asked only for a batch with a
   * headcount's push in it.
   */
  headcounts(messageIds: string[]): Promise<Map<string, Headcount>>;

  /** Deletes a phone's token that FCM says is dead. */
  forgetToken(token: string): Promise<void>;
}
