import { assertEquals } from "jsr:@std/assert@1";
import pushWords from "./push_words.json" with { type: "json" };
import type { Notification } from "./types.ts";
import { dollars, fill, wordsFor, wordsKey } from "./words.ts";

const EVENT = {
  title: "Holiday party",
  actor_name: "Marcus",
  starts_at: "2026-11-29T02:00:00Z",
  time_zone: "America/Chicago",
};

function row(kind: string, extra: Record<string, unknown> = {}): Notification {
  return { id: "n1", user_id: "u1", kind, event_id: "e1", data: { ...EVENT, ...extra } };
}

const EASTERN = "America/New_York";

Deno.test("Done when: the reminder for an 8 PM Central event reads 9 PM on an Eastern phone", () => {
  assertEquals(wordsFor(row("reminder", { lead: "day" }), EASTERN), {
    title: "Holiday party",
    body: "It’s tomorrow. Sat, Nov 28 · 9 PM.",
  });
});

Deno.test("every kind reads in the house voice", () => {
  const body = (r: Notification) => wordsFor(r, EASTERN)?.body;
  assertEquals(body(row("event_new")), "Marcus invited you. Sat, Nov 28 · 9 PM.");
  assertEquals(body(row("event_changed", { changed: ["time"] })), "Marcus moved it to Sat, Nov 28 · 9 PM.");
  assertEquals(body(row("event_changed", { changed: ["place"] })), "Marcus changed the place. Sat, Nov 28 · 9 PM.");
  assertEquals(
    body(row("event_changed", { changed: ["time", "place"] })),
    "Marcus moved it to Sat, Nov 28 · 9 PM and changed the place.",
  );
  assertEquals(body(row("event_cancelled")), "Marcus cancelled it.");
  assertEquals(body(row("rsvp_nudge")), "Marcus nudged you to reply. Sat, Nov 28 · 9 PM.");
  assertEquals(body(row("santa_nudge")), "Marcus nudged you about Secret Santa. Are you in?");
  assertEquals(body(row("santa_drawn")), "Names are drawn for Secret Santa. See who you got.");
  assertEquals(body(row("reminder", { lead: "week" })), "A week to go. Sat, Nov 28 · 9 PM.");
  assertEquals(body(row("reminder", { lead: "hours" })), "Starts in 2 hours. Sat, Nov 28 · 9 PM.");
});

// A poll's rows, as the database writes them: no day before the pick.
const POLL = { title: "Game night", actor_name: "Sam", time_zone: "America/Chicago" };

function pollRow(kind: string, extra: Record<string, unknown> = {}): Notification {
  return { id: "n2", user_id: "u1", kind, event_id: "e2", data: { ...POLL, ...extra } };
}

Deno.test("a new poll and a nudge to vote read without a day", () => {
  assertEquals(wordsFor(pollRow("poll_new"), EASTERN), {
    title: "Game night",
    body: "Sam wants to find a date. Which days work for you?",
  });
  assertEquals(wordsFor(pollRow("poll_nudge"), EASTERN), {
    title: "Game night",
    body: "Sam nudged you to vote. Which days work for you?",
  });
});

Deno.test("Done when: a day picked at 8 PM Central reads 9 PM on an Eastern phone", () => {
  // Saturday, Dec 5, 2026, 8 PM Central is 02:00 UTC on the 6th.
  const picked = pollRow("poll_picked", { starts_at: "2026-12-06T02:00:00Z" });
  assertEquals(wordsFor(picked, EASTERN), { title: "Game night", body: "Sam set the date. Sat, Dec 5 · 9 PM." });
  assertEquals(wordsFor(picked, "America/Chicago")?.body, "Sam set the date. Sat, Dec 5 · 8 PM.");
});

Deno.test("a day picked from a poll with no time reads its day alone", () => {
  const picked = pollRow("poll_picked", { starts_on: "2026-12-05" });
  assertEquals(wordsFor(picked, "Pacific/Auckland")?.body, "Sam set the date. Sat, Dec 5.");
});

