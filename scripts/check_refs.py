#!/usr/bin/env python3
"""Reference check: everything a file points at exists.

Checks the Claude Code setup (subagents, skills, rules, settings, hooks), the
paths and commands named in the docs, the design index, and table names.

Usage: python3 scripts/check_refs.py
Exit 0 when clean, 1 when a reference is broken.
"""
import json
import re
import sys

from _common import ROOT, frontmatter, iter_files, names, read

BUILT_IN_COMMANDS = {"clear", "compact", "permissions", "model", "agents", "hooks", "memory", "init", "help",
                     "artifacts", "login", "resume", "rename", "review", "config", "mcp"}
BUILT_IN_AGENTS = {"Explore", "Plan", "general-purpose"}
ALWAYS_DIRS = (".claude/", "docs/", "design/", "scripts/", ".github/")
CODE_DIRS = ("lib/", "test/", "supabase/", "tool/", "integration_test/")
DOC_FILES = ["CLAUDE.md", "README.md", "docs/HANDOFF.md", "docs/handoff/open-questions.md", "docs/handoff/decisions.md",
             "docs/handoff/for-source-docs.md", "docs/SOURCES.md", "design/README.md"]


def agents():
    out = {}
    for path in iter_files(".claude/agents"):
        if path.endswith(".md"):
            fm, _ = frontmatter(read(path) or "")
            out[path] = fm
    return out


def skills():
    out = {}
    base = ROOT / ".claude/skills"
    if base.exists():
        for d in sorted(p for p in base.iterdir() if p.is_dir()):
            f = d / "SKILL.md"
            out[d.name] = frontmatter(f.read_text(encoding="utf-8"))[0] if f.exists() else "missing"
    return out


