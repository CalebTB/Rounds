#!/usr/bin/env python3
"""Bring every open pull request into `dev` up to date with `dev`.

Run by .github/workflows/update-pull-requests.yml after each merge into
`dev`. It does what the "Update branch" button does, on each pull request
that is behind, and leaves these alone:

  - one that brings `main` back into `dev`: from `main` itself, or from any
    branch holding a commit of `main` that `dev` doesn't have yet. Updating
    one from `main` would push `dev` onto `main`, which is a release;
  - a `hotfix/` branch, or a branch that is also in a pull request into
    another branch: `dev` would ride along into `main`;
  - a pull request from a fork, whose code nobody has looked at yet;
  - a draft, which is still being worked on;
  - one that conflicts with `dev`, which someone has to resolve.

Usage: python3 scripts/update_pull_requests.py [--dry-run]

Reads with GH_TOKEN and updates with UPDATE_BRANCHES_TOKEN. Without the
second it changes nothing and says so. Exit 1 when GitHub refuses the token.
"""
import json
import os
import subprocess
import sys

from _common import ROOT

BASE = "dev"
RELEASE = "main"
NEVER = (RELEASE, BASE)
HOTFIX = "hotfix/"
TOKEN = "UPDATE_BRANCHES_TOKEN"


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True)


def git_ok(*args):
    """git's output, or stop: a question git can't answer isn't a yes."""
    done = git(*args)
    if done.returncode != 0:
        sys.exit(f"git {' '.join(args)} failed: {done.stderr.strip()}")
    return done.stdout.strip()


def gh(*args, token=None):
    env = dict(os.environ, GH_TOKEN=token) if token else None
    return subprocess.run(["gh", "api", *args], cwd=ROOT, env=env, capture_output=True, text=True)


def is_in(commit, branch):
    """Whether the branch already has the commit."""
    done = git("merge-base", "--is-ancestor", commit, f"origin/{branch}")
    if done.returncode not in (0, 1):
        sys.exit(f"Can't compare {commit[:7]} with {branch}: {done.stderr.strip()}")
    return done.returncode == 0


def carries_main(head):
    """Whether head has a commit of `main` that `dev` doesn't have yet."""
    shared = git_ok("merge-base", "--all", f"origin/{RELEASE}", head).split()
    return any(not is_in(commit, BASE) for commit in shared)


def conflicts(head):
    done = git("merge-tree", "--write-tree", f"origin/{BASE}", head)
    if done.returncode not in (0, 1):
        sys.exit(f"Can't try merging {BASE} into {head[:7]}: {done.stderr.strip()}")
    return done.returncode == 1


def why_not(pull, repo, elsewhere):
    """Why this pull request is left alone, or None when it should be updated."""
    head = pull["head"]
    if ((head["repo"] or {}).get("full_name") or "").lower() != repo.lower():
        return "it comes from a fork"
    if head["ref"] in NEVER or carries_main(head["sha"]):
        return f"it brings {RELEASE} back into {BASE}"
    if head["ref"].startswith(HOTFIX):
        return "it is a hotfix branch"
    if head["ref"] in elsewhere:
        return f"its branch is also in a pull request into {elsewhere[head['ref']]}"
    if pull["draft"]:
        return "it is a draft"
    if not int(git_ok("rev-list", "--count", f"{head['sha']}..origin/{BASE}")):
        return "it is up to date"
    if conflicts(head["sha"]):
        return f"it conflicts with {BASE}; resolve that on its branch"
    return None


def open_pulls(repo):
    done = gh("--paginate", "--slurp", f"repos/{repo}/pulls?state=open&per_page=100")
    if done.returncode != 0:
        sys.exit(f"Can't list the open pull requests: {done.stderr.strip()}")
    return [pull for page in json.loads(done.stdout) for pull in page]


def update(repo, pull, token):
    """Update one pull request. Returns what went wrong, or None."""
    # expected_head_sha: a push since the list was read wins, and is left be.
    done = gh("-X", "PUT", f"repos/{repo}/pulls/{pull['number']}/update-branch",
              "-f", f"expected_head_sha={pull['head']['sha']}", token=token)
    return None if done.returncode == 0 else done.stderr.strip() or "no reason given"


def say(line):
    print(line, flush=True)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as f:
            f.write(f"- {line}\n")


def main(args):
    repo = os.environ["GITHUB_REPOSITORY"]
    token = os.environ.get(TOKEN)
    dry_run = "--dry-run" in args
    if not token and not dry_run:
        print(f"::notice title=No pull request updated::The {TOKEN} secret isn't set. "
              "The steps are in docs/RELEASES.md, under \"One-time settings on GitHub\".")
        return 0

    pulls = open_pulls(repo)
    git_ok("fetch", "--quiet", "origin")
    elsewhere = {p["head"]["ref"]: p["base"]["ref"] for p in pulls
                 if p["base"]["ref"] != BASE
                 and ((p["head"]["repo"] or {}).get("full_name") or "").lower() == repo.lower()}
    refused = False
    for pull in (p for p in pulls if p["base"]["ref"] == BASE):
        name = f"#{pull['number']}"
        reason = why_not(pull, repo, elsewhere)
        if reason:
            say(f"{name}: left alone, {reason}.")
            continue
        if dry_run:
            say(f"{name}: would be updated.")
            continue
        problem = update(repo, pull, token)
        if problem is None:
            say(f"{name}: updated with {BASE}.")
            continue
        say(f"{name}: not updated. GitHub said: {problem}")
        if "HTTP 401" in problem or "HTTP 403" in problem:
            refused = True
            print(f"::error title={name} not updated::GitHub refused {TOKEN}. It may have expired, or "
                  "lack a permission: docs/RELEASES.md, \"One-time settings on GitHub\".")
        else:
            print(f"::warning title={name} not updated::Press \"Update branch\" on it by hand.")
    return 1 if refused else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
