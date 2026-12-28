// Every nudge in its three voices (plus-2), word for word as
// V2NudgeVoiceWords writes them, with the names, times, amounts and things
// to bring the same in each.

import { assertEquals } from "jsr:@std/assert@1";
import pushWords from "./push_words.json" with { type: "json" };
import { sendPending } from "./send_pending.ts";
import { ANA_CENTRAL, FakeSender, FakeStore } from "./send_pending_fakes.ts";
import type { Notification } from "./types.ts";
import { wordsFor } from "./words.ts";

const PHONE = "America/Chicago";
const WORDS: Record<string, string> = pushWords.words;
const VOICES = ["standard", "playful", "dry"] as const;

function nudge(kind: string, data: Record<string, unknown>): Notification {
  return { id: "n1", user_id: "u1", kind, event_id: "e1", group_id: "g1", data: { actor_name: "Sam", ...data } };
}

const GAME = { title: "Game night", starts_at: "2027-01-17T01:00:00Z", time_zone: PHONE };
const WHEN = "Sat, Jan 16 · 7 PM";
const byHand = (asks: string[], data: Record<string, unknown> = {}) =>
  nudge("event_nudge", { ...GAME, asks, automatic: false, ...data });
const byRounds = (asks: string[], data: Record<string, unknown> = {}) =>
  nudge("event_nudge", { ...GAME, actor_name: undefined, asks, automatic: true, days_to_go: 2, ...data });

// The body's key, a row it words, and its words in each voice.
const EVERY: [string, Notification, Record<(typeof VOICES)[number], string>][] = [
  ["pushNudgeAnswerBody", byHand(["answer"]), {
    standard: "Sam is checking who’s in. Are you going?",
    playful: "Sam is saving you a spot. Are you in?",
    dry: "Sam needs a number. Are you one of them?",
  }],
  ["pushRsvpNudgeBody", nudge("rsvp_nudge", GAME), {
    standard: `Sam nudged you to reply. ${WHEN}.`,
    playful: `Sam is looking at your empty chair. ${WHEN}.`,
    dry: `Sam is still waiting on your answer. ${WHEN}.`,
  }],
  ["pushPollNudgeBody", nudge("poll_nudge", { title: "Game night" }), {
    standard: "Sam nudged you to vote. Which days work for you?",
    playful: "Sam can’t pick a day without you. Which ones work?",
    dry: "Sam has a poll. You have a calendar.",
  }],
  ["pushSantaNudgeBody", nudge("santa_nudge", GAME), {
    standard: "Sam nudged you about Secret Santa. Are you in?",
    playful: "Sam is passing the Secret Santa hat. Are you in?",
    dry: "Secret Santa needs a yes or a no. Sam would take either.",
  }],
  ["pushNudgePayBody", byHand(["pay"]), {
    standard: "Sam sent a reminder about your share. Open Rounds to see it.",
    playful: "Sam’s wallet says hi. Your share is in Rounds.",
    dry: "Your share hasn’t paid itself. It’s in Rounds.",
  }],
  ["pushNudgePayNoteBody", byHand(["pay"], { note: "the groceries" }), {
    standard: "Sam sent a reminder about the groceries. Open Rounds to see your share.",
    playful: "Sam’s wallet says hi, about the groceries. Your share is in Rounds.",
    dry: "There’s still the matter of the groceries. Your share is in Rounds.",
  }],
  ["pushNudgeAnswerAndPayBody", byHand(["answer", "pay"]), {
    standard: "Sam is checking who’s in and about your share. Are you going?",
    playful: "Sam has two questions: are you in, and is your share?",
    dry: "Sam needs an answer and your share. In that order.",
  }],
  ["pushNudgePayAndBringBody", byHand(["pay", "bring"], { labels: ["Ice"], open_count: 1 }), {
    standard: "Sam is checking in about your share and the bring list.",
    playful: "Sam is rounding up shares and the bring list. Take a look?",
    dry: "Your share and the bring list both remember you.",
  }],
  ["pushNudgeBringOneBody", byHand(["bring"], { labels: ["Ice"], open_count: 1 }), {
    standard: "Ice still needs someone. Can you bring it?",
    playful: "Ice is looking for a ride. Can you bring it?",
    dry: "Ice: still nobody. Can you bring it?",
  }],
  // The one the board doesn't have (plus-plan.md, Decided 25).
  ["pushNudgeBringTwoBody", byRounds(["bring"], { labels: ["Ice", "Chips"], open_count: 2 }), {
    standard: "Ice and Chips still need someone. Can you bring one?",
    playful: "Ice and Chips are looking for a ride. Can you bring one?",
    dry: "Ice and Chips: still nobody. Can you bring one?",
  }],
  ["pushNudgeBringMoreBody", byHand(["bring"], { labels: ["Ice", "Chips"], open_count: 4 }), {
    standard: "Ice, Chips and more still need someone. Can you bring one?",
    playful: "Ice, Chips and more are looking for a ride. Can you bring one?",
    dry: "Ice, Chips and more: still nobody. Can you bring one?",
  }],
  ["pushBalanceNudgeBody", nudge("balance_nudge", { amount_cents: 1250 }), {
    standard: "You owe Sam $12.50. Pay them back when you can.",
    playful: "You owe Sam $12.50. Make their day?",
    dry: "You owe Sam $12.50. Sam remembers.",
  }],
  ["pushNudgeAutoAnswerBody", byRounds(["answer"]), {
    standard: "You haven’t answered yet. Are you going?",
    playful: "There’s a you-shaped gap on the list. Are you going?",
    dry: "Yes or no. Both are answers. Are you going?",
  }],
  ["pushNudgeAutoPayBody", byRounds(["pay"]), {
    standard: "Your share is still open. Open Rounds to see it.",
    playful: "Your share is feeling left out. It’s in Rounds.",
    dry: "Your share is still open. So is Rounds.",
  }],
  ["pushNudgeAutoAnswerAndPayBody", byRounds(["answer", "pay"]), {
    standard: "You haven’t answered yet, and your share is still open. Are you going?",
    playful: "Two little things: are you going, and your share is still open.",
    dry: "No answer, open share. Are you going?",
  }],
  ["pushNudgeAutoPayAndBringBody", byRounds(["pay", "bring"], { labels: ["Ice"], open_count: 1 }), {
    standard: "Your share and the bring list are waiting on you. Open Rounds to see them.",
    playful: "Your share and the bring list are asking about you. Go say hi.",
    dry: "Your share and the bring list are waiting. Quietly.",
  }],
];

