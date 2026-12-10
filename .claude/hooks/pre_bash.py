#!/usr/bin/env python3
"""PreToolUse hook for Bash: nothing reaches `main` or `dev` from here.

`main` is the release branch: every merge into it is a new build for users.
Work goes on its own branch, is pushed there, and reaches `dev` through a
pull request that Caleb merges. Before a command runs, this blocks:

- a `git push` that would update `main` or `dev`: named in a refspec, pushed
  from one of them or from a branch that tracks one, or swept up by `--all`
  or `--mirror`;
- a `git commit` while on `main` or `dev`, so the work starts on its own branch;
- a pull request with no base named, one from `main`, and one into `main`
  unless it comes from `dev` (a release) or a `hotfix/` branch;
- merging a pull request;
- making, moving, deleting or pushing a tag: `sprint-<n>` and `v<X.Y.Z>` are made
  only by the GitHub workflows in docs/RELEASES.md.

It reads compound commands (`&&`, `;`, `|`, new lines), follows `cd` and
`git -C`, and looks inside `bash -c`, `eval` and git aliases.
"""
import json
import os
import re
import shlex
import subprocess
import sys

RELEASE = "main"  # every merge here is a new build for users
WORK = "dev"      # sprint work merges here
PROTECTED = (RELEASE, WORK)
HOTFIX = "hotfix/"
NEW_BRANCH = "git switch -c sprint-<n>/<topic>"


def push_blocked(branch):
    return (f"Blocked: this push would update `{branch}`. Nothing is pushed to `{RELEASE}` or `{WORK}` from here. "
            f"Push the work to its own branch and open a pull request into `{WORK}`; Caleb merges it. "
            f"If the work is on `{branch}`, move it to a branch first with `{NEW_BRANCH}`.")


def commit_blocked(branch):
    return (f"Blocked: you're on `{branch}`. Start a branch with `{NEW_BRANCH}`, commit there, "
            f"push it and open a pull request into `{WORK}`.")


PR_FROM_RELEASE = (f"Blocked: a pull request comes from its own branch, not `{RELEASE}`. "
                   f"Create one with `{NEW_BRANCH}`, push it, and open the pull request from it.")
PR_NO_BASE = (f"Blocked: name the branch this pull request merges into. Sprint work goes to `{WORK}`: "
              f"add `--base {WORK}`. Without it the pull request could aim at `{RELEASE}`.")
PR_INTO_RELEASE = (f"Blocked: a merge into `{RELEASE}` is a new build for users. Sprint work goes to `{WORK}`: "
                   f"use `--base {WORK}`. Only `{WORK}` (a release) or a `{HOTFIX}<topic>` branch opens a "
                   f"pull request into `{RELEASE}`, and only when Caleb asks for one.")
PR_FROM_WORK = (f"Blocked: `{WORK}` opens a pull request only into `{RELEASE}`, for a release. "
                f"Other work comes from its own branch: `{NEW_BRANCH}`.")
PR_UNREADABLE = ("Blocked: this pull request's branches can't be read from the command. "
                 "Pass them as fields (`-f head=<branch> -f base=<branch>`), not in a file.")
MERGE = "Blocked: pull requests are merged by Caleb, not from here."
TAG = ("Blocked: tags are made only by GitHub. `sprint-<n>` comes from the \"Tag a sprint\" workflow once Caleb "
       "marks a sprint done, and `v<X.Y.Z>` from the release workflow when a release merges into `main` "
       "(docs/RELEASES.md). Nothing creates, moves, deletes or pushes a tag from here.")

SEPARATOR_CHARS = set("();|&")
WRAPPERS = {"command", "builtin", "env", "exec", "nohup", "time", "sudo"}
SHELLS = {"bash", "sh", "zsh", "dash"}
GIT_OPTS_WITH_VALUE = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--super-prefix", "--config-env"}
PUSH_OPTS_WITH_VALUE = {"-o", "--push-option", "--repo", "--receive-pack", "--exec"}
SWEEPS = {"--all", "--branches", "--mirror"}
TAG_SWEEPS = {"--tags", "--follow-tags"}
TAG_NAME = re.compile(r"(?:refs/tags/)?(?:v\d+\.\d+\.\d+|sprint-\d+(?:\.\d+)?)")
TAG_READ_OPTS_WITH_VALUE = {"--contains", "--no-contains", "--merged", "--no-merged", "--points-at", "--sort",
                            "--format"}
