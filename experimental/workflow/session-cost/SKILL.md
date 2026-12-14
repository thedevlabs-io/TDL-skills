---
name: session-cost
description: Report what a Claude Code conversation cost at API prices, with tokens, model calls, prompts the user typed, subagents spawned, elapsed and active time, PRs and usage-limit outages, read from the local transcripts. Use when the user asks "what did this session cost", "how many tokens or agents did that run use", "how long did it take", or wants numbers for a write-up of a long run.
argument-hint: optional - which conversation (defaults to the current one), and a time zone
---

# Session cost

Arguments: $ARGUMENTS

`scripts/session_cost.py` next to this file reads the transcripts and prints the report. It needs
Python 3.9 or later and nothing else.

## Steps

1. **Find the transcripts.** Claude Code writes each conversation to
   `~/.claude/projects/<project>/<session-id>.jsonl`. `<project>` is the working folder with
   every `/` and `.` replaced by `-`. For the current conversation, take the most recently
   changed `.jsonl` there. For another one, grep the folder for a phrase the user remembers
   typing. If the conversation was resumed or forked into new files, pass all of them; repeated
   entries count once. Subagents (`<session-id>/subagents/*.jsonl`) and side calls such as
   compaction (`<session-id>/subagents/model-calls/calls.jsonl.record`) are read automatically.
2. **Get today's prices.** Open the official pricing page,
   <https://platform.claude.com/docs/en/about-claude/pricing>, and copy the rates of every model
   the transcripts use into a prices file in the session's scratch folder. Never reuse an old
   file or prices from memory. Rates are USD per million tokens:

   ```json
   {"source": "https://platform.claude.com/docs/en/about-claude/pricing", "retrieved": "YYYY-MM-DD",
    "models": {"<model id>": {"input": 0, "output": 0, "cache_write_5m": 0,
                              "cache_write_1h": 0, "cache_read": 0}}}
   ```

   Add these only when the transcripts need them, from the same page: a `"fast"` object with the
   five rates for fast-mode calls, a `"long_context"` object with the five rates plus
   `"above_prompt_tokens"` for a model priced by prompt length, a top-level
   `"us_inference_multiplier"` for US-only inference, and `"web_search_per_1000"`. The script
   lists any call it cannot price as "unpriced" and marks the total partial. It never counts an
   unpriced call as zero.
3. **Run it:**

   ```sh
   python3 <this skill's folder>/scripts/session_cost.py --prices <prices.json> \
     --tz <IANA zone> <session.jsonl> [<session.jsonl> ...]
   ```

   `--json` prints the same report as JSON. `--idle-minutes` (default 20) sets the gap that
   counts as idle time, and `--outage-gap-minutes` (default 15) sets the gap that splits two
   outages.
4. **Report** the numbers as a short table: cost and where it went (main, subagents, side
   calls), tokens, model calls, prompts typed, agents by type, elapsed and active hours, PRs and
   outages. Name the prices source and its date. Say "API-equivalent": a subscription plan bills
   differently.

## How it counts

- **Model calls** are deduplicated by `(message.id, requestId)`. Claude Code writes one
  transcript entry per content block, so the raw entry count is about twice the real number.
- **Prompts typed** are the user's own messages only. Tool results, system notices, task
  notifications, compaction summaries, skill bodies and messages relayed from other agents or
  sessions do not count. Slash commands are counted on their own.
- **Elapsed** runs from the first to the last entry in any of the transcripts. **Active** leaves
  out each gap longer than `--idle-minutes`. **Agent-hours** add up each subagent's first-to-last
  span, so parallel agents count in full.
- **PRs** are the unique URLs in the `pr-link` entries Claude Code records. That includes PRs the
  conversation only viewed or reviewed, not only the ones it opened.
- **Usage-limit outages** group API errors that name a rate limit, quota or usage limit, with gaps
  of at most `--outage-gap-minutes`. Other API errors are only counted. Outage time is still
  part of the elapsed and active hours.

`scripts/test_session_cost.py` covers these rules: `uvx pytest <this skill's folder>/scripts`.
