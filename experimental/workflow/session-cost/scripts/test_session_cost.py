"""Run with: uvx pytest experimental/workflow/session-cost/scripts"""

from __future__ import annotations

import json
from datetime import timedelta, timezone
from pathlib import Path
from typing import Any

import pytest
import session_cost as sc

RATES = {"input": 4, "output": 20, "cache_write_5m": 5, "cache_write_1h": 8, "cache_read": 0.2}
TABLE: dict[str, Any] = {"source": "test", "retrieved": "2026-12-13", "models": {"m": RATES}}


def usage(**tokens: Any) -> dict[str, Any]:
    return {
        "input_tokens": 0,
        "output_tokens": 0,
        "cache_creation_input_tokens": 0,
        "cache_read_input_tokens": 0,
        **tokens,
    }


def assistant(mid: str, rid: str, model: str = "m", **tokens: Any) -> dict[str, Any]:
    return {
        "type": "assistant",
        "requestId": rid,
        "timestamp": "2026-12-10T10:00:00Z",
        "message": {"id": mid, "model": model, "usage": usage(**tokens)},
    }


def user(text: str, **extra: Any) -> dict[str, Any]:
    return {"type": "user", "uuid": text, "timestamp": "2026-12-10T10:00:00Z", "message": {"content": text}, **extra}


def write(path: Path, entries: list[dict[str, Any]]) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("".join(json.dumps(e) + "\n" for e in entries))
    return path


def report(main: Path) -> dict[str, Any]:
    session = sc.load_session([main])
    return {
        **sc.cost_report(session, TABLE),
        **sc.activity_report(session),
        **sc.time_report(session, timezone.utc, timedelta(minutes=20), timedelta(minutes=15)),
    }


def test_counts_a_call_once_per_message_and_request(tmp_path: Path) -> None:
    main = write(
        tmp_path / "s.jsonl",
        [assistant("a", "r1", output_tokens=1000), assistant("a", "r1", output_tokens=1000), assistant("a", "r2")],
    )
    result = report(main)
    assert result["model_calls"] == 2
    assert result["cost_usd"] == pytest.approx(0.02)


def test_prices_cache_writes_by_duration_and_reports_unknown_models(tmp_path: Path) -> None:
    split = {"ephemeral_5m_input_tokens": 1_000_000, "ephemeral_1h_input_tokens": 1_000_000}
    main = write(
        tmp_path / "s.jsonl",
        [
            assistant("a", "r", cache_creation_input_tokens=2_000_000, cache_creation=split),
            assistant("b", "r", model="other", output_tokens=5),
        ],
    )
    result = report(main)
    assert result["cost_usd"] == pytest.approx(13.0)
    assert result["complete"] is False
    assert result["unpriced"]["other"]["calls"] == 1


def test_fast_calls_need_fast_rates_and_long_prompts_use_the_long_context_tier() -> None:
    table = {"models": {"m": {**RATES, "long_context": {**RATES, "input": 8, "above_prompt_tokens": 100}}}}
    fast = sc.Call("main", "m", usage(input_tokens=10, speed="fast"), None)
    long_prompt = sc.Call("main", "m", usage(input_tokens=1_000_000), None)
    assert sc.price_call(fast, table) is None
    assert sc.price_call(long_prompt, table) == pytest.approx(8.0)


def test_counts_only_typed_prompts(tmp_path: Path) -> None:
    tool_result = [{"type": "tool_result", "content": "ok"}]
    main = write(
        tmp_path / "s.jsonl",
        [
            user("fix the build"),
            user("ship it", origin={"kind": "human"}),
            {**user("x"), "message": {"content": tool_result}},
            user("<task-notification> done", origin={"kind": "task-notification"}),
            user("from another agent", origin={"kind": "peer"}),
            user("background finished", promptSource="system"),
            user("[T3 Code: the agent in thread 1 says hi"),
            user("skill body", isMeta=True),
            user("<command-name>/compact</command-name>"),
        ],
    )
    result = report(main)
    assert result["prompts_typed"] == 2
    assert result["slash_commands"] == 1


def test_groups_usage_limit_errors_into_outage_windows(tmp_path: Path) -> None:
    def error(at: str, text: str) -> dict[str, Any]:
        return {"type": "system", "subtype": "api_error", "timestamp": at, "error": text}

    main = write(
        tmp_path / "s.jsonl",
        [
            error("2026-12-10T10:00:00Z", "429 rate_limit"),
            error("2026-12-10T10:09:00Z", "500 quota_exhausted"),
            error("2026-12-10T12:00:00Z", "429 rate_limit"),
            error("2026-12-10T12:30:00Z", "tls: dial failed"),
        ],
    )
    result = report(main)
    assert [(o["minutes"], o["errors"]) for o in result["usage_limit_outages"]] == [(9, 2), (0, 1)]
    assert result["other_api_errors"] == 1


def test_reads_subagents_side_calls_and_pr_links(tmp_path: Path) -> None:
    main = write(
        tmp_path / "s.jsonl",
        [{"type": "pr-link", "prUrl": "https://github.com/o/r/pull/1", "prRepository": "o/r"}] * 2,
    )
    agents = tmp_path / "s" / "subagents"
    write(agents / "agent-1.jsonl", [assistant("c", "r", output_tokens=1000)])
    (agents / "agent-1.meta.json").write_text(json.dumps({"agentType": "implementer"}))
    write(
        agents / "model-calls" / "calls.jsonl.record",
        [
            {"attachment": {"sent": {"model": "m"}}},
            {"attachment": {"came": {"requestId": None, "usage": usage(output_tokens=1000)}}},
        ],
    )
    result = report(main)
    assert result["agents_by_type"] == {"implementer": 1}
    assert result["usage"]["origin:side"]["calls"] == 1
    assert result["usage"]["origin:subagent"]["calls"] == 1
    assert result["prs"] == ["https://github.com/o/r/pull/1"]


def test_refuses_a_prices_table_with_a_missing_rate(tmp_path: Path) -> None:
    path = tmp_path / "prices.json"
    path.write_text(json.dumps({"models": {"m": {"input": 1}}}))
    with pytest.raises(SystemExit, match="lacks numeric output"):
        sc.load_prices(path)
