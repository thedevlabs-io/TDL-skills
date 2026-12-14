#!/usr/bin/env python3
"""Track other people's skill repos and show what changed since the last audit.

    upstream.py list                    every source, its audited commit, and new commits since
    upstream.py diff <name>             commits, changed files and flagged files since the audit
    upstream.py mark <name> [<sha>]     record <sha> (default: the fetched head) as audited
    upstream.py add <name> <url> [--ref main] [--path subdir]
    upstream.py status [--notify]       quiet check for a scheduler; exit 10 on changes, 11 on a failed fetch
    upstream.py schedule [--apply]      print, or with --apply install, a weekly status check

Only git runs here, so a scheduled check costs no model usage. The audit itself is the agent's job.
State: $UPSTREAM_WATCH_STATE, else docs/upstreams.json in the repo this script lives in, else
~/.config/upstream-watch/upstreams.json. Clones are cached under ~/.cache/upstream-watch/.
"""
from __future__ import annotations

import argparse
import datetime
import json
import os
import platform
import re
import subprocess
import sys
from pathlib import Path
from xml.sax.saxutils import escape

SCRIPT = Path(__file__).resolve()
CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "upstream-watch"
CHANGES_FOUND = 10
FLAGGED_SUFFIXES = (".sh", ".py", ".js", ".mjs", ".ts", ".json", ".yaml", ".yml")
LAUNCH_LABEL = "io.thedevlabs.upstream-watch"
FETCH_FAILED = 11
NAME_PATTERN = re.compile(r"[a-z0-9][a-z0-9-]*")
SHA_PATTERN = re.compile(r"[0-9a-f]{4,40}")
REF_PATTERN = re.compile(r"[A-Za-z0-9][A-Za-z0-9._/-]*")
URL_PREFIXES = ("https://", "git@")


def state_path() -> Path:
    if os.environ.get("UPSTREAM_WATCH_STATE"):
        return Path(os.environ["UPSTREAM_WATCH_STATE"])
    in_repo = SCRIPT.parents[4] / "docs" / "upstreams.json"
    if in_repo.exists():
        return in_repo
    return Path.home() / ".config" / "upstream-watch" / "upstreams.json"


def validate(source: dict) -> None:
    """Names become paths and refs and urls reach git, so each must be plain data."""
    problems = []
    if not NAME_PATTERN.fullmatch(source["name"]):
        problems.append("name must be lowercase letters, digits and hyphens")
    if not source["url"].startswith(URL_PREFIXES):
        problems.append("url must start with https:// or git@")
    if not REF_PATTERN.fullmatch(source["ref"]):
        problems.append("ref must be a plain branch or tag name")
    if source["path"].startswith(("-", "/")) or ".." in Path(source["path"]).parts:
        problems.append("path must be a relative folder inside the repo")
    if source["audited_sha"] and not SHA_PATTERN.fullmatch(source["audited_sha"]):
        problems.append("audited_sha must be a hex commit id")
    if problems:
        sys.exit(f"[upstream-watch] source '{source['name']}': {'; '.join(problems)}")


def load_sources() -> list[dict]:
    path = state_path()
    if not path.exists():
        return []
    sources = json.loads(path.read_text())["sources"]
    for source in sources:
        validate(source)
    return sources


def save_sources(sources: list[dict]) -> None:
    path = state_path()
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps({"sources": sources}, indent=2) + "\n")


def find_source(sources: list[dict], name: str) -> dict:
    for source in sources:
        if source["name"] == name:
            return source
    sys.exit(f"[upstream-watch] no source named '{name}'. Known: {', '.join(s['name'] for s in sources)}")


def git(repo: Path, *args: str) -> str:
    result = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True)
    if result.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)}: {result.stderr.strip()}")
    return result.stdout.strip()


def fetch(source: dict) -> tuple[Path, str]:
    """Update the cached clone and return it with the fetched head commit."""
    repo = CACHE / source["name"]
    if not repo.exists():
        CACHE.mkdir(parents=True, exist_ok=True)
        result = subprocess.run(["git", "clone", "--quiet", "--filter=blob:none", "--no-checkout",
                                 "--", source["url"], str(repo)], capture_output=True, text=True)
        if result.returncode != 0:
            raise RuntimeError(f"git clone: {result.stderr.strip()}")
    git(repo, "fetch", "--quiet", "origin", "--", source["ref"])
    return repo, git(repo, "rev-parse", "FETCH_HEAD")


def fetch_or_report(source: dict) -> tuple[Path, str] | None:
    try:
        return fetch(source)
    except RuntimeError as error:
        print(f"[upstream-watch] {source['name']}: fetch failed: {error}", file=sys.stderr)
        return None


