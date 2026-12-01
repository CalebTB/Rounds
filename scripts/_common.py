"""Shared helpers for the repo checks. Standard library only."""
import json
import os
import re
from pathlib import Path

ROOT = Path(os.environ.get("ROUNDS_ROOT") or Path(__file__).resolve().parent.parent)

SKIP_DIRS = {".git", ".dart_tool", "build", "node_modules", "Pods", ".gradle", ".idea", ".symlinks",
             "__pycache__", ".fvm", "DerivedData", ".supabase"}
BINARY_EXT = {".png", ".jpg", ".jpeg", ".gif", ".webp", ".ico", ".ttf", ".otf", ".woff", ".woff2", ".zip",
              ".jar", ".keystore", ".jks", ".p8", ".p12", ".mobileprovision", ".pdf", ".lock", ".icns"}


def rel(path):
    return Path(path).resolve().relative_to(ROOT.resolve()).as_posix()


def iter_files(under=""):
    """Yield repo-relative posix paths of text files."""
    base = ROOT / under
    if not base.exists():
        return
    for dirpath, dirnames, filenames in os.walk(base):
        # A folder with a .git file is another git worktree (an agent's, under
        # .claude/worktrees/): its files are its own checkout's, not this one's.
        dirnames[:] = sorted(d for d in dirnames
                             if d not in SKIP_DIRS and not (Path(dirpath) / d / ".git").is_file())
        for name in sorted(filenames):
            p = Path(dirpath) / name
            if p.suffix.lower() in BINARY_EXT:
                continue
            yield p.relative_to(ROOT).as_posix()


def read(path):
    try:
        return (ROOT / path).read_text(encoding="utf-8")
    except (UnicodeDecodeError, OSError):
        return None


def names():
    return json.loads((ROOT / "docs/names.json").read_text(encoding="utf-8"))


def name_patterns(name):
    """Regexes that match a name as a whole name, in its three casings.

    A single word (Rounds) also matches rounds and ROUNDS, inside identifiers
    (rounds_app, RoundsApp) but not inside other words (backgrounds, surrounds).
    A phrase (Sign in as) matches exactly as written.
    """
    if re.fullmatch(r"[A-Za-z][A-Za-z0-9]*", name):
        lower, upper = name.lower(), name.upper()
        cap = name[0].upper() + name[1:]
        pats = {
            cap: re.compile(r"(?<![A-Z])" + re.escape(cap) + r"(?![a-z])"),
            lower: re.compile(r"(?<![A-Za-z])" + re.escape(lower) + r"(?![a-z])"),
            upper: re.compile(r"(?<![A-Za-z])" + re.escape(upper) + r"(?![A-Z])"),
        }
        if lower == cap:
            pats.pop(cap)
        return pats
    return {name: re.compile(r"(?<![A-Za-z0-9_])" + re.escape(name) + r"(?![A-Za-z0-9_])")}


def find_name(name, text):
    """Return [(line_no, variant, line)] for whole-name matches of name in text."""
    hits = []
    pats = name_patterns(name)
    for i, line in enumerate(text.splitlines(), 1):
        for variant, pat in pats.items():
            if pat.search(line):
                hits.append((i, variant, line.strip()[:160]))
                break
    return hits


def frontmatter(text):
    """Parse the simple YAML frontmatter these files use. Returns (dict, body) or (None, text)."""
    if not text.startswith("---\n"):
        return None, text
    end = text.find("\n---", 4)
    if end < 0:
        return None, text
    data, key = {}, None
    for line in text[4:end].splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        m = re.match(r"^([A-Za-z_][\w-]*):\s*(.*)$", line)
        if m:
            key, val = m.group(1), m.group(2).strip()
            data[key] = val.strip("\"'") if val else []
        elif line.lstrip().startswith("- ") and key is not None:
            if not isinstance(data[key], list):
                data[key] = []
            data[key].append(line.lstrip()[2:].strip().strip("\"'"))
    return data, text[end + 4:]
