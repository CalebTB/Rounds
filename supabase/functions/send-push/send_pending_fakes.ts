// For the send_pending tests only: an in-memory database and a sender that
// records what it was handed, with a few rows and phones the tests share.

import type { Headcount } from "./buttons.ts";
import type { PushSender, SendResult } from "./sender.ts";
import type { Answer, GuestReach, Membership, PushStore } from "./store.ts";
import type { Device, Notification, Prefs, PushMessage } from "./types.ts";

export const EVENT_DATA = {
  title: "Holiday party",
  actor_name: "Marcus",
  starts_at: "2026-11-29T02:00:00Z",
  time_zone: "America/Chicago",
};

/** An in-memory database: the rows, who has which phones, who is in which group. */
export class FakeStore implements PushStore {
  pushed = new Set<string>();
  forgotten: string[] = [];
  groups = new Map([["e1", "g1"]]);
  members: Membership[] = [{ user_id: "ana", group_id: "g1" }, { user_id: "ben", group_id: "g1" }];
  rows: Notification[];
  phones: Device[];
  settings: Prefs[];
  constructor(rows: Notification[], phones: Device[], settings: Prefs[] = []) {
    this.rows = rows;
    this.phones = phones;
    this.settings = settings;
  }
  unpushedIds(limit: number) {
    return Promise.resolve(this.rows.filter((r) => !this.pushed.has(r.id)).slice(0, limit).map((r) => r.id));
  }
  claim(ids: string[]) {
    const won = this.rows.filter((r) => ids.includes(r.id) && !this.pushed.has(r.id));
    won.forEach((r) => this.pushed.add(r.id));
    return Promise.resolve(won);
  }
  devices(userIds: string[]) {
    return Promise.resolve(this.phones.filter((d) => userIds.includes(d.user_id)));
  }
  prefs(userIds: string[]) {
    return Promise.resolve(this.settings.filter((p) => userIds.includes(p.user_id)));
  }
  eventGroups(eventIds: string[]) {
    return Promise.resolve(new Map([...this.groups].filter(([id]) => eventIds.includes(id))));
  }
  circles = new Map<string, string>();
  circlePeople: { circle_id: string; user_id: string }[] = [];
  eventCircles(eventIds: string[]) {
    return Promise.resolve(new Map([...this.circles].filter(([id]) => eventIds.includes(id))));
  }
  circleMembers(circleIds: string[]) {
    return Promise.resolve(this.circlePeople.filter((m) => circleIds.includes(m.circle_id)));
  }
  answered: Answer[] = [];
  askedForAnswers: Array<[string[], string[]]> = [];
  answers(eventIds: string[], userIds: string[]) {
    this.askedForAnswers.push([eventIds, userIds]);
    return Promise.resolve(this.answered.filter((a) => eventIds.includes(a.event_id) && userIds.includes(a.user_id)));
  }
  memberships(userIds: string[]) {
    return Promise.resolve(this.members.filter((m) => userIds.includes(m.user_id)));
  }
  reach: GuestReach[] = [];
  guestReach(eventIds: string[]) {
    return Promise.resolve(this.reach.filter((r) => eventIds.includes(r.event_id)));
  }
  bodies = new Map<string, string>();
  askedForBodies: string[][] = [];
  messageBodies(messageIds: string[]) {
    this.askedForBodies.push(messageIds);
    return Promise.resolve(new Map([...this.bodies].filter(([id]) => messageIds.includes(id))));
  }
  minVersion: string | null = "1.6.0";
  askedForVersion = 0;
  crewPushesMinVersion() {
    this.askedForVersion++;
    return Promise.resolve(this.minVersion);
  }
  birthdayMinVersion: string | null = "1.7.0";
  askedForBirthdayVersion = 0;
  birthdayPlanMinVersion() {
    this.askedForBirthdayVersion++;
    return Promise.resolve(this.birthdayMinVersion);
  }
  photoMinVersion: string | null = "2.0.0";
  askedForPhotoVersion = 0;
  photoAskMinVersion() {
    this.askedForPhotoVersion++;
    return Promise.resolve(this.photoMinVersion);
  }
  passSplitMin: string | null = "2.0.0";
  askedForPassSplitVersion = 0;
  passSplitMinVersion() {
    this.askedForPassSplitVersion++;
    return Promise.resolve(this.passSplitMin);
  }
  buttonsMinVersion: string | null = "2.0.0";
  askedForButtonsVersion = 0;
  pushButtonsMinVersion() {
    this.askedForButtonsVersion++;
    return Promise.resolve(this.buttonsMinVersion);
  }
  cards = new Map<string, Headcount>();
  askedForHeadcounts: string[][] = [];
  headcounts(messageIds: string[]) {
    this.askedForHeadcounts.push(messageIds);
    return Promise.resolve(new Map([...this.cards].filter(([id]) => messageIds.includes(id))));
  }
  forgetToken(token: string) {
    this.forgotten.push(token);
    this.phones = this.phones.filter((d) => d.token !== token);
    return Promise.resolve();
  }
}

export class FakeSender implements PushSender {
  readonly name = "fake";
  sent: PushMessage[] = [];
  answer: (m: PushMessage) => SendResult;
  constructor(answer: (m: PushMessage) => SendResult = () => "sent") {
    this.answer = answer;
  }
  send(message: PushMessage) {
    this.sent.push(message);
    return Promise.resolve(this.answer(message));
  }
}

export function row(id: string, user: string, kind: string, extra: Record<string, unknown> = {}): Notification {
  return { id, user_id: user, kind, event_id: "e1", data: { ...EVENT_DATA, ...extra } };
}

export const ANA_EASTERN: Device = { token: "token-ana-eastern", user_id: "ana", platform: "ios", time_zone: "America/New_York" };
export const ANA_CENTRAL: Device = { token: "token-ana-central", user_id: "ana", platform: "android", time_zone: "America/Chicago" };
export const BEN: Device = { token: "token-ben", user_id: "ben", platform: "android", time_zone: "America/Chicago" };
