#!/usr/bin/env python3
"""Tour check: the tour's stops still point at real things (tour-1, Done when 16).

The tour is one list, lib/features/tour/tour_stops.dart. Each stop names a
tab, an anchor and two strings. This fails when:

- there are more than nine stops, or the cap in TourLimits isn't nine;
- a stop's title is over 30 characters or its line over 90;
- a stop names an anchor that isn't in TourAnchorId, or one that isn't
  wrapped exactly once in lib/ (a TourAnchor round the control);
- an anchor is wrapped in lib/ but no stop names it (remove the wrapper with
  its stop);
- a stop's tab isn't one of appTabs' paths in app_tabs.dart;
- a stop's title or line isn't a key in lib/l10n/app_en.arb;
- two stops share an id or an anchor, or a stop can't be read: the check
  reads each entry as `tab: AppRoutes.x`, `anchor: TourAnchorId.x`,
  `title: (s) => s.key`, `line: (s) => s.key` and `since: 'X.Y.Z'`.

An empty list passes, and so does a repo with no tour.

"Wrapped" counts the mentions of `TourAnchorId.x` in lib/ outside
lib/features/tour/, in files that build a TourAnchor: one straight
`TourAnchor(id: TourAnchorId.x, ...)`, or one entry in a map such as the
tab bar's, are each one wrap.

Usage: python3 scripts/check_tour.py
Exit 0 when clean, 1 when a stop is broken.
"""
import json
import re
import sys

from _common import ROOT, iter_files, read

STOPS = "lib/features/tour/tour_stops.dart"
STOP = "lib/features/tour/tour_stop.dart"
ANCHOR = "lib/features/tour/tour_anchor.dart"
TABS = "lib/core/navigation/app_tabs.dart"
ARB = "lib/l10n/app_en.arb"
TOUR_DIR = "lib/features/tour/"

# The cap and the limits Caleb set (Dec 16, 2026: nine stops). Raising one is
# his call: change it here and in TourLimits together.
LIMITS = {"stops": 9, "title": 30, "line": 90}

VERSION = re.compile(r"^\d+\.\d+\.\d+$")


def strip_comments(text):
    """Dart text with // and /* */ comments blanked, strings kept."""
    out, i, quote, n = [], 0, None, len(text)
    while i < n:
        c = text[i]
        if quote:
            if c == "\\":
                out.append(text[i:i + 2]); i += 2; continue
            if text.startswith(quote, i):
                out.append(quote); i += len(quote); quote = None; continue
            out.append(c); i += 1; continue
        if text.startswith("//", i):
            end = text.find("\n", i)
            i = n if end < 0 else end
            continue
        if text.startswith("/*", i):
            end = text.find("*/", i + 2)
            i = n if end < 0 else end + 2
            continue
        for q in ("'''", '"""', "'", '"'):
            if text.startswith(q, i):
                quote = q; out.append(q); i += len(q); break
        else:
            out.append(c); i += 1
    return "".join(out)


def calls(text, name):
    """The argument text of each `name(...)` call in text, nested ones included."""
    found = []
    for m in re.finditer(r"(?<![\w.])" + re.escape(name) + r"\s*\(", text):
        start = m.end()
        depth, i = 1, start
        while i < len(text) and depth:
            depth += {"(": 1, ")": -1}.get(text[i], 0)
            i += 1
        found.append(text[start:i - 1])
    return found


def top_level(args):
    """args with every nested (...), [...] and {...} emptied, so a child's
    own arguments don't read as this call's."""
    out, depth = [], 0
    for c in args:
        if c in "([{":
            depth += 1
            if depth == 1:
                out.append(c)
            continue
        if c in ")]}":
            depth -= 1
            if depth == 0:
                out.append(c)
            continue
        if depth == 0:
            out.append(c)
    return "".join(out)


def field(args, name, pattern):
    m = re.search(r"\b" + name + r"\s*:\s*" + pattern, args)
    return m.group(1) if m else None


def read_stops(text):
    """Each TourStop entry in the list as a dict of what the check reads."""
    body = strip_comments(text)
    m = re.search(r"\btourStops\s*=", body)
    if not m:
        return None
    stops = []
    for args in calls(body[m.end():], "TourStop"):
        flat = top_level(args)
        stops.append({
            "id": field(flat, "id", r"'([^']*)'") or field(flat, "id", r'"([^"]*)"'),
            "tab": field(flat, "tab", r"AppRoutes\.(\w+)"),
            "anchor": field(flat, "anchor", r"TourAnchorId\.(\w+)"),
            "title": field(args, "title", r"\(\s*\w+\s*\)\s*=>\s*\w+\.(\w+)\s*[,)]?"),
            "line": field(args, "line", r"\(\s*\w+\s*\)\s*=>\s*\w+\.(\w+)\s*[,)]?"),
            "since": field(flat, "since", r"'([^']*)'"),
        })
    return stops


def anchor_ids(text):
    m = re.search(r"enum\s+TourAnchorId\s*\{([^}]*)\}", strip_comments(text))
    if not m:
        return None
    return [w for w in re.findall(r"\b([a-z]\w*)\b", m.group(1).split(";")[0])]


