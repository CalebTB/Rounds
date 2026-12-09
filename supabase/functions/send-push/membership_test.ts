import { assertEquals } from "jsr:@std/assert@1";
import { inEventCircle, mutedFor, stillMember } from "./membership.ts";
import type { Notification } from "./types.ts";
import type { GuestReach } from "./store.ts";

const groups = new Map([["e1", "g1"]]);

function row(event_id: string | null): Notification {
  return { id: "n1", user_id: "ana", kind: "event_new", event_id, data: {} };
}

Deno.test("an active member of the event's group is told", () => {
  assertEquals(stillMember(row("e1"), groups, [{ user_id: "ana", group_id: "g1" }]), true);
});

Deno.test("someone who left the event's group is not, even while in another", () => {
  assertEquals(stillMember(row("e1"), groups, []), false);
  assertEquals(stillMember(row("e1"), groups, [{ user_id: "ana", group_id: "g2" }]), false);
  assertEquals(stillMember(row("e1"), groups, [{ user_id: "ben", group_id: "g1" }]), false);
});

Deno.test("an event that is gone tells nobody", () => {
  assertEquals(stillMember(row("e9"), groups, [{ user_id: "ana", group_id: "g1" }]), false);
});

Deno.test("a row with no event needs an active membership of any group", () => {
  assertEquals(stillMember(row(null), groups, [{ user_id: "ana", group_id: "g2" }]), true);
  assertEquals(stillMember(row(null), groups, []), false);
});

// Sprint 16: rows carry their group, and a group can be muted.

function inGroup(kind: string, group_id: string | null, actor_id: string | null = null): Notification {
  return { id: "n2", user_id: "ana", kind, event_id: null, actor_id, group_id, data: {} };
}

Deno.test("a row with a group needs an active membership of that group, not any", () => {
  assertEquals(stillMember(inGroup("balance_paid", "g1"), groups, [{ user_id: "ana", group_id: "g1" }]), true);
  assertEquals(stillMember(inGroup("balance_paid", "g1"), groups, [{ user_id: "ana", group_id: "g2" }]), false);
});

Deno.test("a row of a muted group is muted; another group's isn't", () => {
  const members = [
    { user_id: "ana", group_id: "g1", muted: true },
    { user_id: "ana", group_id: "g2", muted: false },
  ];
  assertEquals(mutedFor(inGroup("balance_nudge", "g1"), groups, members), true);
  assertEquals(mutedFor(inGroup("balance_nudge", "g2"), groups, members), false);
  assertEquals(mutedFor(row("e1"), groups, members), true, "a row from before, by its event's group");
  assertEquals(mutedFor(inGroup("balance_nudge", "g1"), groups, [{ user_id: "ana", group_id: "g1" }]), false,
    "muted missing reads as not muted");
});

Deno.test("a birthday is muted only when every group shared with the birthday person is", () => {
  const birthday = inGroup("birthday", "g1", "ben");
  const both = (g1: boolean, g2: boolean) => [
    { user_id: "ana", group_id: "g1", muted: g1 },
    { user_id: "ana", group_id: "g2", muted: g2 },
    { user_id: "ana", group_id: "g3", muted: false },
    { user_id: "ben", group_id: "g1" },
    { user_id: "ben", group_id: "g2" },
  ];
  assertEquals(mutedFor(birthday, groups, both(true, false)), false, "g2 still speaks for ben");
  assertEquals(mutedFor(birthday, groups, both(false, true)), false);
  assertEquals(mutedFor(birthday, groups, both(true, true)), true, "every shared group muted; g3 isn't shared");
});

Deno.test("a birthday with no shared group left falls back to its own group", () => {
  const birthday = inGroup("birthday", "g1", "ben");
  assertEquals(mutedFor(birthday, groups, [{ user_id: "ana", group_id: "g1", muted: true }]), true);
  assertEquals(mutedFor(birthday, groups, [{ user_id: "ana", group_id: "g1", muted: false }]), false);
});

// Sprint 16.5: an event made for a circle reaches only the people in it.
const circles = new Map([["e1", "c1"]]);
const climbers = [{ circle_id: "c1", user_id: "ana" }];

Deno.test("someone in the event's circle is told", () => {
  assertEquals(inEventCircle(row("e1"), circles, climbers), true);
});

Deno.test("someone taken out of the event's circle is not", () => {
  assertEquals(inEventCircle(row("e1"), circles, []), false);
  assertEquals(inEventCircle(row("e1"), circles, [{ circle_id: "c2", user_id: "ana" }]), false);
});

Deno.test("a group event and a row with no event pass the circle check", () => {
  assertEquals(inEventCircle(row("e2"), circles, []), true);
  assertEquals(inEventCircle(row(null), circles, []), true);
});

// Sprint 17: rows about a one-off, or for a guest, have no group.

const reach: GuestReach[] = [{ event_id: "e7", user_id: "ana", muted: false }];

Deno.test("someone who reaches the event outside its group is told; nobody else is", () => {
  assertEquals(stillMember(row("e7"), groups, [], reach), true);
  assertEquals(stillMember(row("e7"), groups, [], []), false, "a host or guest who left");
  assertEquals(stillMember({ ...row("e7"), user_id: "ben" }, groups, [], reach), false);
});

Deno.test("a guest passes the circle check of the event they reach", () => {
  const circles = new Map([["e7", "c1"]]);
  assertEquals(inEventCircle(row("e7"), circles, [], reach), true);
  assertEquals(inEventCircle(row("e7"), circles, [], []), false);
});

Deno.test("a guest's mute is their mute on the event", () => {
  assertEquals(mutedFor(row("e7"), groups, [], reach), false);
  assertEquals(mutedFor(row("e7"), groups, [], [{ event_id: "e7", user_id: "ana", muted: true }]), true);
});