# `git tag` with only these options lists or reads tags and changes nothing.
TAG_READ_OPTS = {"-l", "--list", "-n", "--contains", "--no-contains", "--merged", "--no-merged",
                 "--points-at", "--sort", "--format", "--column", "--no-column", "-i", "--ignore-case", "-v", "--verify"}
# Subcommands that never commit or push, so no alias lookup is needed.
PLAIN_GIT = {"status", "diff", "log", "show", "add", "fetch", "pull", "switch", "checkout", "branch",
             "rev-parse", "config", "stash", "restore", "reset", "merge", "rebase", "remote",
             "ls-files", "init", "clone", "cherry-pick", "worktree", "blame", "grep", "symbolic-ref"}
TAG_SUBCOMMANDS = {"tag"}
ASSIGNMENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
HEREDOC = re.compile(r"(?<!<)<<-?(?!<)\s*(['\"]?)([A-Za-z_][A-Za-z0-9_]*)\1")
MAX_DEPTH = 3


def git(cwd, *args):
    try:
        r = subprocess.run(["git", "-C", cwd, *args], capture_output=True, text=True, timeout=5)
    except (OSError, subprocess.SubprocessError):
        return ""
    return r.stdout.strip() if r.returncode == 0 else ""


def short(ref):
    return ref[len("refs/heads/"):] if ref.startswith("refs/heads/") else ref


def current_branch(cwd):
    return git(cwd, "symbolic-ref", "--quiet", "--short", "HEAD")


def tracked_protected(cwd, branch):
    """The protected branch this branch tracks, or None."""
    tracked = short(git(cwd, "config", "--get", f"branch.{branch}.merge"))
    return tracked if tracked in PROTECTED else None


def strip_heredocs(command):
    """Drop heredoc bodies: they are text, not commands."""
    kept, ends = [], []
    for line in command.split("\n"):
        if ends:
            if line.strip() == ends[0]:
                ends.pop(0)
            continue
        kept.append(line)
        ends = [m.group(2) for m in HEREDOC.finditer(line)]
    return "\n".join(kept)


def tokens(command):
    command = strip_heredocs(command.replace("\\\n", " ")).replace("\n", " ; ")
    try:
        lex = shlex.shlex(command, posix=True, punctuation_chars=True)
        lex.whitespace_split = True
        lex.commenters = ""
        return list(lex)
    except ValueError:
        # Unbalanced quotes: read it roughly rather than not at all.
        rough = re.sub(r"(&&|\|\||[;|&()])", r" \1 ", command)
        return rough.replace('"', " ").replace("'", " ").split()


def segments(toks):
    """Split tokens into simple commands, dropping redirections and their targets."""
    seg, skip_next = [], False
    for t in toks:
        if skip_next:
            skip_next = False
        elif t and set(t) <= SEPARATOR_CHARS:
            if seg:
                yield seg
            seg = []
        elif t and ("<" in t or ">" in t) and set(t) <= set("<>&|"):
            skip_next = True
        else:
            seg.append(t)
    if seg:
        yield seg


def unwrap(seg):
    """Drop leading VAR=value words and wrappers such as `env` or `command`."""
    while seg:
        if ASSIGNMENT.match(seg[0]):
            seg = seg[1:]
        elif os.path.basename(seg[0]) in WRAPPERS:
            seg = seg[1:]
            while seg and seg[0].startswith("-"):
                seg = seg[1:]
        else:
            break
    return seg


def resolve(cwd, path):
    return os.path.normpath(os.path.join(cwd, os.path.expanduser(os.path.expandvars(path))))


