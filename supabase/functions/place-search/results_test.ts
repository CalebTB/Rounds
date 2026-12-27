import { assertEquals } from "jsr:@std/assert@1";
import type { RawPlace } from "./geoapify.ts";
import { cut, type Cuts, placesFrom, spotOf, typedNumber } from "./results.ts";
import { HOUSE, LANES, PARK, STATE, STREET, TOWN, USA } from "./test_support.ts";

const cuts = (overrides: Partial<Cuts> = {}): Cuts => ({
  box: "name",
  words: "river",
  nameMax: 60,
  addressMax: 200,
  max: 5,
  ...overrides,
});

Deno.test("a place keeps its name, and its address leaves out the country", () => {
  assertEquals(placesFrom([LANES], cuts()), [
    { name: "Riverside Lanes", address: "12 Canal Street, Springfield, IL 62701", kind: "place" },
  ]);
});

Deno.test("a house on a street is named by its first line, and its address starts with it", () => {
  const [house] = placesFrom([HOUSE], cuts({ words: "9 elm" }));
  assertEquals(house, { name: "9 Elm Road", address: "9 Elm Road, Springfield, IL 62704", kind: "street" });
  assertEquals(house.address.startsWith(`${house.name}, `), true);
});

Deno.test("a street without its houses keeps the number that was typed", () => {
  assertEquals(placesFrom([STREET], cuts({ words: "9 elm" })), [
    { name: "9 Elm Street", address: "9 Elm Street, Shelbyville, IL 62565", kind: "street" },
  ]);
  assertEquals(placesFrom([STREET], cuts({ words: "12b elm st, shelbyville" }))[0].name, "12b Elm Street");
});

Deno.test("with no number typed, the street is as it is", () => {
  assertEquals(placesFrom([STREET], cuts({ words: "elm" })), [
    { name: "Elm Street", address: "Elm Street, Shelbyville, IL 62565", kind: "street" },
  ]);
});

Deno.test("a number goes after the street where it was typed after it", () => {
  const strasse: RawPlace = {
    name: "Kanalstraße",
    result_type: "street",
    street: "Kanalstraße",
    country: "Germany",
    address_line1: "Kanalstraße",
    address_line2: "48147 Münster, Germany",
  };
  assertEquals(placesFrom([strasse], cuts({ words: "kanalstraße 12" })), [
    { name: "Kanalstraße 12", address: "Kanalstraße 12, 48147 Münster", kind: "street" },
  ]);
});

Deno.test("a number the result already has is never said twice", () => {
  assertEquals(placesFrom([HOUSE], cuts({ words: "7 elm" }))[0].name, "9 Elm Road");
  const highway: RawPlace = { ...STREET, name: "Highway 61", street: "Highway 61", address_line1: "Highway 61" };
  assertEquals(placesFrom([highway], cuts({ words: "highway 61" }))[0].name, "Highway 61");
});

Deno.test("typedNumber reads a house number, and not a 5th or a 1st", () => {
  assertEquals(typedNumber("9 elm"), { number: "9", before: true });
  assertEquals(typedNumber("12B Canal St, Springfield"), { number: "12B", before: true });
  assertEquals(typedNumber("canal street 12"), { number: "12", before: false });
  assertEquals(typedNumber("5th avenue"), null);
  assertEquals(typedNumber("1st street"), null);
  assertEquals(typedNumber("river"), null);
  assertEquals(typedNumber("62701"), null);
  assertEquals(typedNumber("canal street, 62701"), null);
});

Deno.test("a park has its name and its town for an address", () => {
  assertEquals(placesFrom([PARK], cuts()), [
    { name: "Riverside Park", address: "Springfield, IL 62702", kind: "place" },
  ]);
});

Deno.test("a town is a place; a state or a country is too wide to be one", () => {
  const country: RawPlace = { name: USA, result_type: "country", country: USA, address_line1: USA };
  const postcode: RawPlace = { result_type: "postcode", address_line1: "62701", address_line2: USA, country: USA };
  const county: RawPlace = { name: "Sangamon County", result_type: "county", address_line1: "Sangamon County, IL" };
  assertEquals(placesFrom([STATE, country, postcode, county, TOWN], cuts()), [
    { name: "Springfield", address: "Springfield, IL", kind: "place" },
  ]);
});

Deno.test("the address box takes only results with a street", () => {
  assertEquals(
    placesFrom([PARK, TOWN, HOUSE, LANES, STREET], cuts({ box: "address", words: "elm" })).map((place) => place.name),
    ["9 Elm Road", "Riverside Lanes", "Elm Street"],
  );
});

Deno.test("up to five, in Geoapify's order, with none said twice", () => {
  const many: RawPlace[] = [LANES, { ...LANES, lat: 1 }, HOUSE, PARK, TOWN, STREET, {
    ...PARK,
    name: "Other Park",
    address_line1: "Other Park",
  }];
  const places = placesFrom(many, cuts({ words: "elm" }));
  assertEquals(places.map((place) => place.name), [
    "Riverside Lanes",
    "9 Elm Road",
    "Riverside Park",
    "Springfield",
    "Elm Street",
  ]);
  assertEquals(placesFrom(many, cuts({ max: 2 })).length, 2);
});

Deno.test("names and addresses are cut to the lengths the database takes", () => {
  const long: RawPlace = {
    ...LANES,
    name: `${"Riverside ".repeat(8)}Lanes`,
    address_line1: `${"Riverside ".repeat(8)}Lanes`,
    address_line2: `${"12 Canal Street, ".repeat(20)}${USA}`,
  };
  const [place] = placesFrom([long], cuts({ nameMax: 20, addressMax: 33 }));
  assertEquals(place.name, "Riverside Riverside");
  assertEquals(place.address, "12 Canal Street, 12 Canal Street");
  assertEquals(cut("Café Ünö 🎳🎳🎳", 10), "Café Ünö 🎳");
  assertEquals(cut("Canal Street, Springfield", 14), "Canal Street");
});

Deno.test("what comes back is one clean line each, whatever Geoapify sent", () => {
  const odd: RawPlace = {
    name: " Riverside\u202e Lanes\n",
    result_type: "amenity",
    street: "Canal Street",
    country: USA,
    address_line1: "Riverside\u202e  Lanes\n",
    address_line2: `12 Canal\tStreet,\u2066 Springfield, ${USA}`,
  };
  assertEquals(placesFrom([odd], cuts()), [
    { name: "Riverside Lanes", address: "12 Canal Street, Springfield", kind: "place" },
  ]);
});

Deno.test("a result with nothing to show is left out", () => {
  assertEquals(placesFrom([{}, { result_type: "amenity", name: "  " }, { lat: 1, lon: 2 }], cuts()), []);
});

Deno.test("a country in the middle of a line stays; only the one at the end goes", () => {
  const embassy: RawPlace = {
    name: "Embassy of Germany",
    result_type: "amenity",
    street: "Reservoir Road",
    country: "Germany",
    address_line1: "Embassy of Germany",
    address_line2: "4645 Reservoir Road, Germany Town, DC",
  };
  assertEquals(placesFrom([embassy], cuts())[0].address, "4645 Reservoir Road, Germany Town, DC");
});

Deno.test("spotOf is the first result's place on the map, rounded to a town", () => {
  assertEquals(spotOf([{ name: "nowhere" }, TOWN, LANES]), { lat: 39.78, lon: -89.65 });
  assertEquals(spotOf([{ lat: "39.78", lon: "-89.65" }]), null);
  assertEquals(spotOf([]), null);
});
