#!/usr/bin/env python3
"""Release check: the friends' build can't reach "Sign in as" (Sprint 4, decision 11)
or the stand-in for Apple's store (plus-1, Decided 13), nor Test pass, which
turns a group's Rounds+ on with no purchase (plus-1, Builds 8).

Builds nothing. Reads lib/ for every use of the stand-in sign-in outside its
own folder (lib/core/auth/stand_in/): the Sign in as screen and its link,
the test people, their password and TEST_PEOPLE_PASSWORD; and for every use
of the stand-in store and of the Test pass control outside their own files. Each must sit inside a guard on
`kReleaseMode`, Flutter's constant that is true in a release build, in one of
the shapes listed in GUARDS below:

  a ternary   `kReleaseMode ? '' : ...`, the use in its other half;
  a block     whose first statement is `if (kReleaseMode) return` or
              `if (kReleaseMode) { throw`, the use after it;
  a flag      `final x = !kReleaseMode && ...;`, the use inside the
              element `if (x) ...(...)` it switches;
  a hand-off  that only reads a provider whose block is guarded.

A use in a file GUARDS doesn't list, a use outside its file's guards, or a
guard that is gone, fails. So does a `kReleaseMode` of the app's own.
Import lines are left alone: an import reaches nothing by itself.

Usage: python3 scripts/check_release_guards.py
Exit 0 when clean, 1 when the release build could reach the stand-in.
"""
import re
import sys

from _common import ROOT, iter_files, read

# The stand-ins themselves: a folder, and two files.
STAND_INS = ("lib/core/auth/stand_in/", "lib/features/plus/store/stand_in_plus_store.dart",
             "lib/features/plus/manage/test_pass_control.dart")
SKIP = ("lib/l10n/",)  # the words alone reach nothing

# What only development and profile builds may reach.
REACHES = [
    (r"\bSignInAsScreen\b", "the Sign in as screen"),
    (r"\bSignInAsController\b|\bsignInAsControllerProvider\b", "the Sign in as screen's state"),
    (r"\bStandInAuth\b", "the stand-in sign-in"),
    (r"\bstandInAuthProvider\b", "the stand-in sign-in"),
    (r"\bsignInAsProvider\b", "the stand-in sign-in"),
    (r"\btestPeople\b", "the test people"),
    (r"\bTestPerson\b", "a test person"),
    (r"\btestPeoplePassword\b", "the test people's password"),
    (r"TEST_PEOPLE_PASSWORD", "the test people's password"),
    (r"\bwelcomeSignInAsTestPerson\b", "the Sign in as link"),
    (r"\.(?:go|push|replace|pushReplacement|goNamed|pushNamed)\(\s*AppRoutes\.signInAs\b",
     "a way to the Sign in as place"),
    (r"\bsignInAsSegment\b", "the Sign in as route"),
    (r"\bStandInPlusStore\b", "the stand-in store"),
    (r"\bTestPassControl\b", "the Test pass control"),
]

# file: [(kind, pattern)]. Each guard must be found, and every use in the
# file must sit inside one.
GUARDS = {
    "lib/core/config/app_config.dart": [
        ("ternary", r"static const testPeoplePassword = kReleaseMode\s*\?\s*''\s*:"
                    r"\s*String\.fromEnvironment\(\s*'TEST_PEOPLE_PASSWORD'\s*\)\s*;"),
    ],
    "lib/core/auth/auth_providers.dart": [
        ("required", r"final signInAsOfferedProvider = Provider<bool>\(\s*\(ref\)\s*=>\s*!kReleaseMode\s*,?\s*\);"),
        ("block", r"final standInAuthProvider = Provider<StandInAuth>\(\s*\(ref\)\s*\{"),
        ("hand-off", r"final signInAsProvider = Provider<SignInAs>\(\s*\(ref\)\s*=>"
                     r"\s*ref\.watch\(standInAuthProvider\)\s*,?\s*\);"),
    ],
    # lib/core/auth/account_button.dart read the test people's names until
    # Sprint 11, when it began reading the group instead (decision 19). It
    # is off this list, so a use there now fails as unlisted.
    "lib/core/navigation/app_router.dart": [("flag", "signInAs")],
    "lib/features/sign_in/welcome_actions.dart": [("flag", "testPeople")],
    # The places' names, written once. A name reaches nothing without the
    # route app_router.dart builds behind its flag.
    "lib/core/navigation/app_routes.dart": [
        ("name", r"static const signInAs = '\$welcome/\$signInAsSegment';"),
        ("name", r"static const signInAsSegment = '[a-z-]+';"),
    ],
    "lib/features/plus/store/plus_store_providers.dart": [
        ("block", r"final plusStoreProvider = Provider<PlusStore>\(\s*\(ref\)\s*\{"),
    ],
    "lib/features/plus/manage/test_pass_slot.dart": [("flag", "testPass")],
}

BLOCK_GUARD = re.compile(r"\s*if \(kReleaseMode\) (?:return\b[^;]*;|\{\s*throw\b)")


