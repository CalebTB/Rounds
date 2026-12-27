import { assertEquals, assertFalse } from "jsr:@std/assert@1";
import { GateError } from "./gate.ts";
import { FinderError } from "./geoapify.ts";
import { handle } from "./handler.ts";
import {
  CALLER,
  FakeFinder,
  FakeGate,
  GROUP,
  HOUSE,
  LANES,
  PARK,
  post,
  searchBody,
  STREET,
  TOWN,
  world,
} from "./test_support.ts";

async function json(response: Response): Promise<unknown> {
  return JSON.parse(await response.text());
}

const refusedBy = (status: number, code: string | null) => {
  const gate = new FakeGate();
  gate.failure = new GateError(status, code);
  return gate;
};

Deno.test("a member of a group with Rounds+ gets places, after the database said yes", async () => {
  const { gate, finder, logs, deps } = world();
  const response = await handle(post(searchBody()), deps);
  assertEquals(response.status, 200);
  assertEquals(await json(response), {
    results: [{ name: "Riverside Lanes", address: "12 Canal Street, Springfield, IL 62701", kind: "place" }],
    spot: null,
  });
  assertEquals(gate!.calls, [{ token: CALLER, groupId: GROUP }]);
  assertEquals(finder!.calls, [{ text: "river", bias: { spot: null, country: "us" }, limit: 10, timeoutMs: 4000 }]);
  assertEquals(response.headers.get("Cache-Control"), "no-store");
  assertEquals(logs, []);
});

Deno.test("the first search of a sheet finds the town's spot, leans toward it and hands it back", async () => {
  const finder = new FakeFinder([TOWN], [LANES, PARK]);
  const { deps } = world({ finder });
  const response = await handle(post(searchBody({ near: "88 Canal Street, Springfield, IL 62701" })), deps);
  assertEquals(await json(response), {
    results: [
      { name: "Riverside Lanes", address: "12 Canal Street, Springfield, IL 62701", kind: "place" },
      { name: "Riverside Park", address: "Springfield, IL 62702", kind: "place" },
    ],
    spot: { lat: 39.78, lon: -89.65 },
  });
  assertEquals(finder.calls, [
    { text: "88 Canal Street, Springfield, IL 62701", bias: { spot: null, country: "us" }, limit: 1, timeoutMs: 2000 },
    { text: "river", bias: { spot: { lat: 39.78, lon: -89.65 }, country: "us" }, limit: 10, timeoutMs: 4000 },
  ]);
});

Deno.test("with the spot sent back, the address isn't looked up again", async () => {
  const finder = new FakeFinder([LANES]);
  const { deps } = world({ finder });
  const response = await handle(
    post(searchBody({ near: "88 Canal Street, Springfield", spot: { lat: 39.78, lon: -89.65 } })),
    deps,
  );
  assertEquals((await json(response) as { spot: unknown }).spot, { lat: 39.78, lon: -89.65 });
  assertEquals(finder.calls.length, 1);
  assertEquals(finder.calls[0].bias, { spot: { lat: 39.78, lon: -89.65 }, country: "us" });
});

Deno.test("when the town can't be found, the search still runs, leaning toward the country", async () => {
  for (
    const first of [
      [],
      new FinderError("unavailable", "timed out"),
      new FinderError("quota", "is over its quota (429)"),
    ]
  ) {
    const finder = new FakeFinder(first, [LANES]);
    const { logs, deps } = world({ finder });
    const response = await handle(post(searchBody({ near: "somewhere odd", country: "GB" })), deps);
    assertEquals(response.status, 200);
    const body = await json(response) as { results: unknown[]; spot: unknown };
    assertEquals([body.results.length, body.spot], [1, null]);
    assertEquals(finder.calls[1].bias, { spot: null, country: "gb" });
    assertEquals(logs.length, first instanceof Error ? 1 : 0);
  }
});

Deno.test("the address box gets streets, and a typed house number is kept", async () => {
  const finder = new FakeFinder([PARK, TOWN, STREET, HOUSE]);
  const { deps } = world({ finder });
  const response = await handle(post(searchBody({ words: "9 elm", box: "address" })), deps);
  assertEquals(await json(response), {
    results: [
      { name: "9 Elm Street", address: "9 Elm Street, Shelbyville, IL 62565", kind: "street" },
      { name: "9 Elm Road", address: "9 Elm Road, Springfield, IL 62704", kind: "street" },
    ],
    spot: null,
  });
});

