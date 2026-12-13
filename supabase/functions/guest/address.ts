// The browser's network address, read as invite_preview reads it in SQL:
// cf-connecting-ip, else the last x-forwarded-for entry (the one the
// gateway in front added, not one the browser can write), else x-real-ip,
// else ''. The SQL keeps only its sha256, to count misses and answers.

export function clientAddress(headers: Headers): string {
  const cf = headers.get("cf-connecting-ip")?.trim();
  if (cf) return cf;
  const forwarded = headers.get("x-forwarded-for");
  if (forwarded) {
    const last = forwarded.slice(forwarded.lastIndexOf(",") + 1).trim();
    if (last) return last;
  }
  return headers.get("x-real-ip")?.trim() ?? "";
}
