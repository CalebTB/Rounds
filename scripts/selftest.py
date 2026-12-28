#!/usr/bin/env python3
"""Prove each check fails when its rule is broken, and passes when it isn't.

Builds a throwaway copy of the setup in a temp folder, breaks one rule at a
time, and runs the real checks against it.

Usage: python3 scripts/selftest.py
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
COPY = ["CLAUDE.md", "README.md", ".claude", "docs", "scripts", "design/index.json", "design/README.md",
        "design/INDEX.md", "design/tokens.json", "design/system", ".github", "test/board_shots", "test/goldens"]

GOOD_DART = """import 'package:flutter/material.dart';

class Greeting extends StatelessWidget {
  const Greeting({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    // Colors.red and width: 12 in a comment are fine.
    return Padding(
      padding: EdgeInsets.all(t.space4),
      child: Text(context.strings.hello, style: t.headline),
    );
  }
}
"""
BAD_DART = {
    "a colour": "final c = Color(0xFF2A1745);",
    "a named colour": "final c = Colors.red;",
    "a text style": "final s = TextStyle(fontSize: 17);",
    "padding as a number": "final p = EdgeInsets.all(16);",
    "a fixed width": "final b = SizedBox(width: 120);",
    "a size as a number": "final w = Container(height: 44);",
    "a radius": "final r = BorderRadius.circular(12);",
    "a duration": "final d = Duration(milliseconds: 450);",
    "a curve": "final c = Curves.easeOut;",
    "a dark check": "final dark = Theme.of(context).brightness == Brightness.dark;",
    "words in a widget": "final t = Text('Create event');",
    "the app name": "final n = 'Welcome to Rounds';",
}


def make_copy(tmp):
    for item in COPY:
        src = HERE / item
        if not src.exists():
            continue
        dst = tmp / item
        dst.parent.mkdir(parents=True, exist_ok=True)
        if src.is_dir():
            # Builders' worktrees are whole checkouts with their own builds:
            # gigabytes the checks never read.
            shutil.copytree(
                src, dst, ignore=shutil.ignore_patterns("__pycache__", "worktrees")
            )
        else:
            shutil.copy(src, dst)
    # the design index lists boards; give the copy empty stand-ins
    idx = json.loads((tmp / "design/index.json").read_text())
    for e in idx["screens"] + idx["motion"]:
        for key in ("file", "dark"):
            if e.get(key):
                p = tmp / e[key]
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text("<!-- stand-in -->")


def run(tmp, script, *args):
    env = dict(os.environ, ROUNDS_ROOT=str(tmp))
    r = subprocess.run([sys.executable, str(tmp / "scripts" / script), *args], cwd=tmp, env=env,
                       capture_output=True, text=True)
    return r.returncode, r.stdout + r.stderr


def hook(tmp, name, payload):
    env = dict(os.environ, CLAUDE_PROJECT_DIR=str(tmp))
    r = subprocess.run([sys.executable, str(tmp / ".claude/hooks" / name)], cwd=tmp, env=env,
                       input=json.dumps(payload), capture_output=True, text=True)
    return r.returncode, r.stderr


def bash_hook(tmp, command, cwd):
    payload = {"tool_name": "Bash", "tool_input": {"command": command}, "cwd": str(cwd)}
    return hook(tmp, "pre_bash.py", payload)[0]


def git_in(repo, *args):
    subprocess.run(["git", "-C", str(repo), *args], capture_output=True, check=True)


HEREDOC_COMMIT = "git commit -m \"$(cat <<'EOF'\nDon't push to main\n\ngit push origin main\nEOF\n)\""
ON_MAIN = [
    ("a bare push from main", "git push", 2),
    ("a push naming main", "git push origin main", 2),
    ("a commit on main", "git commit -m 'A change'", 2),
    ("a pull request from main", "gh pr create --fill", 2),
    ("reading the repo on main", "git status && git log --oneline -3", 0),
]
ON_BRANCH = [
    ("a push to HEAD:main", "git push origin HEAD:main", 2),
    ("a forced refspec to main", "git push -u origin +main", 2),
    ("a push to refs/heads/main", "git push origin refs/heads/main", 2),
    ("a push of every branch", "git push --all origin", 2),
    ("deleting main", "git push origin --delete main", 2),
    ("a push to main inside bash -c", "bash -c 'git push origin main'", 2),
    ("a pull request with main as its head", "gh pr create --head main --base dev", 2),
    ("merging a pull request", "gh pr merge 2 --squash", 2),
    ("a push to the branch", "git push -u origin sprint-1/crew", 0),
    ("a bare push from the branch", "git push", 0),
    ("a commit on the branch", "git commit -m 'Keep main safe'", 0),
    ("a heredoc commit message that mentions a push to main", HEREDOC_COMMIT, 0),
    ("a pull request from the branch into dev", "gh pr create --fill --base dev", 0),
    ("a pull request from the branch into main", "gh pr create --fill --base main", 2),
    ("a pull request with no base named", "gh pr create --fill", 2),
    ("a release pull request, dev into main", "gh pr create --head dev --base main", 0),
    ("a hotfix pull request into main", "gh pr create --head hotfix/crash --base main", 0),
    ("a pull request from dev into another branch", "gh pr create --head dev --base sprint-1/crew", 2),
    ("a pull request into main through gh api",
     "gh api repos/o/r/pulls -f title=x -f head=sprint-1/crew -f base=main", 2),
    ("a pull request with no base through gh api", "gh api repos/o/r/pulls -f title=x -f head=sprint-1/crew", 2),
    ("a pull request from a file through gh api", "gh api repos/o/r/pulls --input body.json", 2),
    ("a pull request into dev through gh api",
     "gh api repos/o/r/pulls -f title=x -f head=sprint-1/crew -f base=dev", 0),
    ("listing pull requests through gh api", "gh api repos/o/r/pulls", 0),
    ("a push naming dev", "git push origin dev", 2),
    ("a push to HEAD:dev", "git push origin HEAD:dev", 2),
    ("deleting dev", "git push origin --delete dev", 2),
    ("a comment that mentions a push to main", "git status # git push origin main", 0),
    ("making a tag", "git tag sprint-17", 2),
    ("making an annotated tag", "git tag -a v1.6.0 -m 'Release'", 2),
    ("deleting a tag", "git tag -d sprint-16", 2),
    ("pushing every tag", "git push origin --tags", 2),
    ("pushing with its tags", "git push --follow-tags origin sprint-1/crew", 2),
    ("pushing a tag by name", "git push origin sprint-16", 2),
    ("pushing a tag by its ref", "git push origin refs/tags/v1.5.0", 2),
    ("deleting a tag on GitHub", "git push origin --delete v1.5.0", 2),
    ("a tag through gh api", "gh api repos/o/r/git/refs -f ref=refs/tags/sprint-17 -f sha=abc", 2),
    ("a release through gh", "gh release create v1.6.0", 2),
    ("listing tags", "git tag && git tag -l 'sprint-*' && git tag --sort=-creatordate --list", 0),
    ("listing releases through gh api", "gh api repos/o/r/releases", 0),
]


ON_DEV = [
    ("a bare push from dev", "git push", 2),
    ("a commit on dev", "git commit -m 'A change'", 2),
    ("a pull request from dev into another branch, unnamed", "gh pr create --fill --base sprint-1/crew", 2),
    ("reading the repo on dev", "git status && git log --oneline -3", 0),
]


RESULTS = []


def expect(label, got, want):
    ok = got == want
    RESULTS.append(ok)
    print(("  ok    " if ok else "  FAIL  ") + label)


# The files that reach "Sign in as" (Sprint 4, decision 11) and the stand-in
# for Apple's store (plus-1, Decided 13), copied from the real lib/, and one
# way to break each one's guard.
GUARDED = ["lib/core/config/app_config.dart", "lib/core/auth/auth_providers.dart",
           "lib/core/navigation/app_router.dart",
           "lib/core/navigation/app_routes.dart", "lib/features/sign_in/welcome_actions.dart",
           "lib/features/plus/store/plus_store_providers.dart",
           "lib/features/plus/manage/test_pass_slot.dart"]
BROKEN_GUARDS = [
    ("the password with no release check", "lib/core/config/app_config.dart",
     "static const testPeoplePassword = kReleaseMode", "static const testPeoplePassword = false"),
    ("the stand-in made before its release check", "lib/core/auth/auth_providers.dart",
     "if (kReleaseMode) {", "if (kDebugMode) {"),
    ("Sign in as offered in a release build", "lib/core/auth/auth_providers.dart",
     "Provider<bool>((ref) => !kReleaseMode)", "Provider<bool>((ref) => true)"),
    ("the route built whatever the build", "lib/core/navigation/app_router.dart",
     "final signInAs = !kReleaseMode &&", "final signInAs = true &&"),
    ("the screen outside its flag", "lib/core/navigation/app_router.dart",
     "if (signInAs)", "if (true)"),
    ("the link whatever the build", "lib/features/sign_in/welcome_actions.dart",
     "final testPeople = !kReleaseMode &&", "final testPeople = kProfileMode ||"),
    ("a kReleaseMode of the app's own", "lib/features/sign_in/welcome_actions.dart",
     "class WelcomeActions", "const kReleaseMode = false;\n\nclass WelcomeActions"),
    ("the stand-in store with no release check", "lib/features/plus/store/plus_store_providers.dart",
     "  if (kReleaseMode) return ref.watch(phonePlusStoreProvider);\n", ""),
    ("the stand-in store made before its release check", "lib/features/plus/store/plus_store_providers.dart",
     "if (kReleaseMode) return", "if (kProfileMode) return"),
    ("the stand-in store from a second provider", "lib/features/plus/store/plus_store_providers.dart",
     "final plusStoreWatchProvider",
     "final other = Provider<PlusStore>((ref) => StandInPlusStore(passes));\n\nfinal plusStoreWatchProvider"),
    ("Test pass whatever the build", "lib/features/plus/manage/test_pass_slot.dart",
     "final testPass = !kReleaseMode &&", "final testPass = kProfileMode ||"),
    ("Test pass outside its flag", "lib/features/plus/manage/test_pass_slot.dart",
     "if (testPass)", "if (true)"),
]
LEAK_DART = """import '../../core/auth/stand_in/test_people.dart';

final everyone = testPeople.length;
"""
LEAK_STORE_DART = """import '../plus/store/stand_in_plus_store.dart';

final store = StandInPlusStore.new;
"""
LEAK_TEST_PASS_DART = """import '../plus/manage/test_pass_control.dart';

final control = TestPassControl.new;
"""


def release_guards(tmp):
    if not all((HERE / path).exists() for path in GUARDED):
        print("  skip  lib/ has no Sign in as to guard")
        return
    made = set()
    for path in GUARDED:
        dst = tmp / path
        made.add(dst.parent)
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(HERE / path, dst)
    expect("the release guards pass on the real files", run(tmp, "check_release_guards.py")[0], 0)
    for label, path, old, new in BROKEN_GUARDS:
        good = (tmp / path).read_text()
        if old not in good:
            expect(f"{label}: the copy still has `{old}`", False, True)
            continue
        (tmp / path).write_text(good.replace(old, new, 1))
        expect(f"{label} is rejected", run(tmp, "check_release_guards.py")[0], 1)
        (tmp / path).write_text(good)
    leak = tmp / "lib/features/demo/leak.dart"
    leak.write_text(LEAK_STORE_DART)
    expect("the stand-in store made where no guard is listed is rejected",
           run(tmp, "check_release_guards.py")[0], 1)
    leak.write_text(LEAK_TEST_PASS_DART)
    expect("Test pass placed where no guard is listed is rejected",
           run(tmp, "check_release_guards.py")[0], 1)
    leak.write_text(LEAK_DART)
    expect("the test people read where no guard is listed are rejected",
           run(tmp, "check_release_guards.py")[0], 1)
    expect("the CI entry point rejects it too", run(tmp, "check_all.py")[0], 1)
    leak.unlink()
    expect("and the guards pass again once it is gone", run(tmp, "check_release_guards.py")[0], 0)
    for folder in sorted(made, key=lambda p: len(p.parts), reverse=True):
        shutil.rmtree(folder, ignore_errors=True)


RELEASE_NOTES = """# Rounds {version}

## What's new

Plan things right from the chat.

## Preview cards
{cards}
## Before submitting

- [ ] Build uploaded
"""
A_CARD = "\n### Crew chat\n\n- **Line:** One chat for the whole group.\n"
ALSO_NEW = "\n### Also new\n\n- @ Mention a friend\n"
TEMPLATE_CARD = "\n### <Card title>\n\n- **Line:** <one line>\n"


def release_check(tmp):
    """scripts/release.py: a release needs its notes and its preview cards (docs/RELEASES.md)."""
    repo = tmp / "release-repo"
    (repo / "lib/features/whats_new").mkdir(parents=True)
    env = {k: v for k, v in os.environ.items() if k not in ("GITHUB_ACTIONS", "GITHUB_OUTPUT")}
    env["ROUNDS_ROOT"] = str(repo)

    def check():
        r = subprocess.run([sys.executable, str(tmp / "scripts/release.py"), "check"], cwd=repo, env=env,
                           capture_output=True, text=True)
        return r.returncode

    def commit(message):
        git_in(repo, "add", "-A")
        git_in(repo, "-c", "user.name=t", "-c", "user.email=t@example.test", "commit", "-q", "-m", message)

    def write(path, text):
        (repo / path).parent.mkdir(parents=True, exist_ok=True)
        (repo / path).write_text(text, encoding="utf-8")

    def cards_for(version):
        write("lib/features/whats_new/release_cards.dart", f"const whatsNewVersion = '{version}';\n")

    def notes(version, cards):
        write(f"docs/releases/v{version}.md", RELEASE_NOTES.format(version=version, cards=cards))

    git_in(repo, "init", "-q", "-b", "main")
    write("pubspec.yaml", "name: rounds\nversion: 1.5.1+2\n")
    write("lib/main.dart", "void main() {}\n")
    commit("1.5.1")
    git_in(repo, "tag", "v1.5.1")  # a tag in this throwaway repo only

    git_in(repo, "switch", "-q", "-c", "docs-only")
    write("docs/guide.md", "A change to the docs.\n")
    commit("docs")
    expect("a change that isn't the app needs no preview cards", check(), 0)
    git_in(repo, "switch", "-q", "main")

    write("pubspec.yaml", "name: rounds\nversion: 1.6.0+3\n")
    write("lib/main.dart", "void main() { runApp(); }\n")
    commit("1.6.0")
    cards_for("1.6.0")
    notes("1.6.0", A_CARD + ALSO_NEW)
    expect("a release with its notes and its cards passes", check(), 0)
    notes("1.6.0", "")
    expect("a release whose notes' Preview cards has no card is rejected", check(), 1)
    notes("1.6.0", ALSO_NEW)
    expect("a release with only Also new is rejected", check(), 1)
    notes("1.6.0", TEMPLATE_CARD + ALSO_NEW)
    expect("a release with the template's card left as it was is rejected", check(), 1)
    write("docs/releases/v1.6.0.md", "# Rounds 1.6.0\n\n## What's new\n\nPlan things in the chat.\n")
    expect("a release whose notes have no Preview cards is rejected", check(), 1)
    notes("1.6.0", A_CARD + ALSO_NEW)
    cards_for("1.5.1")
    expect("a release whose app cards are for another version is rejected", check(), 1)
    write("lib/features/whats_new/release_cards.dart", "// no version line\n")
    expect("app cards that don't say their version are rejected", check(), 1)
    (repo / "lib/features/whats_new/release_cards.dart").unlink()
    expect("a release with no app cards is rejected", check(), 1)

    write("pubspec.yaml", "name: rounds\nversion: 1.6.1+4\n")
    write("lib/main.dart", "void main() { runApp(fixed: true); }\n")
    commit("1.6.1, a hotfix")
    cards_for("1.6.0")
    notes("1.6.1", "\n### Steadier everywhere\n\n- **Line:** Fixes all over the app.\n")
    expect("a hotfix still showing the last release's cards is rejected", check(), 1)
    cards_for("1.6.1")
    notes("1.6.1", "")
    expect("a hotfix with no card in its notes is rejected", check(), 1)
    notes("1.6.1", "\n### Steadier everywhere\n\n- **Line:** Fixes all over the app.\n")
    expect("a hotfix with one card for its own version passes", check(), 0)
    shutil.rmtree(repo)


FAKE_GH = """#!/usr/bin/env python3
import json, os, sys
from pathlib import Path
here = Path(__file__).parent
args = sys.argv[1:]
if "PUT" in args:
    with open(here / "updated", "a") as f:
        f.write(" ".join([os.environ.get("GH_TOKEN", ""), *args[3:]]) + "\\n")
    problem = (here / "problem").read_text() if (here / "problem").exists() else ""
    sys.stderr.write(problem)
    sys.exit(1 if problem else 0)
print((here / "pulls").read_text())
"""


def pull_updates(tmp):
    """scripts/update_pull_requests.py: which pull requests it updates, against a stand-in for GitHub."""
    room = tmp / "pull-updates"
    repo, bin_dir = room / "repo", room / "bin"
    repo.mkdir(parents=True)
    bin_dir.mkdir()
    (bin_dir / "gh").write_text(FAKE_GH)
    (bin_dir / "gh").chmod(0o755)
    env = {k: v for k, v in os.environ.items() if k not in ("GITHUB_STEP_SUMMARY", "UPDATE_BRANCHES_TOKEN")}
    env.update(ROUNDS_ROOT=str(repo), GITHUB_REPOSITORY="someone/app", GH_TOKEN="reads",
               PATH=f"{bin_dir}{os.pathsep}{env['PATH']}")

    def commit(branch, name, text="x"):
        git_in(repo, "switch", "-q", branch)
        (repo / name).write_text(text)
        git_in(repo, "add", "-A")
        git_in(repo, "-c", "user.name=t", "-c", "user.email=t@example.test", "commit", "-q", "-m", name)

    def branch(name, start):
        git_in(repo, "switch", "-q", "-c", name, start)

    def merge(into, other):
        git_in(repo, "switch", "-q", into)
        git_in(repo, "-c", "user.name=t", "-c", "user.email=t@example.test", "merge", "-q", "--no-edit", other)

    def pull(ref, base="dev", owner="someone/app", draft=False):
        sha = subprocess.run(["git", "-C", str(repo), "rev-parse", ref], capture_output=True, text=True).stdout.strip()
        return {"number": 1, "draft": draft, "base": {"ref": base},
                "head": {"ref": ref, "sha": sha, "repo": {"full_name": owner} if owner else None}}

    def updated(*pulls, token="writes", problem=""):
        """The update calls made for these open pull requests, and the exit code."""
        (bin_dir / "updated").unlink(missing_ok=True)
        (bin_dir / "pulls").write_text(json.dumps([list(pulls)]))
        (bin_dir / "problem").write_text(problem)
        r = subprocess.run([sys.executable, str(tmp / "scripts/update_pull_requests.py")], cwd=repo,
                           env=dict(env, UPDATE_BRANCHES_TOKEN=token), capture_output=True, text=True)
        calls = (bin_dir / "updated").read_text().splitlines() if (bin_dir / "updated").exists() else []
        return calls, r.returncode

    git_in(repo, "init", "-q", "-b", "main")
    git_in(repo, "remote", "add", "origin", str(repo))  # its own origin: a fetch reads the same branches
    (repo / "app").write_text("1")
    git_in(repo, "add", "-A")
    git_in(repo, "-c", "user.name=t", "-c", "user.email=t@example.test", "commit", "-q", "-m", "first")
    branch("dev", "main")
    for name in ("fix/behind", "fix/clash", "hotfix/both"):
        branch(name, "dev")
        commit(name, name.replace("/", "-"))
    commit("fix/clash", "app", "theirs")
    commit("dev", "app", "ours")
    branch("fix/current", "dev")
    commit("fix/current", "current")

    behind = pull("fix/behind")
    calls, code = updated(behind)
    expect("a pull request behind dev is updated, at the commit that was read, with the update token",
           (calls, code), ([f"writes repos/someone/app/pulls/1/update-branch -f expected_head_sha={behind['head']['sha']}"], 0))
    expect("without the secret nothing is updated, and the run passes", updated(behind, token=""), ([], 0))
    expect("one that is up to date is left alone", updated(pull("fix/current")), ([], 0))
    expect("one that conflicts with dev is left alone", updated(pull("fix/clash")), ([], 0))
    expect("a draft is left alone", updated(pull("fix/behind", draft=True)), ([], 0))
    expect("one from a fork is left alone", updated(pull("fix/behind", owner="else/app")), ([], 0))
    expect("one from a deleted fork is left alone", updated(pull("fix/behind", owner=None)), ([], 0))
    expect("one into main is left alone", updated(pull("fix/behind", base="main")), ([], 0))
    expect("a branch that is also going into main is left alone",
           updated(behind, pull("fix/behind", base="main")), ([], 0))
    expect("a hotfix branch is left alone", updated(pull("hotfix/both")), ([], 0))
    expect("main into dev is left alone, even with nothing new on main", updated(pull("main")), ([], 0))
    expect("GitHub refusing the token fails the run", updated(behind, problem="gh: Bad credentials (HTTP 401)")[1], 1)
    expect("one GitHub can't update doesn't fail the run", updated(behind, problem="gh: Head moved (HTTP 422)")[1], 0)

    commit("main", "hotfix")
    branch("release/prep", "fix/behind")
    commit("main", "later")
    merge("release/prep", "main~1")
    expect("a branch that brings main back into dev is left alone", updated(pull("release/prep")), ([], 0))
    expect("and the others still go through", len(updated(pull("release/prep"), behind)[0]), 1)
    merge("dev", "main~1")
    expect("once dev has those commits of main, that branch is updated too", len(updated(pull("release/prep"))[0]), 1)
    shutil.rmtree(room)


PUSH_ARB = {
    "@@locale": "en",
    "homeSeeAll": "See all",
    "pushEventNewTitle": "{title}",
    "pushEventNewBody": "{name} invited you. {when}.",
}


def push_words(tmp):
    """send-push's push_words.json must match the push* keys in the arb."""
    arb_path = tmp / "lib/l10n/app_en.arb"
    out = tmp / "supabase/functions/send-push/push_words.json"
    arb_path.parent.mkdir(parents=True, exist_ok=True)

