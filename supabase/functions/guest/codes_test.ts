// The Sprint 18 requests through the handler: the token in a header, the
// preview, and the three code actions.
import { assertEquals } from "jsr:@std/assert@1";
import { handle } from "./handler.ts";
import { StoreError } from "./guest_store.ts";
import {
  ACCOUNT,
  CODE,
  EMAIL,
  EMAIL_CODE,
  FakeAccounts,
  FakeMailer,
  FakeTurnstile,
  get,
  LIMITS,
  LIVE,
  post,
  SITE,
  TOKEN,
  world,
} from "./test_support.ts";

const CHECK = "XXXX.DUMMY.TOKEN.XXXX";

async function json(response: Response): Promise<unknown> {
  return JSON.parse(await response.text());
}

// The token out of the URL -------------------------------------------------------

Deno.test("GET reads the guest token from X-Guest-Token, so the URL holds only the code", async () => {
  const { store, deps } = world();
  const response = await handle(get(`?code=${CODE}`, { Origin: SITE, "X-Guest-Token": TOKEN }), deps);
  assertEquals(await json(response), { ...LIVE, limits: LIMITS });
  assertEquals(store!.calls[0].args[1], TOKEN);
});

Deno.test("the header wins over a token still sent in the query", async () => {
  const { store, deps } = world();
  await handle(get(`?code=${CODE}&token=${"f".repeat(64)}`, { Origin: SITE, "X-Guest-Token": TOKEN }), deps);
  assertEquals(store!.calls[0].args[1], TOKEN);
});

Deno.test("a token sent only in the query is ignored: the page is read with no token", async () => {
  const { store, deps } = world();
  await handle(get(`?code=${CODE}&token=${TOKEN}`, { Origin: SITE }), deps);
  assertEquals(store!.calls[0].args[1], null);
});

Deno.test("the preflight lets the page send X-Guest-Token", async () => {
  const { deps } = world();
  const response = await handle(
    new Request("http://localhost/functions/v1/guest", { method: "OPTIONS", headers: { Origin: SITE } }),
    deps,
  );
  assertEquals(response.headers.get("Access-Control-Allow-Headers"), "Content-Type, X-Guest-Token");
});

Deno.test("a POST may carry its token in X-Guest-Token instead of the body", async () => {
  const { store, deps } = world();
  await handle(
    post({ action: "claim", code: CODE, slot_id: "6f1c1a52-2f7e-4d5b-9a51-0c4f1e9b2d11" }, {
      Origin: SITE,
      "X-Guest-Token": TOKEN,
    }),
    deps,
  );
  assertEquals(store!.calls[0].args[1], TOKEN);
});

// The preview ---------------------------------------------------------------------

Deno.test("GET ?preview= asks guest_preview with the code only", async () => {
  const { store, deps } = world();
  const response = await handle(get("?preview=k7pq-2mxd", {}), deps);
  assertEquals(await json(response), { status: "live", title: "Maya’s housewarming" });
  assertEquals(store!.calls, [{ fn: "preview", args: [CODE] }]);
});

Deno.test("a preview of a code that can't be one is plain without asking", async () => {
  const { store, deps } = world();
  const response = await handle(get("?preview=nope", {}), deps);
  assertEquals(await json(response), { status: "plain" });
  assertEquals(store!.calls, []);
});

// send_code ------------------------------------------------------------------------

Deno.test("send_code makes the code in the database and emails it, never answering with it", async () => {
  const { store, mailer, deps } = world();
  const response = await handle(
    post({ action: "send_code", code: CODE, token: TOKEN, email: ` ${EMAIL} `, turnstile: CHECK }, {
      Origin: SITE,
      "cf-connecting-ip": "203.0.113.9",
    }),
    deps,
  );
  assertEquals(response.status, 200);
  const text = await response.text();
  assertEquals(JSON.parse(text), { status: "sent" });
  assertEquals(text.includes(EMAIL_CODE), false);
  assertEquals(store!.calls[0], { fn: "sendCode", args: [CODE, TOKEN, ` ${EMAIL} `, "203.0.113.9"] });
  assertEquals(mailer!.sent.length, 1);
  assertEquals(mailer!.sent[0].to, EMAIL);
  assertEquals(mailer!.sent[0].text.includes(EMAIL_CODE), true);
  assertEquals(mailer!.sent[0].text.includes("Maya’s housewarming"), true);
});