def resolve(repo: Path, sha: str | None) -> str | None:
    if not sha:
        return None
    try:
        return git(repo, "rev-parse", "--verify", f"{sha}^{{commit}}")
    except RuntimeError:
        return None


def scope(source: dict) -> list[str]:
    return ["--", source["path"]] if source["path"] else []


def new_commits(repo: Path, source: dict, base: str | None, head: str) -> list[str]:
    span = f"{base}..{head}" if base else head
    log = git(repo, "log", "--format=%h %as %s", span, *scope(source))
    return log.splitlines() if log else []


def cmd_list(_: argparse.Namespace) -> int:
    exit_code = 0
    for source in load_sources():
        fetched = fetch_or_report(source)
        if not fetched:
            print(f"{source['name']:<20} fetch failed (see above)")
            exit_code = FETCH_FAILED
            continue
        repo, head = fetched
        base = resolve(repo, source["audited_sha"])
        if source["audited_sha"] and not base:
            state = "audited commit not found upstream (history rewritten?)"
        elif not base:
            state = "never audited: run a baseline audit"
        else:
            count = len(new_commits(repo, source, base, head))
            state = f"{count} new commit(s)" if count else "up to date"
        print(f"{source['name']:<20} audited {source['audited_on'] or '-':<10}  head {head[:7]}  {state}")
    return exit_code


def print_baseline(repo: Path, source: dict, head: str) -> None:
    print("No audited commit. Baseline: every skill and licence file at the current head.\n")
    files = git(repo, "ls-tree", "-r", "--name-only", head, *scope(source)[1:]).splitlines()
    code_by_folder: dict[str, int] = {}
    for path in files:
        if path.endswith("SKILL.md") or Path(path).name.upper().startswith("LICENSE"):
            print(f"  {path}")
        elif path.endswith(FLAGGED_SUFFIXES):
            inside = path[len(source["path"]):].lstrip("/") if source["path"] else path
            folder = inside.split("/")[0] if "/" in inside else "."
            code_by_folder[folder] = code_by_folder.get(folder, 0) + 1
    if code_by_folder:
        print("\nFiles that run or configure code, by top-level folder (audit these for risk):")
        for folder, count in sorted(code_by_folder.items()):
            print(f"  {folder}/  {count} file(s)")


def print_changes(repo: Path, source: dict, base: str, head: str) -> None:
    commits = new_commits(repo, source, base, head)
    print(f"{len(commits)} commit(s) since {base[:7]}:")
    for line in commits:
        print(f"  {line}")
    status = git(repo, "diff", "--name-status", f"{base}..{head}", *scope(source))
    print("\nChanged files (A added, M modified, D deleted, R renamed):")
    for line in status.splitlines():
        path = line.split("\t")[-1]
        flags = []
        if path.endswith("SKILL.md"):
            flags.append("skill")
        if Path(path).name.upper().startswith("LICENSE"):
            flags.append("LICENCE")
        if path.endswith(FLAGGED_SUFFIXES):
            flags.append("runs or configures code")
        print(f"  {line}" + (f"   <- {', '.join(flags)}" if flags else ""))
    print(f"\nRead a change: git -C {repo} diff {base[:7]}..{head[:7]} -- <file>")


def cmd_diff(args: argparse.Namespace) -> int:
    source = find_source(load_sources(), args.name)
    fetched = fetch_or_report(source)
    if not fetched:
        return FETCH_FAILED
    repo, head = fetched
    base = resolve(repo, source["audited_sha"])
    print(f"# {source['name']}  {source['url']}  path={source['path'] or '/'}  head={head[:7]}\n")
    if source["audited_sha"] and not base:
        print(f"Audited commit {source['audited_sha']} is not in the upstream history. Treat this as a baseline.\n")
    if base:
        print_changes(repo, source, base, head)
    else:
        print_baseline(repo, source, head)
    print(f"\nRead a file at head: git -C {repo} show {head[:7]}:<path>")
    return 0


def cmd_mark(args: argparse.Namespace) -> int:
    sources = load_sources()
    source = find_source(sources, args.name)
    fetched = fetch_or_report(source)
    if not fetched:
        return FETCH_FAILED
    repo, head = fetched
    sha = resolve(repo, args.sha or head)
    if not sha:
        sys.exit(f"[upstream-watch] {args.sha} is not a commit in {source['url']}")
    source["audited_sha"] = sha
    source["audited_on"] = datetime.date.today().isoformat()
    save_sources(sources)
    print(f"[upstream-watch] {source['name']} audited at {sha[:7]} ({state_path()})")
    return 0


