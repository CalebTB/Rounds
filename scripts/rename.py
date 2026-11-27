#!/usr/bin/env python3
"""Rename something everywhere it is referenced.

Usage:
  python3 scripts/rename.py find  OLD            list every place OLD is used, by kind
  python3 scripts/rename.py apply OLD NEW        change the kinds that are safe to change
  python3 scripts/rename.py apply OLD NEW --dry-run

A single word is matched in its three casings (Rounds, rounds, ROUNDS) and
inside identifiers (rounds_app, RoundsApp), never inside other words
(backgrounds). A phrase is matched exactly.

What apply changes: code, strings, server code, docs, the Claude Code setup,
file and folder names, and docs/names.json.
What it only reports, because each needs its own step:
  database   a table or function already in a migration needs a new migration
  platform   ios/ and android/ ids; a bundle id can't change after the first store upload
  design     boards and tokens change on the design canvas first
  mirrors    docs/plan and docs/spec are copies; the source doc changes first
  history    past sprint notes keep the name they were written with
"""
import json
import os
import re
import sys

from _common import ROOT, iter_files, name_patterns, names, read

KINDS = [
    ("history", ("docs/sprints/",)),
    ("mirrors", ("docs/plan/", "docs/spec/")),
    ("design", ("design/",)),
    ("database", ("supabase/migrations/",)),
    ("platform", ("ios/", "android/", "macos/", "windows/", "linux/", "web/")),
    ("strings", ("lib/l10n/",)),
    ("code", ("lib/", "test/", "integration_test/", "tool/", "pubspec.yaml", "analysis_options.yaml")),
    ("server", ("supabase/",)),
    ("setup", (".claude/", ".github/", "scripts/", "CLAUDE.md")),
    ("docs", ("docs/", "README.md")),
]
REPORT_ONLY = {"history", "mirrors", "design", "database", "platform"}
REGISTRY = "docs/names.json"


def kind_of(path):
    for kind, prefixes in KINDS:
        if path.startswith(prefixes):
            return kind
    return "other"


def variants(old, new):
    pats = name_patterns(old)
    if len(pats) == 1 and old in pats:
        return [(pats[old], new)]
    out = []
    for variant, pat in pats.items():
        if variant == old.lower():
            out.append((pat, new.lower()))
        elif variant == old.upper():
            out.append((pat, new.upper()))
        else:
            out.append((pat, new[0].upper() + new[1:]))
    return out


def scan(old):
    """Return {kind: [(path, line_no, line)]} and the list of paths whose own name carries old."""
    found, named = {}, []
    pats = list(name_patterns(old).values())
    for path in iter_files():
        if path == REGISTRY:
            continue
        if any(p.search(seg) for p in pats for seg in path.split("/")):
            named.append(path)
        text = read(path)
        if text is None:
            continue
        for n, line in enumerate(text.splitlines(), 1):
            if any(p.search(line) for p in pats):
                found.setdefault(kind_of(path), []).append((path, n, line.strip()[:140]))
    return found, named


def inside_other_words(old):
    """Places where old appears only as part of another word. Listed, never changed."""
    out = []
    rx = re.compile(re.escape(old), re.I)
    pats = list(name_patterns(old).values())
    for path in iter_files():
        if kind_of(path) in ("design", "mirrors") or path == REGISTRY:
            continue
        text = read(path) or ""
        for n, line in enumerate(text.splitlines(), 1):
            if rx.search(line) and not any(p.search(line) for p in pats):
                out.append((path, n, line.strip()[:120]))
    return out


def cmd_find(old):
    found, named = scan(old)
    total = sum(len(v) for v in found.values())
    print(f"\"{old}\": {total} line(s) in {len({p for v in found.values() for p, _, _ in v})} file(s)\n")
    for kind, _ in KINDS + [("other", ())]:
        rows = found.get(kind)
        if not rows:
            continue
        tag = "report only" if kind in REPORT_ONLY else "apply changes these"
        print(f"== {kind} ({len(rows)}; {tag})")
        for path, n, line in rows[:40]:
            print(f"  {path}:{n}: {line}")
        if len(rows) > 40:
            print(f"  ... and {len(rows) - 40} more")
    if named:
        print(f"\n== file and folder names ({len(named)})")
        for p in named[:40]:
            print(f"  {p}  [{'report only' if kind_of(p) in REPORT_ONLY else 'renamed by apply'}]")
    other = inside_other_words(old)
    if other:
        print(f"\n== inside other words, never changed ({len(other)})")
        for path, n, line in other[:10]:
            print(f"  {path}:{n}: {line}")
    reg = names()
    where = [k for k in ("tabs", "tables", "server_functions") if old in reg.get(k, [])]
    if reg["app"]["name"] == old:
        where.append("app.name")
    print(f"\ndocs/names.json: {'listed under ' + ', '.join(where) if where else 'not listed'}")
    return 0


def cmd_apply(old, new, dry):
    found, named = scan(old)
    subs = variants(old, new)
    changed, left = [], []
    for kind, rows in found.items():
        paths = sorted({p for p, _, _ in rows})
        if kind in REPORT_ONLY:
            left += [(kind, p) for p in paths]
            continue
        for path in paths:
            text = read(path)
            new_text = text
            for pat, rep in subs:
                new_text = pat.sub(rep, new_text)
            if new_text != text:
                changed.append(path)
                if not dry:
                    (ROOT / path).write_text(new_text, encoding="utf-8")
    moved = []
    for path in sorted(named, key=lambda p: -p.count("/")):
        if kind_of(path) in REPORT_ONLY:
            left.append((kind_of(path), path + " (file name)"))
            continue
        head, _, tail = path.rpartition("/")
        new_tail = tail
        for pat, rep in subs:
            new_tail = pat.sub(rep, new_tail)
        if new_tail != tail:
            target = f"{head}/{new_tail}" if head else new_tail
            moved.append((path, target))
            if not dry:
                os.rename(ROOT / path, ROOT / target)
    reg = names()
    notes = []
    if reg["app"]["name"] == old:
        reg["app"]["name"] = new
        reg["app"]["wordmark"] = new.lower()
        notes.append("app.name updated. dart_package and bundle_id are left alone: change them on purpose, if at all.")
    for key in ("tabs", "tables", "server_functions"):
        if old in reg.get(key, []):
            reg[key] = [new if x == old else x for x in reg[key]]
            notes.append(f"{key}: {old} -> {new}." + (" Write a new migration that renames it." if key != "tabs" else ""))
    if not any(r["name"] == old for r in reg.get("retired", [])):
        reg.setdefault("retired", []).append({"name": old, "replaced_by": new})
        notes.append(f"\"{old}\" added to retired: check_names now fails wherever it is still used.")
    if not dry:
        (ROOT / REGISTRY).write_text(json.dumps(reg, indent=1) + "\n", encoding="utf-8")
    print(("Would change" if dry else "Changed") + f" {len(changed)} file(s):")
    for p in changed:
        print(f"  {p}")
    for a, b in moved:
        print(f"  moved {a} -> {b}")
    print("\ndocs/names.json:")
    for n in notes:
        print(f"  {n}")
    if left:
        print(f"\nNot changed, each needs its own step ({len(left)}):")
        for kind, p in sorted(set(left)):
            print(f"  [{kind}] {p}")
    print("\nNext: python3 scripts/check_all.py")
    return 0


def main(argv):
    if len(argv) >= 2 and argv[0] == "find":
        return cmd_find(argv[1])
    if len(argv) >= 3 and argv[0] == "apply":
        return cmd_apply(argv[1], argv[2], "--dry-run" in argv)
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