Deno.test("a pick with no day in its row isn't written", () => {
  assertEquals(wordsFor(pollRow("poll_picked"), EASTERN), null);
});

Deno.test("a friend's birthday names them, with no event, no year and no age", () => {
  // Sprint 8: a birthday row has no event; its data is the birthday person's
  // first name and the year it's for.
  const birthday: Notification = {
    id: "b1", user_id: "u1", kind: "birthday", event_id: null,
    data: { actor_name: "Priya", year: 2026 },
  };
  assertEquals(wordsFor(birthday, EASTERN), {
    title: "Priya’s birthday",
    body: "Priya’s birthday is a week from today.",
  });
  assertEquals(wordsFor({ ...birthday, data: { year: 2026 } }, EASTERN), null);
});

Deno.test("a chat message is titled with the event and says who wrote what", () => {
  // Sprint 9: one push per message, from the row chatPushes makes.
  const chat = row("chat_message", { actor_name: "Priya", message: "Who's bringing {pie}?" });
  assertEquals(wordsFor(chat, EASTERN), { title: "Holiday party", body: "Priya: Who's bringing {pie}?" });
  assertEquals(wordsFor(row("chat_message", { actor_name: "Priya" }), EASTERN), null);
});

Deno.test("a reaction says who reacted how to your message, and a mention who mentioned you", () => {
  // chat-1: the message's words come from messagePushes, as for a chat message.
  const love = row("chat_reaction", { actor_name: "Priya", reaction: "love", message: "Pie?" });
  assertEquals(wordsFor(love, EASTERN), { title: "Holiday party", body: "Priya loved: Pie?" });
  const haha = row("chat_reaction", { actor_name: "Priya", reaction: "haha", message: "Pie?" });
  assertEquals(wordsFor(haha, EASTERN), { title: "Holiday party", body: "Priya laughed at: Pie?" });
  assertEquals(wordsFor(row("chat_reaction", { actor_name: "Priya", reaction: "heart", message: "Pie?" }), EASTERN), null);
  // limits-1: any emoji, from a group with Rounds+, is in the words itself.
  const pie = row("chat_reaction", { actor_name: "Sam", reaction: "🥧", message: "I’ll bring the pie." });
  assertEquals(wordsFor(pie, EASTERN), { title: "Holiday party", body: "Sam reacted 🥧: I’ll bring the pie." });
  for (const one of ["❤️", "❤", "👍🏽", "👨‍👩‍👧‍👦", "🇺🇸", "1️⃣", "🏴󠁧󠁢󠁥󠁮󠁧󠁿"]) {
    const given = row("chat_reaction", { actor_name: "Sam", reaction: one, message: "Pie?" });
    assertEquals(wordsFor(given, EASTERN), { title: "Holiday party", body: `Sam reacted ${one}: Pie?` });
  }
  for (const other of ["a", "ok 👍", "", 7, null, "👍".repeat(30)]) {
    assertEquals(wordsFor(row("chat_reaction", { actor_name: "Sam", reaction: other, message: "Pie?" }), EASTERN), null);
  }
  const mention = row("chat_mention", { actor_name: "Priya", message: "Jordan, plates?" });
  assertEquals(wordsFor(mention, EASTERN), { title: "Holiday party", body: "Priya mentioned you: Jordan, plates?" });
  assertEquals(wordsFor(row("chat_mention", { actor_name: "Priya" }), EASTERN), null);
});