def strip_comments(text):
    """The text with // comments blanked to spaces, so offsets and lines hold."""
    out, i, quote = [], 0, None
    while i < len(text):
        c = text[i]
        if quote:
            out.append(c)
            if c == "\\" and i + 1 < len(text):
                out.append(text[i + 1])
                i += 2
                continue
            if c == quote or c == "\n":
                quote = None
        elif c in "'\"":
            quote = c
            out.append(c)
        elif text.startswith("//", i):
            end = text.find("\n", i)
            end = len(text) if end < 0 else end
            out.append(" " * (end - i))
            i = end
            continue
        else:
            out.append(c)
        i += 1
    return "".join(out)


def closing(text, start, open_ch, close_ch):
    """The offset just past the bracket that closes the one at start."""
    depth = 0
    for i in range(start, len(text)):
        if text[i] == open_ch:
            depth += 1
        elif text[i] == close_ch:
            depth -= 1
            if depth == 0:
                return i + 1
    return len(text)


def spans_for(path, code, guards):
    """The guarded spans in code, and the problems with its guards."""
    spans, problems = [], []
    for kind, pattern in guards:
        if kind == "flag":
            define = re.search(rf"\bfinal {pattern} = !kReleaseMode &&[^;]*;", code)
            if not define:
                problems.append(f"{path}: `final {pattern} = !kReleaseMode && ...;` is gone.")
                continue
            if re.search(rf"(?<![\w.]){pattern}\s*=(?!=)", code[define.end():]):
                problems.append(f"{path}: `{pattern}` is set again after its kReleaseMode guard.")
            spans.append((define.start(), define.end()))
            found = False
            for use in re.finditer(rf"\bif \({pattern}\)\s*", code):
                paren = code.find("(", use.end())
                if paren < 0:
                    continue
                spans.append((use.start(), closing(code, paren, "(", ")")))
                found = True
            if not found:
                problems.append(f"{path}: nothing is switched by `if ({pattern})`.")
            continue
        match = re.search(pattern, code)
        if not match:
            problems.append(f"{path}: the {kind} guard is gone or changed:\n    {pattern}")
            continue
        if kind == "required":
            continue
        if kind == "block":
            brace = match.end() - 1
            if not BLOCK_GUARD.match(code, brace + 1):
                problems.append(f"{path}: the block at line {line_of(code, brace)} no longer starts "
                                "with `if (kReleaseMode) return` or `if (kReleaseMode) { throw`.")
                continue
            spans.append((match.start(), closing(code, brace, "{", "}")))
        else:
            spans.append((match.start(), match.end()))
    return spans, problems


def line_of(text, offset):
    return text.count("\n", 0, offset) + 1


def check():
    problems = []
    for path in iter_files("lib"):
        if not path.endswith(".dart") or path.startswith(STAND_INS) or path.startswith(SKIP):
            continue
        code = strip_comments(read(path) or "")
        for own in re.finditer(r"(?:\b(?:const|final|var|bool)\s+kReleaseMode\b|\bkReleaseMode\s*=[^=])", code):
            problems.append(f"{path}:{line_of(code, own.start())}: a kReleaseMode of its own. "
                            "Use Flutter's, from package:flutter/foundation.dart.")
        uses = []
        for pattern, what in REACHES:
            for m in re.finditer(pattern, code):
                line_start = code.rfind("\n", 0, m.start()) + 1
                if re.match(r"\s*(?:import|export)\s", code[line_start:]):
                    continue
                uses.append((m.start(), m.group(0), what))
        if not uses:
            continue
        if path not in GUARDS:
            for offset, text, what in uses:
                problems.append(f"{path}:{line_of(code, offset)}: {what} (`{text}`) where no guard is "
                                "listed. Put it behind kReleaseMode and add the guard to GUARDS in "
                                "scripts/check_release_guards.py.")
            continue
        if not re.search(r"import 'package:flutter/foundation\.dart'(?: show [\w, ]*\bkReleaseMode\b)?;",
                         code) and any(kind != "name" for kind, _ in GUARDS[path]):
            problems.append(f"{path}: kReleaseMode isn't Flutter's: import it from "
                            "package:flutter/foundation.dart.")
        spans, broken = spans_for(path, code, GUARDS[path])
        problems += broken
        for offset, text, what in uses:
            if not any(start <= offset < end for start, end in spans):
                problems.append(f"{path}:{line_of(code, offset)}: {what} (`{text}`) outside its "
                                "kReleaseMode guard.")
    return problems


def main():
    if not (ROOT / "lib").exists():
        print("check_release_guards: no lib/ yet")
        return 0
    problems = check()
    if problems:
        print("\n".join(problems))
        print(f"\n{len(problems)} way(s) a release build could reach a stand-in (\"Sign in as\", Sprint 4, "
              "decision 11; Apple's store and Test pass, plus-1).")
        return 1
    print("check_release_guards: clean")
    return 0


if __name__ == "__main__":
    sys.exit(main())
