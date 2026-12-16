#!/usr/bin/env python3
"""Decide whether a change to `main` is a release, and check it is ready.

A merge into `main` that changes the app is a release: it needs a version in
pubspec.yaml that has never been tagged, a build number higher than the last
release's, its notes in docs/releases/v<version>.md with "What's new" and
"Preview cards", and the app's preview cards (lib/features/whats_new/) for
that same version. Every release has preview cards, a hotfix too (Caleb,
Dec 16, 2026). A merge that only
changes things the app doesn't ship (the website, docs, design, tests, the
checks, CI) is not a release and needs none of that. docs/RELEASES.md has
the whole process.

Usage:
  python3 scripts/release.py check

Prints what it found. Exit 0 when the change is fine as it is (a release that
is ready, or not a release), 1 when a release is missing something. In GitHub
Actions it also writes `release`, `tag`, `version`, `build`, `previous` and
`notes` to $GITHUB_OUTPUT for the steps that follow.
"""
import os
import re
import subprocess
import sys

from _common import ROOT

# Paths that never reach the app on a phone. A change to anything else (lib/,
# ios/, android/, assets/, supabase/, pubspec.yaml, ...) is a change to what
# people use, so it goes out as a release.
NOT_THE_APP = ("web/", "docs/", "design/", "test/", "integration_test/", "scripts/", ".github/", ".claude/")
NOT_THE_APP_FILES = {".gitignore", "LICENSE", "analysis_options.yaml"}
NOTES_DIR = "docs/releases"
WHATS_NEW = "## What's new"
WHATS_NEW_LIMIT = 4000  # App Store Connect's limit for "What's New in This Version"
PREVIEW_CARDS = "## Preview cards"
ALSO_NEW = "Also new"  # the last window's heading in "Preview cards"; not a card of its own
# The app's cards for one release, and the version they are for, written as
# `const whatsNewVersion = '1.6.0';` (whats-new-1, Part G's note).
CARDS_FILE = "lib/features/whats_new/release_cards.dart"
CARDS_VERSION = re.compile(r"^const\s+whatsNewVersion\s*=\s*'([^']*)'\s*;", re.M)
CARD = re.compile(r"^###\s+(.+?)\s*$", re.M)
PLACEHOLDER = re.compile(r"^<.*>$")  # a heading still as the template wrote it

VERSION_LINE = re.compile(r"^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$", re.M)
TAG = re.compile(r"^v(\d+)\.(\d+)\.(\d+)$")


def git(*args, check=True):
    done = subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True)
    if check and done.returncode != 0:
        sys.exit(f"git {' '.join(args)} failed: {done.stderr.strip()}")
    return done.stdout.strip()


def parse_version(pubspec_text):
    """(major, minor, patch), build from a pubspec's `version: 1.2.3+4`."""
    m = VERSION_LINE.search(pubspec_text or "")
    if not m:
        return None, None
    return tuple(int(x) for x in m.group(1, 2, 3)), int(m.group(4))


def latest_tag():
    """The highest vX.Y.Z tag in the repo, or None."""
    tags = [t for t in git("tag", "--list", "v*").splitlines() if TAG.match(t)]
    if not tags:
        return None
    return max(tags, key=lambda t: tuple(int(x) for x in TAG.match(t).groups()))


def is_app_path(path):
    if path in NOT_THE_APP_FILES or path.startswith(NOT_THE_APP):
        return False
    return not (path.endswith(".md") and "/" not in path)  # README.md, CLAUDE.md


def section(notes_text, heading):
    """The text under a '## ' heading, up to the next heading of that level."""
    match = re.search(rf"^{re.escape(heading)}\s*$", notes_text, flags=re.M)
    if not match:
        return None
    part = notes_text[match.end():]
    part = re.split(r"^## ", part, maxsplit=1, flags=re.M)[0]
    return re.sub(r"<!--.*?-->", "", part, flags=re.S).strip()  # the template's guidance doesn't count


def whats_new(notes_text):
    """The words for the store, under '## What's new'."""
    return section(notes_text, WHATS_NEW)


def preview_cards(notes_text):
    """The titles of the cards under '## Preview cards', or None with no such section.

    Each card is a '### ' heading. 'Also new' is the last window's list, not a
    card, and a heading still in the template's <angle brackets> isn't one either.
    """
    text = section(notes_text, PREVIEW_CARDS)
    if text is None:
        return None
    titles = CARD.findall(text)
    return [t for t in titles if t.strip().lower() != ALSO_NEW.lower() and not PLACEHOLDER.match(t.strip())]


