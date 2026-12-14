#!/usr/bin/env python3
"""Report what a Claude Code conversation cost at API prices, and what it did.

    session_cost.py --prices prices.json <session.jsonl> [<session.jsonl> ...] [--tz Asia/Kolkata] [--json]

Each <session.jsonl> lives in ~/.claude/projects/<project>/. Its subagents are read from
<session>/subagents/*.jsonl and its side calls (compaction) from
<session>/subagents/model-calls/calls.jsonl.record. Pass several sessions to count a
conversation that was resumed or forked into new files; repeated entries count once.

prices.json holds USD per million tokens, copied from the official pricing page at run time:

    {"source": "<pricing page URL>", "retrieved": "YYYY-MM-DD",
     "models": {"<model id>": {"input": 0, "output": 0, "cache_write_5m": 0,
                               "cache_write_1h": 0, "cache_read": 0,
                               "fast": {<the same five keys>},
                               "long_context": {"above_prompt_tokens": 0, <the same five keys>}}},
     "us_inference_multiplier": 1.1, "web_search_per_1000": 10}

`fast`, `long_context` and the two top-level keys are needed only when calls use them. A call
the table cannot price is counted under "unpriced", never as zero.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from collections import Counter, defaultdict
from collections.abc import Iterator
from dataclasses import dataclass, field
from datetime import datetime, timedelta, tzinfo
from pathlib import Path
from typing import Any
from zoneinfo import ZoneInfo

RATE_KEYS = ("input", "output", "cache_write_5m", "cache_write_1h", "cache_read")
NOT_TYPED_PREFIXES = (
    "<task-notification",
    "<system-reminder>",
    "<local-command",
    "<command-name>",
    "<command-message>",
    "<bash-input>",
    "<bash-stdout>",
    "<bash-stderr>",
    "<cross-session",
    "[Cross-session delivery",
    "[SYSTEM NOTIFICATION",
    "[Request interrupted",
    "[T3 Code: the agent in",
    "Note: the T3 server restarted",
    "This session is being continued",
    "Caveat:",
)
LIMIT_ERROR = re.compile(r"rate_limit|\b429\b|quota|usage limit|limit reached|credit balance", re.IGNORECASE)

Entry = dict[str, Any]


@dataclass
class Call:
    origin: str
    model: str
    usage: dict[str, Any]
    timestamp: str | None


@dataclass
class Tally:
    calls: int = 0
    input: int = 0
    output: int = 0
    cache_write: int = 0
    cache_read: int = 0
    cost: float = 0.0

    def add(self, usage: dict[str, Any], cost: float) -> None:
        self.calls += 1
        self.input += usage.get("input_tokens") or 0
        self.output += usage.get("output_tokens") or 0
        self.cache_write += usage.get("cache_creation_input_tokens") or 0
        self.cache_read += usage.get("cache_read_input_tokens") or 0
        self.cost += cost


@dataclass
class Session:
    calls: dict[tuple[str, str], Call] = field(default_factory=dict)
    prompts: dict[str, str] = field(default_factory=dict)
    slash_commands: int = 0
    timestamps: list[datetime] = field(default_factory=list)
    agent_files: list[Path] = field(default_factory=list)
    agent_types: Counter[str] = field(default_factory=Counter)
    agent_seconds: float = 0.0
    errors: list[tuple[datetime, bool]] = field(default_factory=list)
    prs: dict[str, str] = field(default_factory=dict)


def parse_time(value: str) -> datetime:
    return datetime.fromisoformat(value.replace("Z", "+00:00"))


def read_jsonl(path: Path) -> Iterator[Entry]:
    with path.open(errors="replace") as fh:
        for line in fh:
            try:
                entry = json.loads(line)
            except json.JSONDecodeError:
                continue
            if isinstance(entry, dict):
                yield entry


def load_prices(path: Path) -> dict[str, Any]:
    table: dict[str, Any] = json.loads(path.read_text())
    models = table.get("models")
    if not isinstance(models, dict) or not models:
        sys.exit(f"[session-cost] {path} has no 'models' table")
    for model, rates in models.items():
        for tier in [rates, rates.get("fast"), rates.get("long_context")]:
            if tier is None:
                continue
            missing = [k for k in RATE_KEYS if not isinstance(tier.get(k), (int, float))]
            if missing:
                sys.exit(f"[session-cost] {path}: {model} lacks numeric {', '.join(missing)}")
        long_context = rates.get("long_context")
        if long_context and not isinstance(long_context.get("above_prompt_tokens"), int):
            sys.exit(f"[session-cost] {path}: {model} long_context needs above_prompt_tokens")
    return table


def prompt_tokens(usage: dict[str, Any]) -> int:
    return sum(usage.get(k) or 0 for k in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens"))


def price_call(call: Call, table: dict[str, Any]) -> float | None:
    models = table["models"]
    rates = models.get(call.model) or models.get(re.sub(r"\[.*\]$", "", call.model))
    if rates is None:
        return None
    usage = call.usage
    if usage.get("speed") == "fast":
        rates = rates.get("fast")
        if rates is None:
            return None
    long_context = rates.get("long_context")
    if long_context and prompt_tokens(usage) > long_context["above_prompt_tokens"]:
        rates = long_context
    writes = usage.get("cache_creation") or {}
    write_1h = writes.get("ephemeral_1h_input_tokens") or 0
    write_5m = writes.get("ephemeral_5m_input_tokens")
    if write_5m is None:
        write_5m = (usage.get("cache_creation_input_tokens") or 0) - write_1h
    dollars = (
        float(
            (usage.get("input_tokens") or 0) * rates["input"]
            + (usage.get("output_tokens") or 0) * rates["output"]
            + write_5m * rates["cache_write_5m"]
            + write_1h * rates["cache_write_1h"]
            + (usage.get("cache_read_input_tokens") or 0) * rates["cache_read"]
        )
        / 1e6
    )
    if usage.get("inference_geo") == "us":
        multiplier = table.get("us_inference_multiplier")
        if multiplier is None:
            return None
        dollars *= float(multiplier)
    searches = (usage.get("server_tool_use") or {}).get("web_search_requests") or 0
    if searches:
        per_1000 = table.get("web_search_per_1000")
        if per_1000 is None:
            return None
        dollars += searches * float(per_1000) / 1000
    return dollars


def text_of(content: Any) -> str | None:
    if isinstance(content, str):
        return content
    if not isinstance(content, list):
        return None
    parts = []
    for block in content:
        if not isinstance(block, dict) or block.get("type") == "tool_result":
            return None
        if block.get("type") == "text":
            parts.append(block.get("text", ""))
    return "\n".join(parts) if parts else None


def typed_prompt(entry: Entry) -> str | None:
    """The text of a message the user typed, or None for tool results, notices and relays."""
    if entry.get("isMeta") or entry.get("isCompactSummary") or "toolUseResult" in entry:
        return None
    origin = entry.get("origin")
    if isinstance(origin, dict) and origin.get("kind") not in (None, "human"):
        return None
    if entry.get("promptSource") == "system":
        return None
    text = text_of((entry.get("message") or {}).get("content"))
    if not text or not text.strip() or text.lstrip().startswith(NOT_TYPED_PREFIXES):
        return None
    return text.strip()


def api_error_text(entry: Entry) -> str | None:
    if entry.get("type") == "system" and entry.get("subtype") == "api_error":
        return str(entry.get("error") or entry.get("content") or "")
    if entry.get("type") == "assistant" and entry.get("isApiErrorMessage"):
        return json.dumps((entry.get("message") or {}).get("content")) + str(entry.get("error") or "")
    return None


def read_transcript(path: Path, origin: str, session: Session) -> None:
    for entry in read_jsonl(path):
        stamp = entry.get("timestamp")
        if stamp:
            session.timestamps.append(parse_time(stamp))
        kind = entry.get("type")
        message = entry.get("message") or {}
        if kind == "assistant" and message.get("usage") and message.get("id") and message.get("model") != "<synthetic>":
            key = (message["id"], str(entry.get("requestId")))
            session.calls.setdefault(key, Call(origin, message.get("model") or "?", message["usage"], stamp))
        elif kind == "user" and origin == "main":
            text = typed_prompt(entry)
            if text is not None:
                session.prompts.setdefault(entry.get("uuid") or text, text)
            elif "<command-name>" in (text_of(message.get("content")) or ""):
                session.slash_commands += 1
        elif kind == "pr-link" and entry.get("prUrl"):
            session.prs.setdefault(entry["prUrl"], entry.get("prRepository") or "")
        error = api_error_text(entry)
        if error is not None and stamp:
            session.errors.append((parse_time(stamp), bool(LIMIT_ERROR.search(error))))


def read_side_calls(record: Path, session: Session) -> None:
    sent_model = "?"
    for index, entry in enumerate(read_jsonl(record)):
        attachment = entry.get("attachment") or {}
        if isinstance(attachment.get("sent"), dict):
            sent_model = attachment["sent"].get("model") or "?"
        came = attachment.get("came")
        if isinstance(came, dict) and came.get("usage"):
            key = (f"{record}:{index}", str(came.get("requestId")))
            session.calls.setdefault(key, Call("side", sent_model, came["usage"], entry.get("timestamp")))


def read_agent(path: Path, session: Session) -> None:
    session.agent_files.append(path)
    meta = path.with_suffix(".meta.json")
    agent_type = "unknown"
    if meta.exists():
        agent_type = json.loads(meta.read_text()).get("agentType") or "unknown"
    session.agent_types[agent_type] += 1
    before = len(session.timestamps)
    read_transcript(path, "subagent", session)
    own = session.timestamps[before:]
    if own:
        session.agent_seconds += (max(own) - min(own)).total_seconds()


def load_session(paths: list[Path]) -> Session:
    session = Session()
    seen_agents: set[str] = set()
    for path in paths:
        read_transcript(path, "main", session)
        folder = path.with_suffix("") / "subagents"
        for agent in sorted(folder.glob("*.jsonl")):
            if agent.name not in seen_agents:
                seen_agents.add(agent.name)
                read_agent(agent, session)
        record = folder / "model-calls" / "calls.jsonl.record"
        if record.exists():
            read_side_calls(record, session)
    return session


def windows(stamps: list[datetime], gap: timedelta) -> list[tuple[datetime, datetime, int]]:
    """Group sorted times into runs whose neighbours are at most `gap` apart."""
    runs: list[tuple[datetime, datetime, int]] = []
    for stamp in sorted(stamps):
        if runs and stamp - runs[-1][1] <= gap:
            start, _, count = runs[-1]
            runs[-1] = (start, stamp, count + 1)
        else:
            runs.append((stamp, stamp, 1))
    return runs


def cost_report(session: Session, table: dict[str, Any]) -> dict[str, Any]:
    tallies: dict[str, Tally] = defaultdict(Tally)
    unpriced: dict[str, Tally] = defaultdict(Tally)
    for call in session.calls.values():
        cost = price_call(call, table)
        if cost is None:
            unpriced[call.model].add(call.usage, 0.0)
            continue
        for bucket in ("total", f"origin:{call.origin}", f"model:{call.model}"):
            tallies[bucket].add(call.usage, cost)
    return {
        "prices": {"source": table.get("source"), "retrieved": table.get("retrieved")},
        "cost_usd": round(tallies["total"].cost, 2),
        "complete": not unpriced,
        "model_calls": len(session.calls),
        "usage": {name: {**vars(t), "cost": round(t.cost, 2)} for name, t in sorted(tallies.items())},
        "unpriced": {name: {**vars(t), "cost": None} for name, t in unpriced.items()},
    }


def time_report(session: Session, tz: tzinfo, idle: timedelta, outage_gap: timedelta) -> dict[str, Any]:
    def show(moment: datetime) -> str:
        return moment.astimezone(tz).strftime("%d/%m/%Y %H:%M")

    stamps = sorted(session.timestamps)
    span = stamps[-1] - stamps[0] if stamps else timedelta(0)
    idle_time = sum((b - a for a, b in zip(stamps, stamps[1:]) if b - a > idle), timedelta(0))
    limit_errors = [moment for moment, is_limit in session.errors if is_limit]
    return {
        "start": show(stamps[0]) if stamps else None,
        "end": show(stamps[-1]) if stamps else None,
        "elapsed_hours": round(span.total_seconds() / 3600, 2),
        "active_hours": round((span - idle_time).total_seconds() / 3600, 2),
        "idle_gap_minutes": idle.total_seconds() / 60,
        "usage_limit_outages": [
            {"start": show(a), "end": show(b), "minutes": round((b - a).total_seconds() / 60), "errors": n}
            for a, b, n in windows(limit_errors, outage_gap)
        ],
        "other_api_errors": len(session.errors) - len(limit_errors),
    }


def activity_report(session: Session) -> dict[str, Any]:
    return {
        "prompts_typed": len(session.prompts),
        "slash_commands": session.slash_commands,
        "agents_spawned": len(session.agent_files),
        "agents_by_type": dict(session.agent_types.most_common()),
        "agent_hours": round(session.agent_seconds / 3600, 2),
        "prs": sorted(session.prs),
    }


def print_text(report: dict[str, Any]) -> None:
    complete = "" if report["complete"] else " (partial: see unpriced)"
    print(f"API-equivalent cost  ${report['cost_usd']:,.2f}{complete}")
    print(f"Prices               {report['prices']['source']} (retrieved {report['prices']['retrieved']})")
    print(f"Model calls          {report['model_calls']:,}")
    for name, t in report["usage"].items():
        print(
            f"  {name:<28} {t['calls']:>7,} calls  in {t['input']:>12,}  out {t['output']:>12,}  "
            f"cache w {t['cache_write']:>13,}  r {t['cache_read']:>15,}  ${t['cost']:>10,.2f}"
        )
    for name, t in report["unpriced"].items():
        print(f"  unpriced {name:<19} {t['calls']:>7,} calls  out {t['output']:,}")
    print(f"Prompts typed        {report['prompts_typed']} (plus {report['slash_commands']} slash commands)")
    print(
        f"Agents spawned       {report['agents_spawned']} {report['agents_by_type']}, {report['agent_hours']} agent-hours"
    )
    print(
        f"Elapsed              {report['start']} to {report['end']}: {report['elapsed_hours']} h, "
        f"{report['active_hours']} h active (gaps over {report['idle_gap_minutes']:.0f} min left out)"
    )
    print(f"PRs                  {len(report['prs'])}")
    for url in report["prs"]:
        print(f"  {url}")
    outages = report["usage_limit_outages"]
    print(f"Usage-limit outages  {len(outages)}, {sum(o['minutes'] for o in outages)} min in total")
    for o in outages:
        print(f"  {o['start']} to {o['end']}  {o['minutes']} min, {o['errors']} errors")
    print(f"Other API errors     {report['other_api_errors']}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("sessions", nargs="+", type=Path)
    parser.add_argument("--prices", type=Path, required=True)
    parser.add_argument("--tz", help="IANA time zone for times, default: this machine's")
    parser.add_argument("--idle-minutes", type=float, default=20)
    parser.add_argument("--outage-gap-minutes", type=float, default=15)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()
    for path in args.sessions:
        if not path.is_file():
            sys.exit(f"[session-cost] no such transcript: {path}")
    table = load_prices(args.prices)
    tz: tzinfo = ZoneInfo(args.tz) if args.tz else datetime.now().astimezone().tzinfo or ZoneInfo("UTC")
    session = load_session(args.sessions)
    report = {
        **cost_report(session, table),
        **activity_report(session),
        **time_report(session, tz, timedelta(minutes=args.idle_minutes), timedelta(minutes=args.outage_gap_minutes)),
    }
    if args.json:
        json.dump(report, sys.stdout, indent=1)
        print()
    else:
        print_text(report)


if __name__ == "__main__":
    main()