def limits_in(text):
    m = re.search(r"class\s+TourLimits\b[^{]*\{([^}]*)\}", strip_comments(text))
    if not m:
        return {}
    return {k: int(v) for k, v in re.findall(r"static\s+const\s+(\w+)\s*=\s*(\d+)\s*;", m.group(1))}


def tab_paths(text):
    body = strip_comments(text)
    m = re.search(r"\bappTabs\s*=", body)
    if not m:
        return set()
    return {field(top_level(a), "path", r"AppRoutes\.(\w+)") for a in calls(body[m.end():], "AppTab")} - {None}


def wraps():
    """How many times each anchor is wrapped in lib/, outside the tour's own files."""
    counts = {}
    for path in iter_files("lib"):
        if not path.endswith(".dart") or path.startswith(TOUR_DIR):
            continue
        text = read(path) or ""
        if "TourAnchorId." not in text:
            continue
        body = strip_comments(text)
        if not calls(body, "TourAnchor"):
            continue
        for name in re.findall(r"\bTourAnchorId\.(\w+)", body):
            counts.setdefault(name, []).append(path)
    return counts


def arb_strings():
    text = read(ARB)
    if text is None:
        return None
    try:
        return {k: v for k, v in json.loads(text).items() if not k.startswith("@") and isinstance(v, str)}
    except ValueError:
        return None


def check():
    text = read(STOPS)
    if text is None:
        return [], 0
    problems = []
    stops = read_stops(text)
    if stops is None:
        return [f"{STOPS}: no `tourStops = [...]` list to read."], 0

    caps = limits_in(read(STOP) or "")
    for key, want in LIMITS.items():
        if caps.get(key) != want:
            problems.append(f"{STOP}: TourLimits.{key} is {caps.get(key)}, but the tour's limit is {want}. "
                            "Raising it is Caleb's call; change scripts/check_tour.py with it.")
    if len(stops) > LIMITS["stops"]:
        problems.append(f"{STOPS}: {len(stops)} stops, more than {LIMITS['stops']}. Drop one by the pick's "
                        "rules (docs/tour-pick.md) before adding another.")

    ids = anchor_ids(read(ANCHOR) or "")
    if ids is None:
        problems.append(f"{ANCHOR}: no `enum TourAnchorId` to read.")
        ids = []
    tabs = tab_paths(read(TABS) or "")
    strings = arb_strings()
    if strings is None:
        problems.append(f"{ARB}: missing or not JSON, so the stops' words can't be read.")
        strings = {}
    wrapped = wraps()

    seen_ids, seen_anchors = set(), set()
    for n, stop in enumerate(stops, 1):
        name = stop["id"] or f"stop {n}"
        where = f"{STOPS}: {name}"
        for key in ("id", "tab", "anchor", "title", "line", "since"):
            if not stop[key]:
                how = {"id": "id: 'name'", "tab": "tab: AppRoutes.<tab>", "anchor": "anchor: TourAnchorId.<id>",
                       "title": "title: (s) => s.<key>", "line": "line: (s) => s.<key>",
                       "since": "since: 'X.Y.Z'"}[key]
                problems.append(f"{where}: can't read its {key}. Write it as `{how}`.")
        if stop["id"]:
            if stop["id"] in seen_ids:
                problems.append(f"{where}: two stops have this id.")
            seen_ids.add(stop["id"])
        if stop["since"] and not VERSION.match(stop["since"]):
            problems.append(f"{where}: since is {stop['since']!r}, not a version like 1.6.0.")
        if stop["tab"] and stop["tab"] not in tabs:
            problems.append(f"{where}: its tab AppRoutes.{stop['tab']} isn't one of appTabs' paths in {TABS}.")
        anchor = stop["anchor"]
        if anchor:
            if anchor in seen_anchors:
                problems.append(f"{where}: another stop already points at TourAnchorId.{anchor}.")
            seen_anchors.add(anchor)
            if anchor not in ids:
                problems.append(f"{where}: TourAnchorId.{anchor} isn't in the enum in {ANCHOR}.")
            places = wrapped.get(anchor, [])
            if len(places) != 1:
                at = ", ".join(sorted(set(places))) or "nowhere"
                problems.append(f"{where}: TourAnchorId.{anchor} is wrapped {len(places)} times in lib/ ({at}), "
                                "not once. Wrap the control it points at in one TourAnchor.")
        for key in ("title", "line"):
            k = stop[key]
            if not k:
                continue
            if k not in strings:
                problems.append(f"{where}: its {key} s.{k} isn't a key in {ARB}.")
            elif len(strings[k]) > LIMITS[key]:
                problems.append(f"{where}: its {key} ({k}) is {len(strings[k])} characters, over {LIMITS[key]}.")
    for anchor in sorted(set(wrapped) - seen_anchors):
        at = ", ".join(sorted(set(wrapped[anchor])))
        problems.append(f"{at}: wraps TourAnchorId.{anchor}, which no stop in {STOPS} names. "
                        "Remove the wrapper with its stop.")
    return problems, len(stops)


def main():
    problems, count = check()
    if problems:
        print("\n".join(problems))
        print(f"\n{len(problems)} tour problem(s).")
        return 1
    print(f"check_tour: {count} stop(s) clean")
    return 0


if __name__ == "__main__":
    sys.exit(main())
