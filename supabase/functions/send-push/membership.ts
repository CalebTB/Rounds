// Whether a row's person may still hear about it, checked again as it is
// sent, and whether they have muted it.
//
// stillMember: someone who has left the row's group since it was written
// gets nothing. The row's group_id (Sprint 16), else as notify_people
// decided before it: an active membership of the event's group, or of any
// group for a row with no event.
//
// inEventCircle: a row about an event made for a circle goes only to the
// people still in that circle (Sprint 16.5). Someone taken out of it between
// the bell row and its push gets nothing. A row with no event, or about a
// group event, passes.
//
// mutedFor: a row of a group the person muted sends no push; the bell still
// has it. A birthday row is held back only when the person has muted every
// group they share with the birthday person (actor_id) (Caleb, Dec 6).
//
// nudgesOffFor: a nudge (rsvp_nudge, santa_nudge, poll_nudge, event_nudge)
// about an event of a group the person turned nudges down for sends no push
// (nudges-1); the database already writes them no bell row, so this holds
// back one sent before they turned them down. A balance nudge has no event:
// it is held back when they turned nudges down in every group they share
// with the sender (actor_id), as a birthday follows mutes.
//
// The always list (notify-1, always.ts) is checked between the two pairs:
// stillMember and inEventCircle hold back every row, a row on the list
// included; mutedFor and nudgesOffFor only hold back a row not on it. A
// mention, and a change or cancel of a plan the person said Going or Maybe
// to, get past the group's mute and the one-off's.
//
// One-offs and guests (Sprint 17): a row about an event, with no group,
// goes to someone who still reaches the event outside its group (reach,
// from event_guest_reach: a one-off's host, a claimed guest), as
// can_see_event says. Such a person passes the circle check, and their mute
// is their mute on that event.

import type { CircleMember, GuestReach, Membership } from "./store.ts";
import type { Notification } from "./types.ts";

export function stillMember(
  row: Notification,
  eventGroups: Map<string, string>,
  memberships: Membership[],
  reach: GuestReach[] = [],
): boolean {
  const mine = memberships.filter((m) => m.user_id === row.user_id);
  if (row.group_id) return mine.some((m) => m.group_id === row.group_id);
  if (row.event_id === null) return mine.length > 0;
  if (reachOf(row, reach)) return true;
  const group = eventGroups.get(row.event_id);
  return group !== undefined && mine.some((m) => m.group_id === group);
}

export function inEventCircle(
  row: Notification,
  eventCircles: Map<string, string>,
  circleMembers: CircleMember[],
  reach: GuestReach[] = [],
): boolean {
  if (row.event_id === null) return true;
  if (!row.group_id && reachOf(row, reach)) return true;
  const circle = eventCircles.get(row.event_id);
  if (circle === undefined) return true;
  return circleMembers.some((m) => m.circle_id === circle && m.user_id === row.user_id);
}

export function mutedFor(
  row: Notification,
  eventGroups: Map<string, string>,
  memberships: Membership[],
  reach: GuestReach[] = [],
): boolean {
  const mine = memberships.filter((m) => m.user_id === row.user_id);
  const guest = row.group_id ? undefined : reachOf(row, reach);
  if (guest) return guest.muted;
  if (row.kind === "birthday" && row.actor_id) {
    const theirs = new Set(
      memberships.filter((m) => m.user_id === row.actor_id).map((m) => m.group_id),
    );
    const shared = mine.filter((m) => theirs.has(m.group_id));
    if (shared.length > 0) return shared.every((m) => m.muted === true);
  }
  const group = row.group_id ?? (row.event_id === null ? undefined : eventGroups.get(row.event_id));
  if (group === undefined) return false;
  return mine.some((m) => m.group_id === group && m.muted === true);
}

/** The person's reach of the row's event outside its group, if any. */
function reachOf(row: Notification, reach: GuestReach[]): GuestReach | undefined {
  if (row.event_id === null) return undefined;
  return reach.find((r) => r.event_id === row.event_id && r.user_id === row.user_id);
}

const EVENT_NUDGES = new Set(["rsvp_nudge", "santa_nudge", "poll_nudge", "event_nudge"]);

export function nudgesOffFor(
  row: Notification,
  eventGroups: Map<string, string>,
  memberships: Membership[],
): boolean {
  const mine = memberships.filter((m) => m.user_id === row.user_id);
  if (row.kind === "balance_nudge") {
    if (!row.actor_id) return false;
    const theirs = new Set(
      memberships.filter((m) => m.user_id === row.actor_id).map((m) => m.group_id),
    );
    const shared = mine.filter((m) => theirs.has(m.group_id));
    return shared.length > 0 && shared.every((m) => m.nudges_off === true);
  }
  if (!EVENT_NUDGES.has(row.kind) || row.event_id === null) return false;
  const group = eventGroups.get(row.event_id);
  if (group === undefined) return false;
  return mine.some((m) => m.group_id === group && m.nudges_off === true);
}
