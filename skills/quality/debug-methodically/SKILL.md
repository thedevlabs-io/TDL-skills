---
name: debug-methodically
description: Use when investigating a bug, test failure, crash, or unexpected behavior. Enforces a feedback-loop-first, hypothesis-driven debugging loop instead of guess-and-check patching. Triggers on "why is this failing", "debug", "this is broken", stack traces, or flaky tests.
---

# Debug Methodically

Guess-and-check debugging wastes time and introduces new bugs. Follow this loop.

> Use this loop yourself in the main session. To debug in isolation (keep the main context
> clean, or investigate in parallel), delegate to the **`debugger`** subagent instead - it
> follows the same method in its own context window.

## 1. Build a feedback loop first
Before reading code for a theory, get **one command** that goes red on *this* bug: it hits
the real code path and checks the exact symptom reported, not just "doesn't crash". In
rough order of preference:

1. A failing test at whatever level reaches the bug.
2. A `curl` or HTTP script against the running dev server.
3. A CLI run on a fixture, diffed against known-good output.
4. A Playwright script that drives the UI and checks the DOM, console or network.
5. A captured request, payload or event replayed through the code path.
6. A `git bisect run` script when it worked at some known earlier commit.
7. Old version against new, or config A against config B, with the outputs diffed.

Then tighten it: seconds not minutes, same verdict every run (pin time, seed randomness,
cut the network). A flaky bug needs a higher repro rate, not a perfect one: loop the trigger
and add load until it fails often enough to work with.

Show the command and its red output with every secret replaced by `<REDACTED>`. If no loop
is possible, say so, list what you tried, and ask for access to the environment that shows
it, a captured artefact (HAR, logs, recording), or permission for temporary logging.

## 2. Read the actual error, then minimise
Read the full stack trace or log top to bottom and find the precise failing line and real
message. The answer is often already stated.

Then shrink the repro: cut inputs, config, data and steps one at a time, re-running the
loop after each cut, until removing anything more makes it go green. Fewer moving parts
means fewer suspects, and the minimal repro becomes the regression test.

## 3. Form ranked hypotheses
Write 3 to 5 before testing any, most likely first; a single hypothesis anchors on the first
plausible idea. Each one is falsifiable and names its prediction: "if the date is parsed as
UTC but compared to local time, a timestamp before 05:30 IST will fail and one after will
pass". Show me the list before testing. I may know one is already ruled out, but don't wait
on me if I'm away.

## 4. Test the hypotheses cheaply
Confirm before fixing, one variable at a time, each probe tied to one prediction. Prefer a
debugger or REPL to logs. When you do add logs, tag every line with one unique prefix such as
`[DEBUG-a4f2]` so cleanup is a single grep. For a slowdown, measure a baseline first
(timing harness, profiler, query plan) and bisect against it; logs rarely find perf bugs. If
the evidence contradicts a hypothesis, drop it and test the next. Do not fix on an
unconfirmed guess.

## 5. Write a failing test
Encode the bug as a test that fails for the right reason. This proves you understand it and
prevents regression. If the step 1 loop is already a test at the right level, it is this
test.

If the only place a test fits is too shallow to reproduce how the bug really happens, don't
write one that gives false confidence. Say that no proper test point exists; that is itself
a finding about the design.

## 6. Fix minimally - at the source
Make the smallest change that makes the test pass. Fix where the bad value *originates*,
not where the error surfaces: when the failure is deep in a call chain, trace the data
backward (what called this with the bad value? what produced it?) until you reach the
origin, and fix there. Do not rewrite the surrounding code, do not fix unrelated things
you noticed.

## 7. Verify and clean up
Run the new test (green) and the full suite (still green, output pristine). Re-run the
step 1 loop against the original, un-minimised case. Grep for your `[DEBUG-` prefix and
remove every hit, delete throwaway harnesses, and put the hypothesis that proved right in
the commit or PR message so the next person learns from it.

## When fixes keep failing
Two failed attempts at the same fix means the diagnosis is wrong - go back to step 3 with
the new evidence. Three or more failed *different* fixes, each revealing a new problem
somewhere else, means the problem is architectural, not local: stop patching and raise it
with me before attempting fix #4.

If investigation genuinely finds no root cause (truly environmental, timing, external):
say so explicitly, document what you ruled out, handle it appropriately (retry, timeout,
better error), and add logging so the next occurrence is diagnosable. But most "no root
cause" is incomplete investigation - be honest about which one this is.

## Anti-patterns to avoid
- Changing multiple things at once so you can't tell what fixed it.
- Adding `try/catch` that swallows the error instead of understanding it.
- Loosening a test to make it pass.
- "It works now" without knowing *why* it was broken.
- Skipping the loop because it's urgent - under pressure, systematic is *faster* than
  guess-and-check thrashing.
