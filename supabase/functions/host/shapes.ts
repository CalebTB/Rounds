// The form's shape, checked before Turnstile and the database are asked, so
// junk costs nothing. The database checks every field again, against
// app_config's limits.

/** The event, as the form sends it. A start time only: no all-day event. */
export type EventForm = {
  id: string | null;
  title: string;
  starts_at: string;
  time_zone: string;
  place_name: string | null;
  address: string | null;
  note: string | null;
  bring_list_on: boolean;
};

/** The host's name and, if given, birthday: used only when they have no profile yet. */
export type HostForm = { name: string | null; birth_month: number | null; birth_day: number | null };

/** Far over any app_config limit: the database has the real ones. */
const TEXT_MAX = 4000;
const ZONE_MAX = 100;
const UUID_SHAPE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
/** An ISO 8601 time with its offset, as the page's Date.toISOString() writes it. */
const INSTANT_SHAPE = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d{1,6})?)?(Z|[+-]\d{2}:\d{2})$/;

export function eventFrom(value: unknown): EventForm | null {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return null;
  const v = value as Record<string, unknown>;
  const id = v.id ?? null;
  if (id !== null && !(typeof id === "string" && UUID_SHAPE.test(id))) return null;
  if (!isText(v.title) || v.title.trim() === "") return null;
  if (typeof v.starts_at !== "string" || !INSTANT_SHAPE.test(v.starts_at) || isNaN(Date.parse(v.starts_at))) {
    return null;
  }
  if (typeof v.time_zone !== "string" || v.time_zone === "" || v.time_zone.length > ZONE_MAX) return null;
  const place = optionalText(v.place_name);
  const address = optionalText(v.address);
  const note = optionalText(v.note);
  if (place === undefined || address === undefined || note === undefined) return null;
  const bring = v.bring_list_on ?? false;
  if (typeof bring !== "boolean") return null;
  return {
    id: id as string | null,
    title: v.title,
    starts_at: v.starts_at,
    time_zone: v.time_zone,
    place_name: place,
    address,
    note,
    bring_list_on: bring,
  };
}

export function hostFrom(value: unknown): HostForm | null {
  if (value === undefined || value === null) return { name: null, birth_month: null, birth_day: null };
  if (typeof value !== "object" || Array.isArray(value)) return null;
  const v = value as Record<string, unknown>;
  const name = optionalText(v.name);
  const month = optionalWhole(v.birth_month, 12);
  const day = optionalWhole(v.birth_day, 31);
  if (name === undefined || month === undefined || day === undefined) return null;
  return { name, birth_month: month, birth_day: day };
}

function isText(value: unknown): value is string {
  return typeof value === "string" && value.length <= TEXT_MAX;
}

/** A string, null for nothing, or undefined when it is the wrong shape. */
function optionalText(value: unknown): string | null | undefined {
  if (value === undefined || value === null) return null;
  return isText(value) ? value : undefined;
}

function optionalWhole(value: unknown, max: number): number | null | undefined {
  if (value === undefined || value === null) return null;
  return typeof value === "number" && Number.isInteger(value) && value >= 1 && value <= max ? value : undefined;
}
