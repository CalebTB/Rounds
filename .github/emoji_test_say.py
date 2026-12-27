#!/usr/bin/env python3
"""limits-1 Part T, the emoji test: say why a build failed as an annotation.

Usage: emoji_test_say.py error "<title>" <log file>
Picks the lines of a Flutter or Gradle log that say what went wrong, and
prints them as one GitHub annotation, so they can be read from the checks
without opening the log. Throwaway, with its branch.
"""
import re
import sys

level, title, path = sys.argv[1:4]
lines = open(path, encoding="utf-8", errors="replace").read().splitlines()
tells = re.compile(r"^e: |error:|Error:|FAILURE|What went wrong|Could not|Unresolved|not found|AAPT|Execution failed")
picked = []
for i, line in enumerate(lines):
    if tells.search(line):
        picked.extend(lines[i:i + 4])
seen, out = set(), []
for line in picked or lines[-40:]:
    if line.strip() and line not in seen:
        seen.add(line)
        out.append(line)
text = "\n".join(out)[:6000]
text = text.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
print(f"::{level} title={title}::{text}")