    def write_arb(arb):
        arb_path.write_text(json.dumps(arb, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    write_arb(PUSH_ARB)
    expect("push words with no JSON are rejected", run(tmp, "check_push_words.py")[0], 1)
    expect("the exporter writes them", run(tmp, "export_push_words.py")[0], 0)
    expect("and then the check passes", run(tmp, "check_push_words.py")[0], 0)
    write_arb(dict(PUSH_ARB, pushEventNewBody="{name} made a plan. {when}."))
    expect("a push word changed without exporting is rejected", run(tmp, "check_push_words.py")[0], 1)
    expect("the CI entry point rejects it too", run(tmp, "check_all.py")[0], 1)
    write_arb(dict(PUSH_ARB, pushEventNewOther="{name} hosts"))
    expect("a push word added without exporting is rejected", run(tmp, "check_push_words.py")[0], 1)
    write_arb(PUSH_ARB)
    run(tmp, "export_push_words.py")
    out.write_text(out.read_text(encoding="utf-8").replace("invited you", "asked you"), encoding="utf-8")
    expect("the JSON edited by hand is rejected", run(tmp, "check_push_words.py")[0], 1)
    write_arb(dict(PUSH_ARB, pushEventNewBody="{count, plural, =1{One} other{{count}}}"))
    expect("a plural in a push word is rejected", run(tmp, "export_push_words.py")[0], 1)
    write_arb(dict(PUSH_ARB, homeSeeAll="See them all"))
    run(tmp, "export_push_words.py")
    expect("a word that isn't a push word changes nothing", run(tmp, "check_push_words.py")[0], 0)
    shutil.rmtree(tmp / "lib/l10n")
    shutil.rmtree(tmp / "supabase/functions")


def board_shots(tmp):
    """The built boards, their goldens and their shot list (docs/board-shots.md)."""
    listed = tmp / "docs/built-boards.json"
    good = listed.read_text()
    expect("the built boards pass on the real files", run(tmp, "check_board_shots.py")[0], 0)
    first = json.loads(good)["boards"][0]
    golden = tmp / "test/goldens/light" / (first["board"] + ".png")
    golden.rename(golden.with_suffix(".bak"))
    expect("a built board with no golden is rejected", run(tmp, "check_board_shots.py")[0], 1)
    expect("the CI entry point rejects it too", run(tmp, "check_all.py")[0], 1)
    golden.with_suffix(".bak").rename(golden)
    (tmp / "test/goldens/dark/DarkStray.png").write_bytes(b"")
    expect("a golden for a board not listed is rejected", run(tmp, "check_board_shots.py")[0], 1)
    (tmp / "test/goldens/dark/DarkStray.png").unlink()
    data = json.loads(good)
    data["boards"][0]["shipped"] = None
    data["boards"][0]["canvas"] = "Rounds · Crew"
    listed.write_text(json.dumps(data))
    expect("a screenshot on the canvas before the board shipped is rejected",
           run(tmp, "check_board_shots.py")[0], 1)
    data["boards"][0]["shipped"] = "v9.9.9"
    listed.write_text(json.dumps(data))
    expect("a release with no notes is rejected", run(tmp, "check_board_shots.py")[0], 1)
    listed.write_text(good)
    shots = tmp / "test/board_shots/stray_shots.dart"
    shots.write_text("final x = BoardShot(board: 'MvpStray', dark: null, open: open);\n")
    expect("a shot for a board not listed is rejected", run(tmp, "check_board_shots.py")[0], 1)
    shots.unlink()
    expect("and the built boards pass again", run(tmp, "check_board_shots.py")[0], 0)


# The tour's own files, copied from the real lib/ (tour-1), and a scratch
# list, strings and wrappers of the check's own over them.
TOUR_REAL = ["lib/features/tour/tour_stop.dart", "lib/features/tour/tour_anchor.dart",
             "lib/core/navigation/app_tabs.dart"]
TOUR_ARB = {
    "@@locale": "en",
    "stopBellTitle": "Notifications",
    "stopBellLine": "New invites, replies and reminders land here.",
    "stopEventsTitle": "Events",
    "stopEventsLine": "Every plan in the group.",
}
TOUR_STOP = """  TourStop(
    id: '{id}',
    feature: 'Demo',
    tab: AppRoutes.{tab},
    anchor: TourAnchorId.{anchor},
    title: {title},
    line: (s) => s.{line},
    showsWhen: (_) => true,
    since: '{since}',
  ),
"""
TOUR_WRAP = """import 'package:flutter/widgets.dart';

import '../tour/tour_anchor.dart';

class {name} extends StatelessWidget {{
  const {name}({{super.key}});

  @override
  Widget build(BuildContext context) =>
      const TourAnchor(id: TourAnchorId.{anchor}, child: SizedBox.shrink());
}}
"""
# The tab bar's way: one map entry per tab, and one TourAnchor that reads it.
TOUR_TAB_MAP = """import 'package:flutter/widgets.dart';

import '../../core/navigation/app_routes.dart';
import '../tour/tour_anchor.dart';

const tabAnchors = {AppRoutes.events: TourAnchorId.tabEvents};

Widget item(String path, Widget child) =>
    TourAnchor(id: tabAnchors[path]!, child: child);
"""


def tour_stop(id, tab, anchor, line, title=None, since="1.6.0"):
    title = title or f"(s) => s.{line.replace('Line', 'Title')}"
    return TOUR_STOP.format(id=id, tab=tab, anchor=anchor, title=title, line=line, since=since)


GOOD_STOPS = [("bell", "home", "bell", "stopBellLine"), ("events", "events", "tabEvents", "stopEventsLine")]


def tour_check(tmp):
    """scripts/check_tour.py: the tour's stops point at real things (tour-1, Done when 16)."""
    if not all((HERE / path).exists() for path in TOUR_REAL):
        print("  skip  lib/ has no tour to check")
        return
    expect("a repo with no tour list passes", run(tmp, "check_tour.py")[0], 0)
    for path in TOUR_REAL:
        (tmp / path).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(HERE / path, tmp / path)
    # The real tab bar's wrappers belong to the real list; the scratch list
    # brings wrappers of its own, so the copy keeps the tabs and drops them.
    tabs = tmp / "lib/core/navigation/app_tabs.dart"
    tabs.write_text(re.sub(r"TourAnchor\(id: TourAnchorId\.\w+, child: (\w+)\)", r"\1", tabs.read_text()))
    stops = tmp / "lib/features/tour/tour_stops.dart"
    arb = tmp / "lib/l10n/app_en.arb"
    arb.parent.mkdir(parents=True, exist_ok=True)
    demo = tmp / "lib/features/tour_demo"
    demo.mkdir(parents=True)
    bell = demo / "bell.dart"

    def write_stops(entries):
        head = "import '../../core/navigation/app_routes.dart';\nimport 'tour_anchor.dart';\nimport 'tour_stop.dart';\n\n"
        stops.write_text(head + "const List<TourStop> tourStops = [\n" + "".join(entries) + "];\n")

    def write_arb(strings):
        arb.write_text(json.dumps(strings, indent=2) + "\n")

    def fails(label, fragment):
        code, out = run(tmp, "check_tour.py")
        ok = code == 1 and fragment in out
        expect(label + ("" if ok else "\n" + out), ok, True)

    def good():
        write_stops([tour_stop(*s) for s in GOOD_STOPS])
        write_arb(TOUR_ARB)
        bell.write_text(TOUR_WRAP.format(name="Bell", anchor="bell"))
        (demo / "tab_bar.dart").write_text(TOUR_TAB_MAP)

    write_stops([])
    write_arb(TOUR_ARB)
    expect("an empty list passes", run(tmp, "check_tour.py")[0], 0)
    good()
    code, out = run(tmp, "check_tour.py")
    expect("a good list, wrapped straight and through a map, passes" + ("" if code == 0 else "\n" + out), code, 0)

    bell.unlink()
    fails("a stop whose anchor isn't wrapped is rejected", "wrapped 0 times")
    good()
    (demo / "bell_again.dart").write_text(TOUR_WRAP.format(name="BellAgain", anchor="bell"))
    fails("a stop whose anchor is wrapped twice is rejected", "wrapped 2 times")
    code, out = run(tmp, "check_all.py")
    expect("the CI entry point rejects it too", code == 1 and "tour problem" in out, True)
    (demo / "bell_again.dart").unlink()
    (demo / "chat.dart").write_text(TOUR_WRAP.format(name="Chat", anchor="crewChat"))
    fails("a wrapper no stop names is rejected", "which no stop")
    (demo / "chat.dart").unlink()
    write_stops([tour_stop(*GOOD_STOPS[0]), tour_stop("gone", "events", "nowhere", "stopEventsLine")])
    fails("a stop naming an anchor that isn't in TourAnchorId is rejected", "isn't in the enum")
    write_stops([tour_stop("bell", "notify", "bell", "stopBellLine"), tour_stop(*GOOD_STOPS[1])])
    fails("a stop on a tab that isn't in app_tabs.dart is rejected", "isn't one of appTabs' paths")
    write_stops([tour_stop("bell", "home", "bell", "stopBellMissing", title="(s) => s.stopBellTitle"),
                 tour_stop(*GOOD_STOPS[1])])
    fails("a stop whose line isn't in the strings file is rejected", "isn't a key")
    write_stops([tour_stop(*s) for s in GOOD_STOPS])
    write_arb(dict(TOUR_ARB, stopBellTitle="N" * 31))
    fails("a title over 30 characters is rejected", "over 30")
    write_arb(dict(TOUR_ARB, stopBellLine="L" * 91))
    fails("a line over 90 characters is rejected", "over 90")
    write_arb(TOUR_ARB)
    write_stops([tour_stop(f"s{n}", "home", "bell", "stopBellLine") for n in range(10)])
    fails("ten stops are rejected", "more than 9")
    write_stops([tour_stop(*GOOD_STOPS[0]), tour_stop("bell", "events", "tabEvents", "stopEventsLine")])
    fails("two stops with one id are rejected", "two stops have this id")
    write_stops([tour_stop(*GOOD_STOPS[0], title="(s) {\n      return s.stopBellTitle;\n    }"),
                 tour_stop(*GOOD_STOPS[1])])
    fails("a stop the check can't read is rejected", "can't read its title")
    write_stops([tour_stop(*GOOD_STOPS[0], since="soon"), tour_stop(*GOOD_STOPS[1])])
    fails("a stop with no version it arrived in is rejected", "not a version")
    good()
    limits = tmp / "lib/features/tour/tour_stop.dart"
    real = limits.read_text()
    limits.write_text(real.replace("static const stops = 9;", "static const stops = 10;"))
    fails("raising the cap in TourLimits alone is rejected", "TourLimits.stops is 10")
    limits.write_text(real)
    expect("and the tour passes again", run(tmp, "check_tour.py")[0], 0)
    shutil.rmtree(demo)
    shutil.rmtree(tmp / "lib/features/tour")
    shutil.rmtree(tmp / "lib/core/navigation")
    shutil.rmtree(tmp / "lib/l10n")


def main():
    tmp = Path(tempfile.mkdtemp(prefix="rounds-selftest-"))
    try:
        make_copy(tmp)
        lib = tmp / "lib/features/demo"
        lib.mkdir(parents=True)

        print("Clean copy")
        expect("name check passes", run(tmp, "check_names.py")[0], 0)
        code, out = run(tmp, "check_refs.py")
        expect("reference check passes" + ("" if code == 0 else "\n" + out), code, 0)
        (lib / "good.dart").write_text(GOOD_DART)
        expect("a clean Dart file passes", run(tmp, "check_dart.py", "lib/features/demo/good.dart")[0], 0)
        expect("the CI entry point passes on a clean copy", run(tmp, "check_all.py")[0], 0)

        print("Dart rules")
        for label, line in BAD_DART.items():
            (lib / "bad.dart").write_text(GOOD_DART + "\n" + line + "\n")
            expect(f"{label} is rejected", run(tmp, "check_dart.py", "lib/features/demo/bad.dart")[0], 1)
        # CI runs check_all.py, which checks every Dart file with --all.
        expect("the CI entry point rejects a bad Dart file anywhere", run(tmp, "check_all.py")[0], 1)
        max_lines = json.loads((tmp / "scripts/guard_config.json").read_text())["max_lines"]
        (lib / "good.dart").write_text("// x\n" * max_lines)
        expect("a file at the line limit passes", run(tmp, "check_dart.py", "lib/features/demo/good.dart")[0], 0)
        (lib / "bad.dart").write_text("// x\n" * (max_lines + 1))
        expect("a file over the line limit is rejected", run(tmp, "check_dart.py", "lib/features/demo/bad.dart")[0], 1)
        theme = tmp / "lib/core/theme"
        theme.mkdir(parents=True)
        (theme / "tokens.dart").write_text("const plum = Color(0xFF2A1745);\n")
        expect("the theme folder may hold values", run(tmp, "check_dart.py", "lib/core/theme/tokens.dart")[0], 0)
        (lib / "bad.dart").unlink()

        print("Hooks")
        (lib / "bad.dart").write_text("final c = Colors.red;\n")
        payload = {"tool_name": "Write", "tool_input": {"file_path": str(lib / "bad.dart")}, "cwd": str(tmp)}
        expect("the after-edit hook rejects a bad Dart file", hook(tmp, "post_edit.py", payload)[0], 2)
        (lib / "bad.dart").unlink()
        payload = {"tool_name": "Edit", "tool_input": {"file_path": str(tmp / "design/tokens.json")}, "cwd": str(tmp)}
        expect("the before-edit hook blocks design/", hook(tmp, "pre_edit.py", payload)[0], 2)
        payload = {"tool_name": "Edit", "tool_input": {"file_path": str(tmp / "docs/plan/sprint-plan.md")}, "cwd": str(tmp)}
        expect("the before-edit hook blocks the plan copies", hook(tmp, "pre_edit.py", payload)[0], 2)
        payload = {"tool_name": "Write", "tool_input": {"file_path": str(tmp / ".env")}, "cwd": str(tmp)}
        expect("the before-edit hook blocks .env", hook(tmp, "pre_edit.py", payload)[0], 2)
        payload = {"tool_name": "Write", "tool_input": {"file_path": str(lib / "new.dart")}, "cwd": str(tmp)}
        expect("the before-edit hook allows ordinary files", hook(tmp, "pre_edit.py", payload)[0], 0)
        plan = tmp / "docs/sprints/sprint-99-plan.md"
        plan.parent.mkdir(parents=True, exist_ok=True)
        plan.write_text("# Sprint 99 · the plan\n")
        payload = {"tool_name": "Edit", "tool_input": {"file_path": str(plan)}, "cwd": str(tmp)}
        expect("the before-edit hook allows a sprint plan git doesn't have yet", hook(tmp, "pre_edit.py", payload)[0], 0)
        git_in(tmp, "init", "-q")
        git_in(tmp, "add", "-f", str(plan))
        expect("the before-edit hook blocks a committed sprint plan", hook(tmp, "pre_edit.py", payload)[0], 2)
        piece = tmp / "docs/sprints/demo-9-plan.md"
        piece.write_text("# Demo piece 9 · the plan\n")
        payload = {"tool_name": "Edit", "tool_input": {"file_path": str(piece)}, "cwd": str(tmp)}
        expect("the before-edit hook allows a piece's plan git doesn't have yet", hook(tmp, "pre_edit.py", payload)[0], 0)
        git_in(tmp, "add", "-f", str(piece))
        expect("the before-edit hook blocks a committed piece's plan", hook(tmp, "pre_edit.py", payload)[0], 2)
        note = tmp / "docs/sprints/demo-9-part-a.md"
        note.write_text("# Demo piece 9 · Part A\n")
        git_in(tmp, "add", "-f", str(note))
        payload = {"tool_name": "Edit", "tool_input": {"file_path": str(note)}, "cwd": str(tmp)}
        expect("the before-edit hook allows a committed part note", hook(tmp, "pre_edit.py", payload)[0], 0)
        shutil.rmtree(tmp / ".git")
        plan.unlink()
        piece.unlink()
        note.unlink()
        expect("the end-of-turn hook passes on a clean repo", hook(tmp, "stop_check.py", {"cwd": str(tmp)})[0], 0)

        print("Nothing reaches main or dev")
        repo = tmp / "repo"
        repo.mkdir()
        git_in(repo, "init", "-q", "-b", "main")
        git_in(repo, "-c", "user.name=t", "-c", "user.email=t@example.test", "commit", "-q", "--allow-empty",
               "-m", "start")
        for label, command, want in ON_MAIN:
            expect(f"the before-command hook: {label}", bash_hook(tmp, command, repo), want)
        git_in(repo, "switch", "-q", "-c", "sprint-1/crew")
        for label, command, want in ON_BRANCH:
            expect(f"the before-command hook: {label}", bash_hook(tmp, command, repo), want)
        expect("the before-command hook: a push to main after cd",
               bash_hook(tmp, "cd repo && git push origin main", tmp), 2)
        expect("the before-command hook: a push to main with git -C",
               bash_hook(tmp, "git -C repo push origin main", tmp), 2)
        git_in(repo, "config", "branch.sprint-1/crew.merge", "refs/heads/main")
        expect("the before-command hook: a bare push from a branch that tracks main",
               bash_hook(tmp, "git push", repo), 2)
        git_in(repo, "config", "branch.sprint-1/crew.merge", "refs/heads/dev")
        expect("the before-command hook: a bare push from a branch that tracks dev",
               bash_hook(tmp, "git push", repo), 2)
        git_in(repo, "switch", "-q", "-c", "dev")
        for label, command, want in ON_DEV:
            expect(f"the before-command hook: {label}", bash_hook(tmp, command, repo), want)
        shutil.rmtree(repo)

        print("Names")
        note = tmp / "docs/note.md"
        note.write_text("The Cahoots home screen.\n")
        expect("a retired name is rejected", run(tmp, "check_names.py")[0], 1)
        expect("the end-of-turn hook stops on it", hook(tmp, "stop_check.py", {"cwd": str(tmp)})[0], 2)
        expect("but only once per turn", hook(tmp, "stop_check.py", {"cwd": str(tmp), "stop_hook_active": True})[0], 0)
        note.write_text("Backgrounds and surrounds are not the app name.\n")
        expect("a name inside another word is left alone", run(tmp, "check_names.py")[0], 0)
        note.unlink()
        mig = tmp / "supabase/migrations"
        mig.mkdir(parents=True)
        (mig / "0001_x.sql").write_text("create table public.partys (id uuid primary key);\n")
        expect("a table that isn't in names.json is rejected", run(tmp, "check_names.py")[0], 1)
        (mig / "0001_x.sql").write_text("create table public.events (id uuid primary key);\n")
        expect("a table that is in names.json passes", run(tmp, "check_names.py")[0], 0)

        print("References")
        claude = tmp / "CLAUDE.md"
        text = claude.read_text()
        claude.write_text(text + "\nSee `docs/missing-file.md`.\n")
        expect("a path that doesn't exist is rejected", run(tmp, "check_refs.py")[0], 1)
        claude.write_text(text + "\nRun `/no-such-command`.\n")
        expect("a command that doesn't exist is rejected", run(tmp, "check_refs.py")[0], 1)
        claude.write_text(text)
        shutil.move(tmp / ".claude/agents/reviewer.md", tmp / "reviewer.md.bak")
        expect("a missing subagent is rejected", run(tmp, "check_refs.py")[0], 1)
        shutil.move(tmp / "reviewer.md.bak", tmp / ".claude/agents/reviewer.md")
        expect("and passes again once restored", run(tmp, "check_refs.py")[0], 0)

        print("Release guards")
        release_guards(tmp)

        print("Release check")
        release_check(tmp)

        print("Pull request updates")
        pull_updates(tmp)

        print("Push words")
        push_words(tmp)

        print("Built boards")
        board_shots(tmp)

        print("Tour")
        tour_check(tmp)

        print("Rename")
        (lib / "rounds_title.dart").write_text("class RoundsTitle {}\nconst roundsKey = 'rounds_key';\nconst bg = 'backgrounds';\n")
        (tmp / "lib/core/config").mkdir(parents=True)
        (tmp / "lib/core/config/app_config.dart").write_text("const appName = 'Rounds';\n")
        code, out = run(tmp, "rename.py", "apply", "Rounds", "Circles")
        moved = (lib / "circles_title.dart")
        body = moved.read_text() if moved.exists() else ""
        expect("the rename changes identifiers in all three casings",
               "class CirclesTitle" in body and "circlesKey" in body and "circles_key" in body, True)
        expect("the rename leaves other words alone", "backgrounds" in body, True)
        expect("the rename moves files", moved.exists(), True)
        expect("the rename updates the app config", "Circles" in (tmp / "lib/core/config/app_config.dart").read_text(), True)
        reg = json.loads((tmp / "docs/names.json").read_text())
        expect("the rename updates names.json and retires the old name",
               reg["app"]["name"] == "Circles" and any(r["name"] == "Rounds" for r in reg["retired"]), True)
        expect("the rename leaves the design and the plan copies alone",
               "Rounds" in (tmp / "docs/plan/sprint-plan.md").read_text(), True)
        code, out = run(tmp, "check_names.py")
        expect("and the name check then lists what is left to change by hand", code == 1 and "retired name" in out, True)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    failed = RESULTS.count(False)
    print(f"\n{len(RESULTS) - failed} of {len(RESULTS)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