Deno.test("a crew chat's push is titled with the group's name (chat-2)", () => {
  const crew = (kind: string, extra: Record<string, unknown>): Notification => ({
    id: "n1", user_id: "u1", kind, event_id: null, group_id: "g1",
    data: { group_name: "The Usuals", actor_name: "Priya", ...extra },
  });
  assertEquals(wordsFor(crew("crew_message", { message: "Lake?" }), EASTERN), {
    title: "The Usuals", body: "Priya: Lake?",
  });
  assertEquals(wordsFor(crew("crew_message", { card: "headcount", message: "Lake day Saturday?" }), EASTERN), {
    title: "The Usuals", body: "Priya asked who’s free: Lake day Saturday?",
  });
  assertEquals(wordsFor(crew("crew_message", { card: "poll", message: "Which pie?" }), EASTERN), {
    title: "The Usuals", body: "Priya started a poll: Which pie?",
  });
  assertEquals(wordsFor(crew("chat_reaction", { reaction: "love", message: "Lake?" }), EASTERN), {
    title: "The Usuals", body: "Priya loved: Lake?",
  });
  assertEquals(wordsFor(crew("chat_mention", { message: "Jordan?" }), EASTERN), {
    title: "The Usuals", body: "Priya mentioned you: Jordan?",
  });
  assertEquals(wordsFor(crew("crew_message", { card: "sticker", message: "?" }), EASTERN), null,
    "a card this build doesn't know has no words");
  assertEquals(wordsFor(crew("crew_message", { group_name: "", message: "Lake?" }), EASTERN), null);
});

Deno.test("a poll in an event chat is titled with the event (chat-2); a headcount there has no words", () => {
  assertEquals(wordsFor(row("chat_message", { actor_name: "Priya", card: "poll", message: "Which pie?" }), EASTERN), {
    title: "Holiday party", body: "Priya started a poll: Which pie?",
  });
  assertEquals(wordsKey(row("chat_message", { card: "headcount" })), null);
  assertEquals(wordsFor(row("chat_message", { group_name: "The Usuals", title: undefined, actor_name: "Priya", message: "Hi" }), EASTERN),
    null, "an event's row never takes a group's name for its title");
});

Deno.test("each of the six reactions has its words", () => {
  for (const reaction of ["like", "love", "dislike", "haha", "wow", "question"]) {
    const words = wordsFor(row("chat_reaction", { actor_name: "Priya", reaction, message: "Pie?" }), EASTERN);
    assertEquals(words?.title, "Holiday party", reaction);
  }
});

Deno.test("a new cost names the payer, the cost, what it was for and your share", () => {
  // Sprint 10: amounts arrive in cents, never written out.
  const cost = row("expense_new", {
    actor_name: "Sam", expense_id: "x1", amount_cents: 9600, share_cents: 1600, note: "Groceries",
  });
  assertEquals(wordsFor(cost, EASTERN), {
    title: "Holiday party",
    body: "Sam added $96 for Groceries. Your share is $16.",
  });
  assertEquals(
    wordsFor(row("expense_new", { actor_name: "Sam", amount_cents: 1000, share_cents: 333, note: "Ice" }), EASTERN)
      ?.body,
    "Sam added $10 for Ice. Your share is $3.33.",
  );
  assertEquals(wordsFor(row("expense_new", { actor_name: "Sam", amount_cents: 9600, note: "Ice" }), EASTERN), null);
});

// A mark or a nudge spans events, so its row has none.
function moneyRow(kind: string, data: Record<string, unknown>): Notification {
  return { id: "m1", user_id: "u1", kind, event_id: null, data };
}

Deno.test("marked paid reads from the side of the person told", () => {
  const byDebtor = moneyRow("balance_paid", {
    actor_name: "Jordan", side: "debtor", amount_cents: 1800, share_count: 1,
    paid_at: "2026-12-01T10:00:00.123456Z",
  });
  assertEquals(wordsFor(byDebtor, EASTERN), {
    title: "Jordan paid you back",
    body: "Jordan marked the $18 they owed you as paid.",
  });
  const byCreditor = moneyRow("balance_paid", { actor_name: "Sam", side: "creditor", amount_cents: 633 });
  assertEquals(wordsFor(byCreditor, EASTERN), {
    title: "Sam marked it paid",
    body: "Sam marked the $6.33 you owed them as paid.",
  });
  assertEquals(wordsKey(moneyRow("balance_paid", { side: "nobody" })), null);
  assertEquals(wordsFor(moneyRow("balance_paid", { actor_name: "Sam", amount_cents: 633 }), EASTERN), null);
});

