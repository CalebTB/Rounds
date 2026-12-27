import { assertEquals, assertFalse, assertRejects } from "jsr:@std/assert@1";
import { GEOAPIFY_URL } from "./config.ts";
import { biasText, FinderError, GeoapifyFinder } from "./geoapify.ts";
import { jsonResponse, LANES, scriptedFetch, TOWN } from "./test_support.ts";

// Made up for the tests: no account has it.
const KEY = "key-for-tests-only";

async function failure(finder: GeoapifyFinder): Promise<FinderError> {
  return await assertRejects(
    () => finder.find("river", { spot: null, country: "us" }, 10, 4000),
    FinderError,
  );
}

Deno.test("it asks Geoapify's autocomplete for JSON, with the text, the limit, a bias and the key", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, { results: [LANES, TOWN], query: {} })]);
  const found = await new GeoapifyFinder(KEY, fetcher).find(
    "river & side",
    { spot: { lat: 39.78, lon: -89.65 }, country: "us" },
    10,
    4000,
  );
  assertEquals(found, [LANES, TOWN]);
  assertEquals(calls.length, 1);
  const url = new URL(calls[0].url);
  assertEquals(`${url.origin}${url.pathname}`, GEOAPIFY_URL);
  assertEquals(Object.fromEntries(url.searchParams), {
    text: "river & side",
    format: "json",
    limit: "10",
    bias: "proximity:-89.65,39.78|countrycode:us",
    apiKey: KEY,
  });
  assertEquals(calls[0].method, "GET");
});

Deno.test("it sends Geoapify nothing of the phone's or the person's", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, { results: [] })]);
  await new GeoapifyFinder(KEY, fetcher).find("river", { spot: null, country: "us" }, 10, 4000);
  assertEquals([...calls[0].headers.keys()], ["accept"]);
  assertEquals(calls[0].body, "");
});

Deno.test("a bias is always sent: the spot as lon,lat with the country, or the country alone", () => {
  assertEquals(biasText({ spot: { lat: 52.43, lon: 7.07 }, country: "de" }), "proximity:7.07,52.43|countrycode:de");
  assertEquals(biasText({ spot: null, country: "gb" }), "countrycode:gb");
});

Deno.test("every call carries a time limit", async () => {
  const { fetcher, calls } = scriptedFetch([() => jsonResponse(200, { results: [] })]);
  await new GeoapifyFinder(KEY, fetcher).find("river", { spot: null, country: "us" }, 10, 4000);
  assertEquals(calls[0].signal instanceof AbortSignal, true);
});

Deno.test("it gives up when Geoapify takes too long", async () => {
  const slow = ((_input: string | URL | Request, init?: RequestInit) =>
    new Promise<Response>((_resolve, reject) => {
      init?.signal?.addEventListener("abort", () => reject(init.signal?.reason));
    })) as typeof fetch;
  const error = await assertRejects(
    () => new GeoapifyFinder(KEY, slow).find("river", { spot: null, country: "us" }, 10, 20),
    FinderError,
  );
  assertEquals([error.failure, error.message], ["unavailable", "geoapify timed out"]);
});

Deno.test("a key Geoapify won't take is a setup problem", async () => {
  for (const status of [401, 403]) {
    const { fetcher } = scriptedFetch([() => jsonResponse(status, { statusCode: status, message: "Invalid apiKey" })]);
    const error = await failure(new GeoapifyFinder(KEY, fetcher));
    assertEquals([error.failure, error.message], ["key", `geoapify refused the key (${status})`]);
  }
});

Deno.test("over the quota, and every other bad answer, is search not working", async () => {
  const cases: Array<[() => Response, string, string]> = [
    [() => jsonResponse(429, { message: "Quota exceeded" }), "quota", "geoapify is over its quota (429)"],
    [() => jsonResponse(500, { message: "try again later" }), "unavailable", "geoapify answered 500"],
    [() => jsonResponse(400, { message: '"text" is required' }), "unavailable", "geoapify answered 400"],
    [() => new Response("<html>", { status: 200 }), "unavailable", "geoapify sent no results list"],
    [() => jsonResponse(200, { features: [] }), "unavailable", "geoapify sent no results list"],
    [() => jsonResponse(200, null), "unavailable", "geoapify sent no results list"],
    [
      () => {
        throw new TypeError("error sending request for url (https://api.geoapify.com/...apiKey=...)");
      },
      "unavailable",
      "geoapify unreachable",
    ],
  ];
  for (const [answer, kind, message] of cases) {
    const { fetcher } = scriptedFetch([answer]);
    const error = await failure(new GeoapifyFinder(KEY, fetcher));
    assertEquals([error.failure, error.message], [kind, message]);
  }
});

Deno.test("no error ever carries the key, the text or the URL", async () => {
  const answers = [
    () => jsonResponse(401, { message: `Invalid apiKey ${KEY}` }),
    () => jsonResponse(429, {}),
    () => jsonResponse(503, {}),
    (): Response => {
      throw new TypeError(`${GEOAPIFY_URL}?text=river&apiKey=${KEY}`);
    },
  ];
  for (const answer of answers) {
    const { fetcher } = scriptedFetch([answer]);
    const error = await failure(new GeoapifyFinder(KEY, fetcher));
    for (const secret of [KEY, "river", "api.geoapify.com"]) assertFalse(error.message.includes(secret));
  }
});

Deno.test("anything in the list that isn't a result is dropped", async () => {
  const { fetcher } = scriptedFetch([() => jsonResponse(200, { results: [null, "river", 7, LANES] })]);
  assertEquals(await new GeoapifyFinder(KEY, fetcher).find("river", { spot: null, country: "us" }, 10, 4000), [LANES]);
});