function inVoice(row: Notification, voice: unknown): Notification {
  return { ...row, data: { ...row.data, voice } };
}

Deno.test("every nudge reads as V2NudgeVoiceWords writes it in each voice, its title the same", () => {
  for (const [key, row, bodies] of EVERY) {
    const today = wordsFor(row, PHONE);
    assertEquals(today?.body, bodies.standard, `${key}, no voice`);
    for (const voice of VOICES) {
      assertEquals(wordsFor(inVoice(row, voice), PHONE), { title: today!.title, body: bodies[voice] }, `${key}, ${voice}`);
    }
  }
});

Deno.test("the list above is every voiced key, and each nudge body has both", () => {
  const voiced = Object.keys(WORDS).filter((key) => /(Playful|Dry)$/.test(key)).sort();
  assertEquals(voiced, EVERY.flatMap(([key]) => [`${key}Dry`, `${key}Playful`]).sort());
  const nudgeBodies = Object.keys(WORDS).filter((key) => /Nudge.*Body$/.test(key)).sort();
  assertEquals(nudgeBodies, EVERY.map(([key]) => key).sort());
});

Deno.test("a voice this build doesn't know reads as Standard", () => {
  for (const [key, row, bodies] of EVERY) {
    for (const voice of ["pirate", "Playful", "", null, 1, ["dry"], "constructor"]) {
      assertEquals(wordsFor(inVoice(row, voice), PHONE)?.body, bodies.standard, `${key}, ${JSON.stringify(voice)}`);
    }
  }
});

Deno.test("a voiced key missing from the words reads as Standard", () => {
  const words = Object.fromEntries(Object.entries(WORDS).filter(([key]) => !key.endsWith("Dry")));
  const [, row, bodies] = EVERY[0];
  assertEquals(wordsFor(inVoice(row, "dry"), PHONE, words)?.body, bodies.standard);
});

Deno.test("only a nudge has a voice: any other push reads the same with one in its data", () => {
  const others = [
    nudge("event_new", GAME),
    nudge("reminder", { ...GAME, lead: "day" }),
    nudge("chat_message", { ...GAME, message: "See you there" }),
    nudge("balance_paid", { side: "debtor", amount_cents: 1250 }),
  ];
  for (const row of others) {
    const today = wordsFor(row, PHONE);
    assertEquals(today === null, false, row.kind);
    assertEquals(wordsFor(inVoice(row, "playful"), PHONE), today, row.kind);
  }
});

Deno.test("no voice puts an amount in a push about an event's costs", () => {
  for (const [key, row] of EVERY) {
    if (row.kind !== "event_nudge") continue;
    for (const voice of VOICES) {
      const words = wordsFor(inVoice({ ...row, data: { ...row.data, amount_cents: 3000 } }, voice), PHONE);
      assertEquals(/\$|30/.test(`${words?.title} ${words?.body}`), false, `${key}, ${voice}`);
    }
  }
});

Deno.test("the push goes out in its voice on every app version: an older phone's nudge to answer too", async () => {
  const store = new FakeStore([{ ...inVoice(byHand(["answer"]), "playful"), user_id: "ana" }], [
    { ...ANA_CENTRAL, token: "on-2.0", app_version: "2.0.0" },
    { ...ANA_CENTRAL, token: "on-1.6", app_version: "1.6.0" },
    { ...ANA_CENTRAL, token: "on-1.5", app_version: null },
  ]);
  const sender = new FakeSender();
  await sendPending(store, sender);
  assertEquals(sender.sent.map((m) => [m.token, m.data.kind, m.title, m.body]), [
    ["on-2.0", "event_nudge", "Game night", "Sam is saving you a spot. Are you in?"],
    ["on-1.6", "event_nudge", "Game night", "Sam is saving you a spot. Are you in?"],
    ["on-1.5", "rsvp_nudge", "Game night", "Sam is saving you a spot. Are you in?"],
  ]);
});