Deno.test("results are cut to the lengths the database gave", async () => {
  const gate = new FakeGate();
  gate.limits = { nameMax: 9, addressMax: 15 };
  const { finder, deps } = world({ gate });
  const response = await handle(post(searchBody({ words: "riverside lanes on canal street" })), deps);
  assertEquals(await json(response), {
    results: [{ name: "Riverside", address: "12 Canal Street", kind: "place" }],
    spot: null,
  });
  assertEquals(finder!.calls[0].text, "riverside lanes");
});

Deno.test("under two letters nothing is looked up, but the caller is still checked", async () => {
  for (const words of ["", " ", "r", " r "]) {
    const { gate, finder, deps } = world();
    const response = await handle(post(searchBody({ words, spot: { lat: 1, lon: 2 } })), deps);
    assertEquals(response.status, 200);
    assertEquals(await json(response), { results: [], spot: { lat: 1, lon: 2 } });
    assertEquals(gate!.calls.length, 1);
    assertEquals(finder!.calls, []);
  }
});

Deno.test("nothing found is an empty list", async () => {
  const { deps } = world({ finder: new FakeFinder([]) });
  const response = await handle(post(searchBody({ words: "dave's garage" })), deps);
  assertEquals(response.status, 200);
  assertEquals(await json(response), { results: [], spot: null });
});

Deno.test("no token: not_signed_in, before anything is read or asked", async () => {
  const without: Array<Record<string, string>> = [{}, { Authorization: "" }, { Authorization: "Basic abc" }, {
    Authorization: "Bearer",
  }];
  for (const headers of without) {
    const { gate, finder, deps } = world();
    const response = await handle(post("not even json", headers), deps);
    assertEquals(response.status, 401);
    assertEquals(await json(response), { error: "not_signed_in" });
    assertEquals([gate!.calls.length, finder!.calls.length], [0, 0]);
  }
});

Deno.test("a body that isn't a search: bad_request, and nobody is asked", async () => {
  const bodies: unknown[] = [
    "not json",
    "[]",
    searchBody({ group_id: "the-usuals" }),
    searchBody({ box: "note" }),
    searchBody({ country: undefined }),
    searchBody({ spot: { lat: 200, lon: 0 } }),
    searchBody({ near: "a".repeat(9000) }),
  ];
  for (const body of bodies) {
    const { gate, finder, deps } = world();
    const response = await handle(post(body), deps);
    assertEquals(response.status, 400);
    assertEquals(await json(response), { error: "bad_request" });
    assertEquals([gate!.calls.length, finder!.calls.length], [0, 0]);
  }
});

Deno.test("each refusal of the database's has its code and status, and Geoapify is never asked", async () => {
  const cases: Array<[number, string | null, number, string]> = [
    [400, "RD001", 401, "not_signed_in"],
    [401, "PGRST301", 401, "not_signed_in"],
    [401, null, 401, "not_signed_in"],
    [403, "42501", 401, "not_signed_in"],
    [400, "RD006", 403, "not_a_member"],
    [400, "RD105", 403, "plus_only"],
    [400, "RD047", 429, "too_many_searches"],
  ];
  for (const [gateStatus, sqlstate, status, code] of cases) {
    const { finder, logs, deps } = world({ gate: refusedBy(gateStatus, sqlstate) });
    const response = await handle(post(searchBody()), deps);
    assertEquals(response.status, status);
    assertEquals(await json(response), { error: code });
    assertEquals(finder!.calls, []);
    assertEquals(logs, []);
  }
});

Deno.test("a group without Rounds+ is refused even when no key is set, and even for one letter", async () => {
  for (const words of ["river", "r", ""]) {
    const { deps } = world({ gate: refusedBy(400, "RD105"), finder: null });
    const response = await handle(post(searchBody({ words })), deps);
    assertEquals([response.status, await json(response)], [403, { error: "plus_only" }]);
  }
});

