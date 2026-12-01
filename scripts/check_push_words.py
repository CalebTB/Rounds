#!/usr/bin/env python3
"""Push words check: send-push's push_words.json matches the strings file.

Fails when a push* key in lib/l10n/app_en.arb is changed, added or removed
without running scripts/export_push_words.py, when the JSON is edited by
hand, or when a push word has more than plain {placeholders}.

Usage: python3 scripts/check_push_words.py
Exit 0 when they match (or there is no strings file yet), 1 when they don't.
"""
import sys

from _common import ROOT
from export_push_words import ARB, OUT, problems_in, push_keys, read_arb, render


def check():
    arb = read_arb()
    if arb is None:
        return []
    words = push_keys(arb)
    problems = problems_in(words)
    out = ROOT / OUT
    if not words and not out.exists():
        return problems
    if not out.exists():
        problems.append(f"{OUT}: missing, but {ARB} has push words.")
    elif out.read_text(encoding="utf-8") != render(words):
        problems.append(f"{OUT}: doesn't match the push* keys in {ARB}.")
    return problems


def main():
    problems = check()
    if problems:
        print("\n".join(problems))
        print("\nRun python3 scripts/export_push_words.py after changing a push* key.")
        return 1
    print("check_push_words: clean")
    return 0


if __name__ == "__main__":
    sys.exit(main())
