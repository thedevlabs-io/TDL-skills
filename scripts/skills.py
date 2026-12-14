#!/usr/bin/env python3
"""Validate every SKILL.md and keep .claude-plugin/marketplace.json in step with the tree.

    python3 scripts/skills.py check   fail on a bad skill or a stale manifest (CI, make check)
    python3 scripts/skills.py build   rewrite the manifest from the tree
    python3 scripts/skills.py list    print one table row per skill, for the README
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = ROOT / ".claude-plugin" / "marketplace.json"
TIERS = {"skills": "tdl-skills", "experimental": "tdl-skills-experimental"}
NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")


def frontmatter(path: Path) -> dict[str, str]:
    match = re.match(r"---\n(.*?)\n---\n", path.read_text(), re.S)
    if not match:
        return {}
    fields: dict[str, str] = {}
    for line in match.group(1).splitlines():
        key, sep, value = line.partition(":")
        if sep and re.match(r"^[a-z-]+$", key):
            fields[key] = value.strip().strip('"')
    return fields


def find_skills() -> list[dict[str, str]]:
    skills = []
    for tier in TIERS:
        for path in sorted((ROOT / tier).glob("*/*/SKILL.md")):
            fields = frontmatter(path)
            skills.append({
                "tier": tier,
                "group": path.parent.parent.name,
                "dir": path.parent.name,
                "path": "./" + path.parent.relative_to(ROOT).as_posix(),
                "name": fields.get("name", ""),
                "description": fields.get("description", ""),
                "slash_only": fields.get("disable-model-invocation") == "true",
            })
    return skills


def problems(skills: list[dict[str, str]]) -> list[str]:
    found = []
    seen: dict[str, str] = {}
    for s in skills:
        where = s["path"]
        if not s["name"]:
            found.append(f"{where}: SKILL.md has no frontmatter name")
        elif s["name"] != s["dir"]:
            found.append(f"{where}: name '{s['name']}' does not match its folder")
        elif not NAME_RE.match(s["name"]) or len(s["name"]) > 64:
            found.append(f"{where}: name must be lowercase a-z, 0-9 and hyphens, at most 64 chars")
        if not s["description"]:
            found.append(f"{where}: SKILL.md has no description")
        elif len(s["description"]) > 1024:
            found.append(f"{where}: description is {len(s['description'])} chars, the limit is 1024")
        if s["name"] in seen:
            found.append(f"{where}: name '{s['name']}' is also used by {seen[s['name']]}")
        seen[s["name"]] = where
    stray = [p for tier in TIERS for p in (ROOT / tier).glob("*/SKILL.md")]
    found += [f"{p.relative_to(ROOT)}: skills live at <tier>/<group>/<name>/SKILL.md" for p in stray]
    return found


def manifest(skills: list[dict[str, str]]) -> dict:
    agents = sorted("./" + p.relative_to(ROOT).as_posix() for p in (ROOT / "agents").glob("*.md"))
    plugins = []
    for tier, plugin in TIERS.items():
        entry = {
            "name": plugin,
            "source": "./",
            "strict": False,
            "description": "Published TDL skills." if tier == "skills"
            else "Experimental TDL skills. They may change or disappear between commits.",
            "skills": [s["path"] for s in skills if s["tier"] == tier],
        }
        if tier == "skills":
            entry["agents"] = agents
        plugins.append(entry)
    return {
        "name": "tdl-skills",
        "owner": {"name": "thedevlabs.io"},
        "description": "Agent skills, subagents and Claude Code config from thedevlabs.io.",
        "plugins": plugins,
    }


def render(data: dict) -> str:
    return json.dumps(data, indent=2) + "\n"


def main() -> int:
    command = sys.argv[1] if len(sys.argv) > 1 else "check"
    skills = find_skills()
    if command == "list":
        for s in skills:
            mark = " (slash only)" if s["slash_only"] else ""
            print(f"| {s['tier']}/{s['group']} | `{s['name']}`{mark} |")
        return 0
    errors = problems(skills)
    for error in errors:
        print(f"[skills] {error}", file=sys.stderr)
    if errors:
        return 1
    expected = render(manifest(skills))
    if command == "build":
        MANIFEST.parent.mkdir(exist_ok=True)
        MANIFEST.write_text(expected)
        print(f"[skills] wrote {MANIFEST.relative_to(ROOT)} ({len(skills)} skills)")
        return 0
    if command == "check":
        if not MANIFEST.exists() or MANIFEST.read_text() != expected:
            print("[skills] .claude-plugin/marketplace.json is stale. Run: make manifest", file=sys.stderr)
            return 1
        print(f"[skills] {len(skills)} skills valid, manifest current")
        return 0
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main())
