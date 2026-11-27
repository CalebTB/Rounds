#!/usr/bin/env python3
"""Guard check for Dart files: no hardcoded values, no long files.

Usage: python3 scripts/check_dart.py [file ...]     check these files
       python3 scripts/check_dart.py --all          check every Dart file in the repo
Exit 0 when clean, 1 when a rule is broken.
"""
import json
import re
import sys

from _common import ROOT, iter_files, names, read, rel

CFG = json.loads((ROOT / "scripts/guard_config.json").read_text())

VALUE_RULES = [
    (r"\bColor\(\s*0x|\bColor\.from(ARGB|RGBO)\(|\bColors\.(?!transparent\b)\w+|\bCupertinoColors\.\w+",
     "a colour written in a widget", "take it from the theme's colours"),
    (r"\bTextStyle\(|\bfontSize\s*:\s*[\d.]|\bfontWeight\s*:\s*FontWeight\.",
     "a text style written in a widget", "use a named text style from the theme"),
    (r"\bEdgeInsets(?:Directional)?\.\w+\([^)]*?(?<![\w.])(?!0(?:\.0)?\b)\d",
     "padding or margin as a number", "use the theme's spacing steps"),
    (r"\b(?:width|height|size|dimension|spacing|runSpacing|thickness|elevation|blurRadius|strokeWidth|indent|extent)"
     r"\s*:\s*(?!0(?:\.0)?\b)\d",
     "a size written as a number", "use a size or spacing token, or let the layout size it"),
    (r"\b(?:SizedBox|Gap)\(\s*(?!0(?:\.0)?\b)\d|\bSizedBox\.square\(|\bSize\(\s*\d",
     "a fixed size", "use a token, or a flexible layout"),
    (r"\b(?:BorderRadius|Radius)\.circular\(\s*\d|\bRadius\.elliptical\(\s*\d",
     "a corner radius as a number", "use the theme's radii"),
    (r"\bDuration\(\s*(?:milliseconds|seconds|microseconds)\s*:\s*\d",
     "a duration as a number", "use the theme's duration tokens"),
    (r"\bCurves\.\w+|\bCubic\(",
     "a curve written in a widget", "use the theme's easing tokens"),
    (r"\bBrightness\.dark\b|\.brightness\s*==|\bisDark\w*\b",
     "a check for dark mode", "read the colour from the theme, which already has both values"),
]
STRING_RULES = [
    (r"\bText\(\s*(?:const\s+)?(?:r?'[^'$]|r?\"[^\"$])", "words written in a widget", "put them in the strings file"),
]


def _starts(path, prefixes):
    return any(path.startswith(p) for p in prefixes)


def _strip_comment(line):
    out, quote = [], None
    i = 0
    while i < len(line):
        c = line[i]
        if quote:
            if c == "\\":
                out.append(line[i:i + 2]); i += 2; continue
            if c == quote:
                quote = None
        elif c in "'\"":
            quote = c
        elif line.startswith("//", i):
            break
        out.append(c); i += 1
    return "".join(out)


def check_file(path):
    """Return a list of problems for one repo-relative Dart file."""
    if not path.endswith(".dart"):
        return []
    if any(path.endswith(s) for s in CFG["generated_suffixes"]) or _starts(path, CFG["generated_prefixes"]):
        return []
    text = read(path)
    if text is None:
        return []
    lines = text.splitlines()
    problems = []
    if len(lines) > CFG["max_lines"]:
        problems.append(f"{path}: {len(lines)} lines, over the limit of {CFG['max_lines']}. Split it by job.")
    check_values = not _starts(path, CFG["values_allowed_in"])
    check_strings = not _starts(path, CFG["strings_allowed_in"])
    app = names()["app"]["name"]
    app_rule = re.compile(r"""['"][^'"\n]*(?<![A-Za-z])""" + re.escape(app) + r"""(?![a-z])[^'"\n]*['"]""")
    in_block = False
    for n, raw in enumerate(lines, 1):
        s = raw.strip()
        if in_block:
            if "*/" in s:
                in_block = False
            continue
        if s.startswith("/*"):
            in_block = "*/" not in s
            continue
        if s.startswith(("import ", "export ", "part ")):
            continue
        line = _strip_comment(raw)
        if check_values:
            for rx, what, fix in VALUE_RULES:
                if re.search(rx, line):
                    problems.append(f"{path}:{n}: {what}. Fix: {fix}.\n    {s[:140]}")
        if check_strings:
            for rx, what, fix in STRING_RULES:
                if re.search(rx, line):
                    problems.append(f"{path}:{n}: {what}. Fix: {fix}.\n    {s[:140]}")
            if app_rule.search(line):
                problems.append(f"{path}:{n}: the app name written out. Fix: read it from the app config.\n    {s[:140]}")
    return problems


def main(argv):
    if not argv:
        print(__doc__); return 2
    paths = [p for p in iter_files() if p.endswith(".dart")] if argv == ["--all"] else [rel(a) for a in argv]
    problems = [p for path in paths for p in check_file(path)]
    if problems:
        print("\n".join(problems))
        print(f"\n{len(problems)} problem(s). Rules: .claude/rules/dart.md")
        return 1
    print(f"check_dart: {len(paths)} file(s) clean")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
