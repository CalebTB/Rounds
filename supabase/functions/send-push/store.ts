// What send-push reads and writes in the database. One interface, so the
// sending loop can be tested without one.

import type { Device, Notification, Prefs } from "./types.ts";

/**
 * An active membership: a memberships row with no left_at. muted: the
 * person muted the group (Sprint 16); missing reads as not muted.
 */
export type Membership = { user_id: string; group_id: string; muted?: boolean };

/** One person in one circle: a circle_members row (Sprint 16.5). */
export type CircleMember = { circle_id: string; user_id: string };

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

  /** Each event's group: event id to group id. */
  eventGroups(eventIds: string[]): Promise<Map<string, string>>;

  /** Each of [eventIds] made for a circle: event id to circle id. Group events aren't in it. */
  eventCircles(eventIds: string[]): Promise<Map<string, string>>;

  /** The people in [circleIds]. */
  circleMembers(circleIds: string[]): Promise<CircleMember[]>;

  /** The active memberships of [userIds], with muted. */
  memberships(userIds: string[]): Promise<Membership[]>;

  /**
   * The words of those of [messageIds] still in event_messages: message id
   * to body. A deleted message isn't there.
   */
  messageBodies(messageIds: string[]): Promise<Map<string, string>>;

  /** Deletes a phone's token that FCM says is dead. */
  forgetToken(token: string): Promise<void>;
}