def check(command, cwd, depth=0):
    """Return why the command is blocked, or None."""
    for seg in segments(tokens(command)):
        seg = unwrap(seg)
        if not seg:
            continue
        prog, args = os.path.basename(seg[0]), seg[1:]
        why = None
        if prog == "cd":
            target = next((a for a in args if a not in ("-L", "-P", "--")), "~")
            if target != "-":
                cwd = resolve(cwd, target)
        elif prog == "git":
            why = check_git(args, cwd, depth)
        elif prog == "gh":
            why = check_gh(args, cwd)
        elif prog in SHELLS and depth < MAX_DEPTH:
            script = next((args[i + 1] for i, a in enumerate(args[:-1])
                           if re.fullmatch(r"-[A-Za-z]*c[A-Za-z]*", a)), None)
            why = check(script, cwd, depth + 1) if script else None
        elif prog == "eval" and depth < MAX_DEPTH:
            why = check(" ".join(args), cwd, depth + 1)
        if why:
            return why
    return None


def check_git(args, cwd, depth):
    i = 0
    while i < len(args) and args[i].startswith("-"):
        if args[i] in GIT_OPTS_WITH_VALUE and i + 1 < len(args):
            if args[i] == "-C":
                cwd = resolve(cwd, args[i + 1])
            i += 2
        else:
            i += 1
    if i >= len(args):
        return None
    sub, rest = args[i], args[i + 1:]
    if sub not in PLAIN_GIT and sub not in ("push", "commit", "tag"):
        alias = git(cwd, "config", "--get", f"alias.{sub}")
        if alias.startswith("!") and depth < MAX_DEPTH:
            return check(alias[1:] + " " + " ".join(shlex.quote(a) for a in rest), cwd, depth + 1)
        if alias:
            words = alias.split()
            sub, rest = words[0], words[1:] + rest
    if sub == "tag" and tag_changes(rest):
        return TAG
    if sub == "push":
        if push_touches_tag(rest, cwd):
            return TAG
        reached = push_reaches_protected(rest, cwd)
        if reached:
            return push_blocked(reached)
    if sub == "commit" and current_branch(cwd) in PROTECTED:
        return commit_blocked(current_branch(cwd))
    return None


def push_reaches_protected(args, cwd):
    """The protected branch this push would update, or None."""
    positional, sweep, repo_option, only_positional = [], False, False, False
    i = 0
    while i < len(args):
        a = args[i]
        i += 1
        if only_positional or not a.startswith("-") or a == "-":
            positional.append(a)
        elif a == "--":
            only_positional = True
        elif a in SWEEPS:
            sweep = True
        elif a in PUSH_OPTS_WITH_VALUE:
            repo_option = repo_option or a == "--repo"
            i += 1
        elif a.startswith("--repo="):
            repo_option = True
    if sweep:
        return RELEASE
    # With --repo, a lone word could be the repository or a refspec: check it as a refspec.
    specs = positional if repo_option else positional[1:]
    if not specs:
        branch = current_branch(cwd)
        if not branch:
            return None
        if branch in PROTECTED:
            return branch
        if git(cwd, "config", "--get", "push.default") == "matching":
            return RELEASE
        return tracked_protected(cwd, branch)
    return next((d for d in (destination(spec, cwd) for spec in specs) if d in PROTECTED), None)


def is_tag(cwd, name):
    try:
        return subprocess.run(["git", "-C", cwd, "show-ref", "--verify", "--quiet", f"refs/tags/{name}"],
                              capture_output=True, timeout=5).returncode == 0
    except (OSError, subprocess.SubprocessError):
        return False


def tag_changes(args):
    """True when `git tag` would make, move or delete a tag rather than list them."""
    names, opts, i = [], [], 0
    while i < len(args):
        a = args[i]
        i += 1
        if not a.startswith("-"):
            names.append(a)
            continue
        opt = a.split("=", 1)[0]
        opt = "-n" if re.fullmatch(r"-n\d*", opt) else opt
        if opt not in TAG_READ_OPTS:
            return True
        opts.append(opt)
        if opt in TAG_READ_OPTS_WITH_VALUE and "=" not in a and i < len(args):
            i += 1
    listing = any(o in ("-l", "--list", "-n", "-v", "--verify") for o in opts)
    return bool(names) and not listing


