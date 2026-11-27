#!/usr/bin/env python3
"""Name check: a retired name appears nowhere, and names match docs/names.json.

Usage: python3 scripts/check_names.py
Exit 0 when clean, 1 when a name is stale.
"""
import re
import sys

from _common import ROOT, find_name, iter_files, names, read


def check():
    reg = names()
    problems = []
    allowed = tuple(reg.get("retired_allowed_in", []))
    retired = [r["name"] for r in reg.get("retired", [])]
    for path in iter_files():
        if path.startswith(allowed):
            continue
        text = read(path)
        if text is None:
            continue
        for old in retired:
            for line_no, variant, line in find_name(old, text):
                problems.append(f"{path}:{line_no}: retired name \"{variant}\" (now {_now(reg, old)}).\n    {line}")
        for old in retired:
            if any(p.search(path.rsplit("/", 1)[-1]) for p in _pats(old)):
                problems.append(f"{path}: file name still carries the retired name \"{old}\".")

    app = reg["app"]
    pubspec = read("pubspec.yaml")
    if pubspec:
        m = re.search(r"^name:\s*(\S+)", pubspec, re.M)
        if m and m.group(1) != app["dart_package"]:
            problems.append(f"pubspec.yaml: package is \"{m.group(1)}\" but docs/names.json says \"{app['dart_package']}\".")

    if (ROOT / "supabase/migrations").exists():
        created, dropped, funcs = set(), set(), set()
        for path in iter_files("supabase/migrations"):
            sql = (read(path) or "").lower()
            created |= set(re.findall(r"create\s+table\s+(?:if\s+not\s+exists\s+)?(?:public\.)?\"?([a-z_]\w*)", sql))
            dropped |= set(re.findall(r"drop\s+table\s+(?:if\s+exists\s+)?(?:public\.)?\"?([a-z_]\w*)", sql))
            funcs |= set(re.findall(r"create\s+(?:or\s+replace\s+)?function\s+(?:public\.)?\"?([a-z_]\w*)", sql))
        for t in sorted((created - dropped) - set(reg["tables"])):
            problems.append(f"supabase/migrations: table \"{t}\" is not in docs/names.json. Add it, or use the name the data model gives.")
        for f in sorted(funcs - set(reg.get("server_functions", []))):
            problems.append(f"supabase/migrations: function \"{f}\" is not in docs/names.json under server_functions.")
    return problems


def _pats(name):
    from _common import name_patterns
    return name_patterns(name).values()


def _now(reg, old):
    for r in reg.get("retired", []):
        if r["name"] == old:
            return r.get("replaced_by", "something else")
    return "something else"


def main():
    problems = check()
    if problems:
        print("\n".join(problems))
        print(f"\n{len(problems)} stale name(s). Use /change-name to finish a rename; see docs/names.json.")
        return 1
    print("check_names: clean")
    return 0


if __name__ == "__main__":
    sys.exit(main())