Deno.test("a balance nudge says who and how much", () => {
  assertEquals(wordsFor(moneyRow("balance_nudge", { actor_name: "Sam", amount_cents: 123456 }), EASTERN), {
    title: "Sam nudged you",
    body: "You owe Sam $1,234.56. Pay them back when you can.",
  });
  assertEquals(wordsFor(moneyRow("balance_nudge", { actor_name: "Sam" }), EASTERN), null);
});

Deno.test("dollars writes whole cents as the money screens do", () => {
  assertEquals(dollars(0), "$0");
  assertEquals(dollars(5), "$0.05");
  assertEquals(dollars(1800), "$18");
  assertEquals(dollars(1850), "$18.50");
  assertEquals(dollars(1000000), "$10,000");
  assertEquals(dollars(123456789), "$1,234,567.89");
  assertEquals(dollars(-1), null);
  assertEquals(dollars(1.5), null);
  assertEquals(dollars("1800"), null);
  assertEquals(dollars(undefined), null);
});

Deno.test("a day with no time reads its day alone", () => {
  const dayOnly = row("reminder", { lead: "week", starts_at: undefined, starts_on: "2026-12-12" });
  assertEquals(wordsFor(dayOnly, EASTERN)?.body, "A week to go. Sat, Dec 12.");
});

Deno.test("the title is the event's title", () => {
  assertEquals(wordsFor(row("event_cancelled"), EASTERN)?.title, "Holiday party");
});

Deno.test("kinds and details this build doesn't know have no words", () => {
  assertEquals(wordsKey(row("not_a_kind")), null);
  assertEquals(wordsKey(row("event_changed", { changed: [] })), null);
  assertEquals(wordsKey(row("reminder", { lead: "month" })), null);
  assertEquals(wordsFor(row("not_a_kind"), EASTERN), null);
});

Deno.test("a row missing a word it needs isn't written", () => {
  assertEquals(wordsFor(row("event_new", { actor_name: undefined }), EASTERN), null);
  assertEquals(wordsFor(row("reminder", { lead: "day", title: "" }), EASTERN), null);
});

Deno.test("the photo ask says last night only for an event that started in the evening (photos-2)", () => {
  assertEquals(wordsFor(row("photo_ask", { night: true }), EASTERN), {
    title: "Holiday party",
    body: "Got photos from last night? Add them for everyone.",
  });
  const yesterday = "Got photos from yesterday? Add them for everyone.";
  assertEquals(wordsFor(row("photo_ask", { night: false }), EASTERN)?.body, yesterday);
  assertEquals(wordsFor(row("photo_ask"), EASTERN)?.body, yesterday);
});

Deno.test("every key a row can need is in push_words.json", () => {
  const keys = [
    "pushEventNew", "pushEventChangedTime", "pushEventChangedPlace", "pushEventChangedTimeAndPlace",
    "pushEventCancelled", "pushRsvpNudge", "pushSantaNudge", "pushSantaDrawn",
    "pushReminderWeek", "pushReminderDay", "pushReminderHours",
    "pushPollNew", "pushPollNudge", "pushPollPicked", "pushBirthday", "pushChatMessage",
    "pushExpenseNew", "pushBalancePaidByDebtor", "pushBalancePaidByCreditor", "pushBalanceNudge",
    "pushCrewMessage", "pushCrewHeadcount", "pushChatPoll",
    "pushBirthdayHeadsUp", "pushBirthdayLastCall", "pushBirthdayCard", "pushBirthdayCardUpdate",
    "pushBirthdayToday", "pushBirthdayTodayCard", "pushBirthdayTodayCardOne",
    "pushChatReactionEmoji", "pushPhotoAsk", "pushPhotoAskDay", "pushPassSplit",
  ];
  const words: Record<string, string> = pushWords.words;
  for (const key of keys) {
    assertEquals(typeof words[`${key}Title`], "string", `${key}Title`);
    assertEquals(typeof words[`${key}Body`], "string", `${key}Body`);
  }
});

