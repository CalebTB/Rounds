#!/usr/bin/env python3
"""Write the push words for the send-push Edge Function from the strings file.

The push* keys in lib/l10n/app_en.arb are the words of every push (Sprint 6,
decision 4). send-push can't read the arb, so this copies them to
supabase/functions/send-push/push_words.json. scripts/check_push_words.py
fails when the two drift apart.

Usage: python3 scripts/export_push_words.py
"""
import json
import re
import sys

from _common import ROOT

ARB = "lib/l10n/app_en.arb"
OUT = "supabase/functions/send-push/push_words.json"
PREFIX = "push"
ABOUT = ("Made by scripts/export_push_words.py from the push* keys in lib/l10n/app_en.arb. "
         "Change the words there, then run the script. Don't edit this file.")

# A push word holds plain {placeholders} and nothing else in braces: the
# server fills them by name, and knows no plurals or selects.
_BRACES = re.compile(r"[{}]")
_PLACEHOLDER = re.compile(r"\{[A-Za-z][A-Za-z0-9]*\}")


def push_keys(arb):
    """The push* keys and their words, sorted by key."""
    return {k: arb[k] for k in sorted(arb)
            if k.startswith(PREFIX) and k[len(PREFIX):len(PREFIX) + 1].isupper()}


def problems_in(words):
    """Push words the server couldn't fill: braces that aren't a plain {name}."""
    out = []
    for key, text in words.items():
        if not isinstance(text, str):
            out.append(f"{ARB}: {key} isn't a string.")
        elif _BRACES.search(_PLACEHOLDER.sub("", text)):
            out.append(f"{ARB}: {key} has more than plain {{placeholders}}: {text}")
    return out


def render(words):
    """The JSON file's text for these words."""
    return json.dumps({"_about": ABOUT, "words": words}, indent=2, ensure_ascii=False) + "\n"


def read_arb():
    path = ROOT / ARB
    if not path.exists():
        return None
    return json.loads(path.read_text(encoding="utf-8"))


def main():
    arb = read_arb()
    if arb is None:
        print(f"export_push_words: no {ARB}")
        return 1
    words = push_keys(arb)
    problems = problems_in(words)
    if problems:
        print("\n".join(problems))
        return 1
    out = ROOT / OUT
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(render(words), encoding="utf-8")
    print(f"export_push_words: wrote {len(words)} words to {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