def cards_version():
    """(version, problem): the version the app's preview cards are for."""
    path = ROOT / CARDS_FILE
    if not path.exists():
        return None, (f"{CARDS_FILE} is missing, so the app has no preview cards. Every release has them, "
                      f"a hotfix too: write them at release prep (docs/RELEASES.md, step 1).")
    match = CARDS_VERSION.search(path.read_text(encoding="utf-8"))
    if not match:
        return None, (f"{CARDS_FILE} has no `const whatsNewVersion = 'X.Y.Z';` line, so the release check "
                      f"can't tell which release its cards are for.")
    return match.group(1), None


def decide():
    """(problems, facts). facts['release'] is True when this is a release."""
    pubspec = (ROOT / "pubspec.yaml").read_text(encoding="utf-8") if (ROOT / "pubspec.yaml").exists() else ""
    version, build = parse_version(pubspec)
    if version is None:
        return ["pubspec.yaml has no `version: X.Y.Z+N` line."], {"release": False}
    name = ".".join(str(x) for x in version)
    tag = f"v{name}"
    previous = latest_tag()
    facts = {"release": False, "tag": tag, "version": name, "build": str(build),
             "previous": previous or "", "notes": f"{NOTES_DIR}/{tag}.md"}

    head = git("rev-parse", "HEAD")
    if git("tag", "--list", tag) and git("rev-list", "-n", "1", tag) == head:
        print(f"{tag} is already tagged on this commit. Nothing to release.")
        return [], facts

    if previous:
        changed = [p for p in git("diff", "--name-only", f"{previous}...HEAD").splitlines() if p]
        app = [p for p in changed if is_app_path(p)]
        if not app:
            print(f"Nothing the app ships has changed since {previous}, so this is not a release.")
            return [], facts
        print(f"Changed in the app since {previous}:")
        for p in app[:20]:
            print(f"  {p}")
        if len(app) > 20:
            print(f"  ...and {len(app) - 20} more")
    else:
        print("No release has been tagged yet, so this is the first one.")

    facts["release"] = True
    problems = []
    if git("tag", "--list", tag):
        problems.append(f"{tag} is already tagged on another commit. Raise the version in pubspec.yaml "
                        f"(see docs/RELEASES.md for which number).")
    if previous:
        prev_version = tuple(int(x) for x in TAG.match(previous).groups())
        prev_build = parse_version(git("show", f"{previous}:pubspec.yaml", check=False))[1]
        if version <= prev_version:
            problems.append(f"The version in pubspec.yaml, {name}, has to be higher than the last release, "
                            f"{previous[1:]}.")
        if prev_build is not None and build <= prev_build:
            problems.append(f"The build number in pubspec.yaml, {build}, has to be higher than the last "
                            f"release's, {prev_build}. App Store Connect refuses a build number it has seen.")

    notes = ROOT / facts["notes"]
    if not notes.exists():
        problems.append(f"{facts['notes']} is missing. Copy docs/releases/TEMPLATE.md to it and fill it in.")
    else:
        text = whats_new(notes.read_text(encoding="utf-8"))
        if not text:
            problems.append(f"{facts['notes']} needs a \"{WHATS_NEW}\" section with the words for the store.")
        elif len(text) > WHATS_NEW_LIMIT:
            problems.append(f"{facts['notes']}: \"What's new\" is {len(text)} characters; "
                            f"the App Store takes up to {WHATS_NEW_LIMIT}.")
        cards = preview_cards(notes.read_text(encoding="utf-8"))
        if cards is None:
            problems.append(f"{facts['notes']} needs a \"{PREVIEW_CARDS}\" section. Every release shows a "
                            f"What's new preview, a fixes-only one too.")
        elif not cards:
            problems.append(f"{facts['notes']}: \"Preview cards\" needs at least one card (a \"### \" title "
                            f"other than \"{ALSO_NEW}\"). A fixes-only release gets one, such as what got "
                            f"fixed or smoother.")

    shown, problem = cards_version()
    if problem:
        problems.append(problem)
    elif shown != name:
        problems.append(f"The app's preview cards are for {shown or 'no version'}, but this release is {name}. "
                        f"Write this release's cards in lib/features/whats_new/ and set whatsNewVersion "
                        f"to '{name}'.")
    return problems, facts


def main():
    if sys.argv[1:] != ["check"]:
        sys.exit(__doc__)
    problems, facts = decide()
    if facts.get("release") and not problems:
        print(f"Ready to release {facts['tag']} (build {facts['build']}).")
    for p in problems:
        print(f"::error title=Release not ready::{p}" if os.environ.get("GITHUB_ACTIONS") else f"- {p}")
    out = os.environ.get("GITHUB_OUTPUT")
    if out and not problems:
        with open(out, "a", encoding="utf-8") as f:
            for key in ("release", "tag", "version", "build", "previous", "notes"):
                value = facts.get(key, "")
                f.write(f"{key}={str(value).lower() if isinstance(value, bool) else value}\n")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