Deno.test("a database that fails some other way: server_error, logged without the group or the token", async () => {
  for (const [status, sqlstate] of [[500, "XX000"], [0, null], [404, "PGRST202"], [400, "P0001"]] as const) {
    const { finder, logs, deps } = world({ gate: refusedBy(status, sqlstate) });
    const response = await handle(post(searchBody()), deps);
    assertEquals([response.status, await json(response)], [500, { error: "server_error" }]);
    assertEquals(finder!.calls, []);
    assertEquals(logs, [`place-search: allow_place_search ${status}${sqlstate ? ` ${sqlstate}` : ""}`]);
  }
});

Deno.test("with no Geoapify key: not_configured, after the caller was checked", async () => {
  const { gate, logs, deps } = world({ finder: null });
  const response = await handle(post(searchBody()), deps);
  assertEquals([response.status, await json(response)], [503, { error: "not_configured" }]);
  assertEquals(gate!.calls.length, 1);
  assertEquals(logs, []);
});

Deno.test("with no database settings: not_configured, and Geoapify is never asked", async () => {
  const { finder, deps } = world({ gate: null });
  const response = await handle(post(searchBody()), deps);
  assertEquals([response.status, await json(response)], [503, { error: "not_configured" }]);
  assertEquals(finder!.calls, []);
});

Deno.test("a key Geoapify won't take: not_configured, on the search or on the town's spot", async () => {
  const refusedKey = () => new FinderError("key", "refused the key (401)");
  for (
    const [finder, body] of [
      [new FakeFinder(refusedKey()), searchBody()],
      [new FakeFinder(refusedKey()), searchBody({ near: "88 Canal Street" })],
    ] as const
  ) {
    const { logs, deps } = world({ finder });
    const response = await handle(post(body), deps);
    assertEquals([response.status, await json(response)], [503, { error: "not_configured" }]);
    assertEquals(finder.calls.length, 1);
    assertEquals(logs, ["place-search: geoapify refused the key (401)"]);
  }
});

Deno.test("Geoapify down, slow or over its quota: search_unavailable", async () => {
  const failures = [
    new FinderError("unavailable", "timed out"),
    new FinderError("unavailable", "answered 500"),
    new FinderError("quota", "is over its quota (429)"),
  ];
  for (const failure of failures) {
    const { logs, deps } = world({ finder: new FakeFinder(failure) });
    const response = await handle(post(searchBody()), deps);
    assertEquals([response.status, await json(response)], [502, { error: "search_unavailable" }]);
    assertEquals(logs, [`place-search: ${failure.message}`]);
  }
});

Deno.test("anything unexpected: server_error, and only its kind is logged", async () => {
  const { logs, deps } = world({ finder: new FakeFinder(new RangeError("river at 12 Canal Street")) });
  const response = await handle(post(searchBody()), deps);
  assertEquals([response.status, await json(response)], [500, { error: "server_error" }]);
  assertEquals(logs, ["place-search: RangeError"]);
});

Deno.test("only POST", async () => {
  for (const method of ["GET", "PUT", "DELETE", "OPTIONS"]) {
    const { gate, deps } = world();
    const response = await handle(
      new Request("http://localhost/functions/v1/place-search", {
        method,
        headers: { Authorization: `Bearer ${CALLER}` },
      }),
      deps,
    );
    assertEquals([response.status, response.headers.get("Allow")], [405, "POST"]);
    assertEquals(await json(response), { error: "method_not_allowed" });
    assertEquals(gate!.calls, []);
  }
});

Deno.test("no log line ever holds the words, an address, the group or the token", async () => {
  const words = "dave's secret garage";
  const near = "214 Maple Street, Springfield";
  const worlds = [
    world({ gate: refusedBy(500, "XX000") }),
    world({
      finder: new FakeFinder(
        new FinderError("unavailable", "timed out"),
        new FinderError("quota", "is over its quota (429)"),
      ),
    }),
    world({ finder: new FakeFinder(new FinderError("key", "refused the key (403)")) }),
    world({ finder: new FakeFinder(new TypeError(`${words} ${near}`)) }),
    world({ finder: null }),
    world(),
  ];
  for (const { logs, deps } of worlds) {
    await handle(post(searchBody({ words, near })), deps);
    for (const line of logs) {
      for (const secret of [words, "garage", near, "Maple", GROUP, CALLER]) assertFalse(line.includes(secret), line);
    }
  }
});
