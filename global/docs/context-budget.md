# Context and latency budget

What this config costs per turn, and which levers actually move it. Read this before adding
anything that loads every session or runs on every tool call.

The short version: **judge a config change by whether it adds a round-trip, not by whether it
adds a file.** A 200-line doc is cheap. A hook that blocks the end of a turn is not.

## The two tiers

Think of the always-on set as RAM and everything else as disk. You do not load the disk into
memory at boot.

| Tier | What is in it | Cost |
|---|---|---|
| **Always on** | `CLAUDE.md` and everything it `@`-imports (`SOUL.md`, `user.md`, `MEMORY.md`) | Full text, every request |
| **On demand** | Skill bodies, `docs/` guides, `rules/` files, subagents | ~100 tokens each at idle; body loads only when needed |

Measure the always-on tier any time:

```sh
grep -o '^@[^ ]*' CLAUDE.md
wc -c CLAUDE.md $(grep -o '^@[^ ]*' CLAUDE.md | tr -d '@')
```

Roughly 4 bytes per token. This repo currently sits around 20KB, call it 5k tokens, and
that is the number to defend. `user.md` is about a fifth of it and earns its place: it is the
file that stops every session opening with the same corrections.

## Three things that are commonly believed and wrong

**Splitting a file across `@`-imports does not save context.** Imported files load in full at
launch. `@`-importing four files costs exactly what one concatenated file costs. Imports are
for keeping things editable and separately owned, never for lazy loading. The only way to make
something lazy is to stop importing it.

**A shorter `CLAUDE.md` does not make the model follow rules better.** The only measured
effect is having the file at all; length, order and splitting change nothing. Trim for
latency and cost, not adherence. The study and its scope:
[arXiv 2605.10039](https://arxiv.org/abs/2605.10039).

**Deleting skills is a small win.** A skill costs about 100 tokens at idle, so deleting five
saves roughly 500. A better `description` is worth more, because it is the trigger evaluated
every turn and has to name the *situation*, not the capability. Source:
[Skill authoring patterns](https://generativeprogrammer.com/p/skill-authoring-patterns-from-anthropics).

## What actually costs time

In rough order of how much they hurt, with measured numbers from this repo:

1. **A blocking `Stop` hook.** Forces a whole extra inference over the entire context at the
   end of every turn it fires on. One user request becomes two or three. This is the single
   most expensive thing a config can do, and it is why there are none here.
2. **A hook doing full-project work.** A test suite in a `Stop` gate cost 4.0s per turn here,
   including on read-only turns. The reference profiler's worst published case is a
   `test-project` hook at 14,109ms. Operate on the changed file, never the whole project.
3. **A long-context model pin.** `opus[1m]` and friends are slower per request. Pin one only
   when the window is genuinely needed.
4. **Instructions that mandate a question.** A rule like "always ask whether to write tests
   first" buys a guaranteed round-trip on every task. Prefer a stated default the user can
   veto.
5. **The always-on tier.** Real, but linear and modest. 4KB is about 1k tokens.
6. **PreToolUse and PostToolUse hooks.** Measured at ~30ms each here. Effectively free.
7. **The status line.** ~90ms, re-rendered often. Free unless it shells out to something slow.

Those two are the reference numbers; `make latency` re-measures them. Other files point here
rather than carrying their own copy.

Note the shape: the top four are about *turns and requests*, the bottom three about *tokens
and milliseconds*. Attention usually goes to the bottom half, where the wins are smallest.

## Budgets

This table mirrors the values in `tests/hook-latency.sh`, which is what enforces them. Change
them there first.

| Hook event | Budget |
|---|---|
| PreToolUse | 2,000ms |
| PostToolUse | 2,000ms |
| UserPromptSubmit | 2,000ms, and under 9,000 chars of output (10,000 is a hard truncation limit) |
| Stop / SubagentStop | 5,000ms, but see below |
| Status line | 500ms |

Anything over 5,000ms is critical regardless of event.

**`Stop` hooks fail the check by their existence**, not their timing. If one genuinely earns a
round-trip per turn, set `ALLOW_STOP_HOOKS=1` and write down why. If you must have one, guard
it with `stop_hook_active` or it will loop.

## Adding something new

- Enforcing a rule? Prefer `PostToolUse` on the changed file over a `Stop` gate. If nothing
  can check it cheaply, make it an instruction in `CLAUDE.md` and accept ~68% compliance
  rather than paying a round-trip for 100%.
- Adding guidance? Default to a `docs/` file referenced in backticks. Promote it to an
  `@`-import only if it must govern output the model produces without being asked, and say in
  `CLAUDE.md` what the trade cost.
- Adding a workflow? Make it a skill. Spend the effort on the `description`.
- Adding anything at all? Run `./tests/hook-latency.sh` and check the always-on number before
  and after.