def check():
    problems = []
    reg = names()

    # Subagents
    ag = agents()
    agent_names = set()
    for path, fm in ag.items():
        if not fm or not fm.get("name") or not fm.get("description"):
            problems.append(f"{path}: a subagent needs name and description in its frontmatter.")
            continue
        n = fm["name"]
        if ":" in n or n.startswith("-"):
            problems.append(f"{path}: subagent name \"{n}\" can't contain ':' or start with '-'.")
        if n in agent_names:
            problems.append(f"{path}: two subagents are named \"{n}\".")
        agent_names.add(n)

    # Skills
    sk = skills()
    for name, fm in sk.items():
        f = f".claude/skills/{name}/SKILL.md"
        if fm == "missing":
            problems.append(f".claude/skills/{name}/: no SKILL.md."); continue
        if not fm or not fm.get("description"):
            problems.append(f"{f}: a skill needs a description in its frontmatter."); continue
        if name in BUILT_IN_COMMANDS:
            problems.append(f"{f}: \"/{name}\" is already a Claude Code command. Pick another name.")
        a = fm.get("agent")
        if a and a not in agent_names and a not in BUILT_IN_AGENTS:
            problems.append(f"{f}: runs in subagent \"{a}\", which doesn't exist.")

    # Rules
    for path in iter_files(".claude/rules"):
        if path.endswith(".md"):
            fm, _ = frontmatter(read(path) or "")
            if fm is not None and not fm.get("paths"):
                problems.append(f"{path}: frontmatter without a paths list.")

    # Settings and the scripts its hooks run
    settings = read(".claude/settings.json")
    if settings:
        try:
            cfg = json.loads(settings)
        except ValueError as e:
            problems.append(f".claude/settings.json: not valid JSON ({e})."); cfg = {}
        for event, groups in cfg.get("hooks", {}).items():
            for g in groups:
                for h in g.get("hooks", []):
                    for ref in re.findall(r"((?:\.claude/hooks|scripts)/[\w./-]+)", h.get("command", "")):
                        if not (ROOT / ref).exists():
                            problems.append(f".claude/settings.json: the {event} hook runs {ref}, which doesn't exist.")

    # CLAUDE.md lists exactly the skills and subagents that exist
    claude_md = read("CLAUDE.md") or ""
    listed_cmds = set(re.findall(r"`/([a-z][a-z-]*)", claude_md)) - BUILT_IN_COMMANDS
    for c in sorted(set(sk) - listed_cmds):
        problems.append(f"CLAUDE.md: the skill /{c} exists but isn't listed.")
    listed_agents = set(re.findall(r"^\| `([a-z][a-z-]*)` \|", claude_md.split("## Subagents")[-1].split("\n## ")[0], re.M)) \
        if "## Subagents" in claude_md else set()
    for a in sorted(agent_names - listed_agents):
        problems.append(f"CLAUDE.md: the subagent {a} exists but isn't listed under Subagents.")
    for a in sorted(listed_agents - agent_names):
        problems.append(f"CLAUDE.md: lists the subagent {a}, which doesn't exist.")

    # Paths and commands named in the docs and the setup
    has_code = (ROOT / "pubspec.yaml").exists()
    scan = [f for f in DOC_FILES if (ROOT / f).exists()] + \
           [p for p in iter_files(".claude") if p.endswith(".md")]
    for path in scan:
        text = read(path) or ""
        for line_no, line in enumerate(text.splitlines(), 1):
            for tok in re.findall(r"`([^`\n]+)`", line):
                m = re.fullmatch(r"/([a-z][a-z-]*)(?: .*)?", tok)
                if m and m.group(1) not in sk and m.group(1) not in BUILT_IN_COMMANDS:
                    problems.append(f"{path}:{line_no}: names the command /{m.group(1)}, which doesn't exist.")
                if re.search(r"[*<>{}$ ]", tok) or not re.fullmatch(r"[\w./-]+", tok):
                    continue
                if tok.startswith(ALWAYS_DIRS) or (has_code and path in ("CLAUDE.md",) and tok.startswith(CODE_DIRS)):
                    if not (ROOT / tok).exists():
                        problems.append(f"{path}:{line_no}: points at {tok}, which doesn't exist.")
            for a in re.findall(r"`([a-z][a-z-]*)` subagent", line):
                if a not in agent_names:
                    problems.append(f"{path}:{line_no}: names the subagent {a}, which doesn't exist.")

    # Design index
    idx_text = read("design/index.json")
    if idx_text:
        idx = json.loads(idx_text)
        listed = set()
        for e in idx.get("screens", []) + idx.get("motion", []):
            for key in ("file", "dark"):
                if e.get(key):
                    listed.add(e[key])
                    if not (ROOT / e[key]).exists():
                        problems.append(f"design/index.json: lists {e[key]}, which doesn't exist.")
        for sub in ("design/screens/light", "design/motion"):
            for p in iter_files(sub):
                if p.endswith(".dc.html") and p not in listed:
                    problems.append(f"{p}: a board that design/index.json doesn't list.")

    # Tables named in the plan and the data model
    tables = set(reg.get("tables", []))
    plan = read("docs/plan/sprint-plan.md") or ""
    for line_no, line in enumerate(plan.splitlines(), 1):
        if line.startswith("**Tables:**"):
            for t in re.findall(r"`([a-z_]+)`", line):
                if t not in tables:
                    problems.append(f"docs/plan/sprint-plan.md:{line_no}: table \"{t}\" is not in docs/names.json.")
    spec = read("docs/spec/v1-feature-spec.md") or ""
    for t in sorted(tables):
        if f"| `{t}` |" not in spec:
            problems.append(f"docs/names.json: table \"{t}\" is not in the data model in docs/spec/v1-feature-spec.md.")
    return problems


def main():
    problems = check()
    if problems:
        print("\n".join(problems))
        print(f"\n{len(problems)} broken reference(s).")
        return 1
    print("check_refs: clean")
    return 0


if __name__ == "__main__":
    sys.exit(main())