def push_touches_tag(args, cwd):
    """True when a push would send, move or delete a tag."""
    if any(a in TAG_SWEEPS or a.startswith("--follow-tags") for a in args):
        return True
    positional = [a for a in args if not a.startswith("-")]
    for spec in positional[1:]:
        spec = spec.lstrip("+")
        if spec == "tag" or "refs/tags/" in spec:
            return True
        for side in spec.split(":"):
            if side and (TAG_NAME.fullmatch(side) or is_tag(cwd, side)):
                return True
    return False


def destination(spec, cwd):
    spec = spec.lstrip("+")
    src, _, dst = spec.partition(":")
    dst = dst or src
    if dst in ("HEAD", "@"):
        dst = current_branch(cwd) or dst
    return short(dst)


def option_value(args, names):
    for i, a in enumerate(args):
        for name in names:
            if a == name and i + 1 < len(args):
                return args[i + 1]
            if a.startswith(name + "="):
                return a[len(name) + 1:]
    return None


API_FIELD_OPTS = {"-f", "-F", "--field", "--raw-field"}
API_WRITE_METHODS = {"POST", "PUT", "PATCH"}


def api_fields(args):
    """The `key=value` fields of a `gh api` call."""
    fields = {}
    for i, a in enumerate(args):
        pair = None
        if a in API_FIELD_OPTS and i + 1 < len(args):
            pair = args[i + 1]
        elif a.startswith(("--field=", "--raw-field=")):
            pair = a.split("=", 1)[1]
        elif len(a) > 2 and a[:2] in ("-f", "-F") and "=" in a:
            pair = a[2:]
        if pair and "=" in pair:
            key, _, value = pair.partition("=")
            fields[key] = value
    return fields


def pull_request_blocked(head, base):
    """Why a pull request from `head` into `base` is blocked, or None."""
    head = (head or "").split(":")[-1]
    if head == RELEASE:
        return PR_FROM_RELEASE
    if not base:
        return PR_NO_BASE
    if base == RELEASE and not (head == WORK or head.startswith(HOTFIX)):
        return PR_INTO_RELEASE
    if head == WORK and base != RELEASE:
        return PR_FROM_WORK
    return None


def check_gh(args, cwd):
    if len(args) >= 2 and args[0] == "release" and args[1] in ("create", "delete", "edit"):
        return TAG
    if len(args) >= 2 and args[0] == "pr":
        if args[1] == "merge":
            return MERGE
        if args[1] == "create":
            head = option_value(args[2:], ("--head", "-H")) or current_branch(cwd)
            return pull_request_blocked(head, option_value(args[2:], ("--base", "-B")))
    if args and args[0] == "api":
        rest = args[1:]
        if any(re.search(r"pulls/\d+/merge\b|/merges\b", a) for a in rest):
            return MERGE
        if any(re.search(r"/git/(refs/)?tags\b|/releases/?$", a) for a in rest) or \
                any(v.startswith("refs/tags/") for v in api_fields(rest).values()):
            method = (option_value(rest, ("--method", "-X")) or "").upper()
            if api_fields(rest) or method in API_WRITE_METHODS | {"DELETE"}:
                return TAG
        if any(re.search(r"/pulls/?$", a) for a in rest):
            fields = api_fields(rest)
            method = (option_value(rest, ("--method", "-X")) or "").upper()
            in_file = option_value(rest, ("--input",)) is not None
            if in_file:
                return PR_UNREADABLE
            if fields or method in API_WRITE_METHODS:
                return pull_request_blocked(fields.get("head") or current_branch(cwd), fields.get("base"))
    return None


def main():
    try:
        data = json.load(sys.stdin)
    except ValueError:
        return 0
    command = (data.get("tool_input") or {}).get("command") or ""
    if "git" not in command and "gh" not in command:
        return 0
    cwd = data.get("cwd") or os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
    why = check(command, cwd)
    if why:
        print(why, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
