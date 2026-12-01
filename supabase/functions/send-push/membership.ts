// Whether a row's person may still hear about it, checked again as it is
// sent: someone who has left the event's group since the row was written
// gets nothing. As notify_people decides: an active membership of the
// event's group, or of any group for a row with no event.

import type { Membership } from "./store.ts";
import type { Notification } from "./types.ts";

export function stillMember(
  row: Notification,
  eventGroups: Map<string, string>,
  memberships: Membership[],
): boolean {
  const mine = memberships.filter((m) => m.user_id === row.user_id);
  if (row.event_id === null) return mine.length > 0;
  const group = eventGroups.get(row.event_id);
  return group !== undefined && mine.some((m) => m.group_id === group);
}