Deno.test("send_code needs a token, an email and a Turnstile token; a bad code is guest_not_found without asking", async () => {
  const { store, deps } = world();
  for (
    const body of [
      { action: "send_code", code: CODE, email: EMAIL, turnstile: CHECK },
      { action: "send_code", code: CODE, token: TOKEN, turnstile: CHECK },
      { action: "send_code", code: CODE, token: TOKEN, email: EMAIL },
      { action: "send_code", code: CODE, token: TOKEN, email: "not an email", turnstile: CHECK },
      { action: "send_code", code: CODE, token: TOKEN, email: 42, turnstile: CHECK },
    ]
  ) {
    assertEquals((await handle(post(body), deps)).status, 400);
  }
  const response = await handle(post({ action: "send_code", code: "nope", token: TOKEN, email: EMAIL, turnstile: CHECK }), deps);
  assertEquals(await json(response), { error: "guest_not_found" });
  assertEquals(store!.calls, []);
});

Deno.test("send_code makes no code until Cloudflare says yes to the check", async () => {
  const cases: Array<[FakeTurnstile | null, number, string]> = [
    [new FakeTurnstile(false), 403, "turnstile_failed"],
    [new FakeTurnstile("down"), 502, "turnstile_unavailable"],
    [null, 503, "not_configured"],
  ];
  for (const [turnstile, status, error] of cases) {
    const { store, mailer, deps } = world({ turnstile });
    const response = await handle(
      post({ action: "send_code", code: CODE, token: TOKEN, email: EMAIL, turnstile: CHECK }),
      deps,
    );
    assertEquals(response.status, status);
    assertEquals(await json(response), { error });
    assertEquals(store!.calls, []);
    assertEquals(mailer!.sent, []);
  }
});

Deno.test("send_code sends the check and the caller's address to Cloudflare", async () => {
  const { turnstile, deps } = world();
  await handle(
    post({ action: "send_code", code: CODE, token: TOKEN, email: EMAIL, turnstile: CHECK }, {
      Origin: SITE,
      "cf-connecting-ip": "203.0.113.9",
    }),
    deps,
  );
  assertEquals(turnstile!.asked, [{ token: CHECK, address: "203.0.113.9" }]);
});

Deno.test("with no mail set up, send_code is not_configured and no code is made", async () => {
  const { store, deps } = world({ mailer: null });
  const response = await handle(post({ action: "send_code", code: CODE, token: TOKEN, email: EMAIL, turnstile: CHECK }), deps);
  assertEquals(response.status, 503);
  assertEquals(await json(response), { error: "not_configured" });
  assertEquals(store!.calls, []);
});

Deno.test("an email that can't be sent is email_unavailable, 502, logged without the address or code", async () => {
  const { deps, logs } = world({ mailer: new FakeMailer(false) });
  const response = await handle(post({ action: "send_code", code: CODE, token: TOKEN, email: EMAIL, turnstile: CHECK }), deps);
  assertEquals(response.status, 502);
  assertEquals(await json(response), { error: "email_unavailable" });
  assertEquals(logs, ["guest: email resend answered 500"]);
});

Deno.test("the database's refusals of a code map to their codes", async () => {
  const cases: Array<[string, number, string]> = [
    ["RD052", 429, "too_many_tries"],
    ["RD055", 404, "guest_not_found"],
    ["23514", 422, "invalid_email"],
    ["RD047", 429, "too_many_codes"],
  ];
  for (const [sqlstate, status, error] of cases) {
    const { store, deps, logs } = world();
    store!.failure = new StoreError("guest_send_code", 400, sqlstate);
    const response = await handle(post({ action: "send_code", code: CODE, token: TOKEN, email: EMAIL, turnstile: CHECK }), deps);
    assertEquals(response.status, status);
    assertEquals(await json(response), { error });
    assertEquals(logs, []);
  }
});

