#!/usr/bin/env python3
"""PreToolUse hook for Bash: nothing reaches `main` from here.

Work goes on its own branch, is pushed there, and reaches `main` through a
pull request that Caleb merges. Before a command runs, this blocks:

- a `git push` that would update `main`: named in a refspec, pushed from
  `main` or from a branch that tracks it, or swept up by `--all` or `--mirror`;
- a `git commit` while on `main`, so the work starts on its own branch;
- `gh pr create` from `main`, and merging a pull request.

It reads compound commands (`&&`, `;`, `|`, new lines), follows `cd` and
`git -C`, and looks inside `bash -c`, `eval` and git aliases.
"""
import json
import os
import re
import shlex
import subprocess
import sys

PROTECTED = "main"
NEW_BRANCH = "git switch -c sprint-<n>/<topic>"

PUSH = (f"Blocked: this push would update `{PROTECTED}`. Nothing is pushed to `{PROTECTED}` from here. "
        f"Push the work to its own branch and open a pull request; Caleb merges it. "
        f"If the work is on `{PROTECTED}`, move it to a branch first with `{NEW_BRANCH}`.")
COMMIT = (f"Blocked: you're on `{PROTECTED}`. Start a branch with `{NEW_BRANCH}`, commit there, "
          f"push it and open a pull request.")
PR_FROM_PROTECTED = (f"Blocked: a pull request comes from its own branch, not `{PROTECTED}`. "
                     f"Create one with `{NEW_BRANCH}`, push it, and open the pull request from it.")
MERGE = "Blocked: pull requests are merged by Caleb, not from here."

SEPARATOR_CHARS = set("();|&")
WRAPPERS = {"command", "builtin", "env", "exec", "nohup", "time", "sudo"}
SHELLS = {"bash", "sh", "zsh", "dash"}
GIT_OPTS_WITH_VALUE = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--super-prefix", "--config-env"}
PUSH_OPTS_WITH_VALUE = {"-o", "--push-option", "--repo", "--receive-pack", "--exec"}
SWEEPS = {"--all", "--branches", "--mirror"}
# Subcommands that never commit or push, so no alias lookup is needed.
PLAIN_GIT = {"status", "diff", "log", "show", "add", "fetch", "pull", "switch", "checkout", "branch",
             "rev-parse", "config", "stash", "restore", "reset", "merge", "rebase", "tag", "remote",
             "ls-files", "init", "clone", "cherry-pick", "worktree", "blame", "grep", "symbolic-ref"}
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


def tracks_protected(cwd, branch):
    return short(git(cwd, "config", "--get", f"branch.{branch}.merge")) == PROTECTED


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
    if sub not in PLAIN_GIT and sub not in ("push", "commit"):
        alias = git(cwd, "config", "--get", f"alias.{sub}")
        if alias.startswith("!") and depth < MAX_DEPTH:
            return check(alias[1:] + " " + " ".join(shlex.quote(a) for a in rest), cwd, depth + 1)
        if alias:
            words = alias.split()
            sub, rest = words[0], words[1:] + rest
    if sub == "push" and push_reaches_protected(rest, cwd):
        return PUSH
    if sub == "commit" and current_branch(cwd) == PROTECTED:
        return COMMIT
    return None


def push_reaches_protected(args, cwd):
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
        return True
    # With --repo, a lone word could be the repository or a refspec: check it as a refspec.
    specs = positional if repo_option else positional[1:]
    if not specs:
        branch = current_branch(cwd)
        if not branch:
            return False
        if branch == PROTECTED or git(cwd, "config", "--get", "push.default") == "matching":
            return True
        return tracks_protected(cwd, branch)
    return any(destination(spec, cwd) == PROTECTED for spec in specs)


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


def check_gh(args, cwd):
    if len(args) >= 2 and args[0] == "pr":
        if args[1] == "merge":
            return MERGE
        if args[1] == "create":
            head = option_value(args[2:], ("--head", "-H"))
            if head is None:
                head = current_branch(cwd)
            if head.split(":")[-1] == PROTECTED:
                return PR_FROM_PROTECTED
    if args and args[0] == "api" and any(re.search(r"pulls/\d+/merge\b|/merges\b", a) for a in args[1:]):
        return MERGE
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