def cmd_add(args: argparse.Namespace) -> int:
    sources = load_sources()
    if any(s["name"] == args.name for s in sources):
        sys.exit(f"[upstream-watch] '{args.name}' is already tracked")
    source = {"name": args.name, "url": args.url, "ref": args.ref, "path": args.path,
              "audited_sha": None, "audited_on": None}
    validate(source)
    if not fetch_or_report(source):
        return FETCH_FAILED
    sources.append(source)
    save_sources(sources)
    print(f"[upstream-watch] tracking {args.name}. Run: upstream.py diff {args.name}")
    return 0


def notify(message: str) -> None:
    if platform.system() == "Darwin":
        subprocess.run(["osascript", "-e", "on run argv",
                        "-e", 'display notification (item 1 of argv) with title "upstream-watch"',
                        "-e", "end run", message], check=False)


def cmd_status(args: argparse.Namespace) -> int:
    changed, failed = [], []
    for source in load_sources():
        fetched = fetch_or_report(source)
        if not fetched:
            failed.append(source["name"])
            continue
        repo, head = fetched
        base = resolve(repo, source["audited_sha"])
        if not base or new_commits(repo, source, base, head):
            changed.append(source["name"])
    if not changed and not failed:
        print("[upstream-watch] all sources match their audited commit")
        return 0
    parts = []
    if changed:
        parts.append(f"New upstream changes: {', '.join(changed)}. Run /upstream-watch.")
    if failed:
        parts.append(f"Fetch failed: {', '.join(failed)}.")
    message = " ".join(parts)
    print(f"[upstream-watch] {message}")
    if args.notify:
        notify(message)
    return FETCH_FAILED if failed else CHANGES_FOUND


def launch_agent_plist() -> str:
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>{LAUNCH_LABEL}</string>
  <key>ProgramArguments</key>
  <array><string>/usr/bin/python3</string><string>{escape(str(SCRIPT))}</string><string>status</string><string>--notify</string></array>
  <key>EnvironmentVariables</key>
  <dict><key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string></dict>
  <key>StartCalendarInterval</key>
  <dict><key>Weekday</key><integer>1</integer><key>Hour</key><integer>10</integer><key>Minute</key><integer>0</integer></dict>
  <key>StandardErrorPath</key><string>{escape(str(CACHE))}/status.log</string>
</dict>
</plist>
"""


def cmd_schedule(args: argparse.Namespace) -> int:
    if platform.system() != "Darwin":
        print("Add this line with `crontab -e` (Mondays 10:00; cron mails the output):")
        print(f"0 10 * * 1 python3 {SCRIPT} status")
        return 0
    plist = Path.home() / "Library" / "LaunchAgents" / f"{LAUNCH_LABEL}.plist"
    if not args.apply:
        print(f"Would write {plist} (Mondays 10:00, macOS notification when a source changed):\n")
        print(launch_agent_plist())
        print("Re-run with --apply to install it.")
        return 0
    CACHE.mkdir(parents=True, exist_ok=True)
    plist.parent.mkdir(parents=True, exist_ok=True)
    plist.write_text(launch_agent_plist())
    domain = f"gui/{os.getuid()}"
    subprocess.run(["launchctl", "bootout", domain, str(plist)], capture_output=True)
    subprocess.run(["launchctl", "bootstrap", domain, str(plist)], check=True)
    print(f"[upstream-watch] installed {plist}. Remove with: launchctl bootout {domain} {plist} && rm {plist}")
    return 0


def parser() -> argparse.ArgumentParser:
    top = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = top.add_subparsers(dest="command", required=True)
    sub.add_parser("list").set_defaults(run=cmd_list)
    diff = sub.add_parser("diff")
    diff.add_argument("name")
    diff.set_defaults(run=cmd_diff)
    mark = sub.add_parser("mark")
    mark.add_argument("name")
    mark.add_argument("sha", nargs="?")
    mark.set_defaults(run=cmd_mark)
    add = sub.add_parser("add")
    add.add_argument("name")
    add.add_argument("url")
    add.add_argument("--ref", default="main")
    add.add_argument("--path", default="")
    add.set_defaults(run=cmd_add)
    status = sub.add_parser("status")
    status.add_argument("--notify", action="store_true")
    status.set_defaults(run=cmd_status)
    schedule = sub.add_parser("schedule")
    schedule.add_argument("--apply", action="store_true")
    schedule.set_defaults(run=cmd_schedule)
    return top


if __name__ == "__main__":
    arguments = parser().parse_args()
    sys.exit(arguments.run(arguments))