Deno.test("a database failure on a code is server_error, logged with the function only", async () => {
  const { store, deps, logs } = world();
  store!.failure = new StoreError("guest_send_code", 503, null);
  const response = await handle(post({ action: "send_code", code: CODE, token: TOKEN, email: EMAIL, turnstile: CHECK }), deps);
  assertEquals(response.status, 500);
  assertEquals(logs, ["guest: rpc guest_send_code answered 503"]);
});

// check_code ------------------------------------------------------------------------

Deno.test("check_code passes the typed code on and answers proven or wrong_code", async () => {
  const { store, deps } = world();
  let response = await handle(
    post({ action: "check_code", code: CODE, token: TOKEN, email: EMAIL, email_code: " 042 917 " }, {
      Origin: SITE,
      "cf-connecting-ip": "203.0.113.9",
    }),
    deps,
  );
  assertEquals(await json(response), { status: "proven" });
  assertEquals(store!.calls[0], { fn: "checkCode", args: [CODE, TOKEN, EMAIL, EMAIL_CODE, "203.0.113.9"] });
  store!.checked = { status: "wrong_code" };
  response = await handle(
    post({ action: "check_code", code: CODE, token: TOKEN, email: EMAIL, email_code: "000000" }),
    deps,
  );
  assertEquals(response.status, 200);
  assertEquals(await json(response), { status: "wrong_code" });
});

Deno.test("check_code needs a token, an email and 6 digits", async () => {
  const { store, deps } = world();
  for (
    const body of [
      { action: "check_code", code: CODE, email: EMAIL, email_code: EMAIL_CODE },
      { action: "check_code", code: CODE, token: TOKEN, email_code: EMAIL_CODE },
      { action: "check_code", code: CODE, token: TOKEN, email: EMAIL, email_code: "12345" },
      { action: "check_code", code: CODE, token: TOKEN, email: EMAIL, email_code: "12345a" },
    ]
  ) {
    assertEquals((await handle(post(body), deps)).status, 400);
  }
  assertEquals(store!.calls, []);
});

// account_code ----------------------------------------------------------------------

Deno.test("account_code finds the caller from their access token and emails them a code", async () => {
  const { store, mailer, accounts, deps } = world();
  const response = await handle(
    post({ action: "account_code", email: EMAIL }, { Authorization: "Bearer good", "cf-connecting-ip": "198.51.100.4" }),
    deps,
  );
  assertEquals(await json(response), { status: "sent" });
  assertEquals(accounts!.asked, ["Bearer good"]);
  assertEquals(store!.calls[0], { fn: "accountCode", args: [ACCOUNT, EMAIL, "198.51.100.4"] });
  assertEquals(mailer!.sent[0].to, EMAIL);
  assertEquals(mailer!.sent[0].text.includes(EMAIL_CODE), true);
});

Deno.test("account_code with no access token, or a bad one, is not_signed_in, 401", async () => {
  const { store, deps } = world({ accounts: new FakeAccounts() });
  for (const headers of [{}, { Authorization: "Bearer bad" }] as Record<string, string>[]) {
    const response = await handle(post({ action: "account_code", email: EMAIL }, headers), deps);
    assertEquals(response.status, 401);
    assertEquals(await json(response), { error: "not_signed_in" });
  }
  assertEquals(store!.calls, []);
});

Deno.test("account_code needs an email, and mail set up", async () => {
  let { deps } = world();
  assertEquals((await handle(post({ action: "account_code" }, { Authorization: "Bearer good" }), deps)).status, 400);
  ({ deps } = world({ mailer: null }));
  const response = await handle(post({ action: "account_code", email: EMAIL }, { Authorization: "Bearer good" }), deps);
  assertEquals(response.status, 503);
});