Deno.test("fill puts each value in its place, and refuses a missing one", () => {
  assertEquals(fill("{name} moved {title}.", { name: "Jordan", title: "Game night" }), "Jordan moved Game night.");
  assertEquals(fill("{name} moved it.", { name: null }), null);
  assertEquals(fill(undefined, {}), null);
  assertEquals(fill("No placeholders.", {}), "No placeholders.");
});

Deno.test("a thing taken off the bring list names the host and the thing (Sprint 12)", () => {
  assertEquals(wordsFor(row("slot_removed", { actor_name: "Jordan", label: "Turkey" }), EASTERN), {
    title: "Holiday party",
    body: "Jordan took Turkey off the bring list.",
  });
  assertEquals(wordsFor(row("slot_removed", { actor_name: "Jordan" }), EASTERN), null);
});

Deno.test("a web guest's answer names the guest and the event (Sprint 17)", () => {
  assertEquals(wordsFor(row("guest_answered", { actor_name: "Pat", answer: "going" }), EASTERN), {
    title: "Holiday party",
    body: "Pat is going.",
  });
  assertEquals(wordsFor(row("guest_answered", { actor_name: "Pat", answer: "maybe" }), EASTERN)?.body,
    "Pat might come.");
  assertEquals(wordsFor(row("guest_answered", { actor_name: "Pat", answer: "no" }), EASTERN)?.body,
    "Pat can't make it.");
  assertEquals(wordsFor(row("guest_answered", { actor_name: "Pat", answer: "sure" }), EASTERN), null);
});

Deno.test("the birthday plan's pushes are written from their rows (bday-1)", () => {
  const plan = (kind: string, data: Record<string, unknown>): Notification => ({
    id: "p", user_id: "u1", kind, event_id: null, data: { actor_name: "Priya", plan_id: "p1", ...data },
  });
  assertEquals(wordsKey(plan("birthday_heads_up", {})), "pushBirthdayHeadsUp");
  assertEquals(wordsKey(plan("birthday_last_call", {})), "pushBirthdayLastCall");
  assertEquals(wordsKey(plan("birthday_card", {})), "pushBirthdayCard");
  assertEquals(wordsKey(plan("birthday_today", {})), "pushBirthdayToday");
  assertEquals(wordsKey(plan("birthday_today", { sent: true, note_count: 1 })), "pushBirthdayTodayCardOne");
  assertEquals(wordsKey(plan("birthday_today", { sent: true, note_count: 3 })), "pushBirthdayTodayCard");
  assertEquals(wordsKey(plan("birthday_today", { sent: true })), "pushBirthdayToday", "no readable count: no card sentence");
  assertEquals(wordsFor(plan("birthday_last_call", { signed_count: 0, group_size: 4 }), EASTERN), {
    title: "Priya’s card goes out tomorrow",
    body: "0 of 4 have signed. Add yours before it goes.",
  });
  assertEquals(wordsFor(plan("birthday_last_call", { signed_count: "5", group_size: 7 }), EASTERN), null);
  const card = { id: "c", user_id: "u1", kind: "birthday_card", event_id: null, data: { person_name: "Ana", group_name: "The Usuals" } };
  assertEquals(wordsFor(card, EASTERN, undefined, "pushBirthdayCardUpdate"), {
    title: "Happy birthday, Ana",
    body: "The Usuals signed a card for you. Update Rounds to open it.",
  });
  assertEquals(wordsFor({ ...card, data: { person_name: "Ana" } }, EASTERN), null, "no group name: not written");
});
