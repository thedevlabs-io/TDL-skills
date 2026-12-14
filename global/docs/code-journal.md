# Comments and the code journal

Two halves of one rule: **code files carry code**, and the reasoning that used to live in
comment blocks lives in one per-project journal instead. Comments are for the handful of
things a reader cannot recover from the code; everything else - what changed, why, what it
broke, what we tried - goes in `docs/JOURNAL.md`.

## Comments - the allow-list

Write a comment only when one of these is true:

- **Non-obvious why.** The code is clear; the *reason* isn't. `// bcrypt cost 12 - 10 is
  under our threat model's floor`.
- **Deliberate deviation.** You didn't take the obvious approach, and the next reader will
  "fix" it back. Say what breaks if they do.
- **External constraint.** Upstream bug, API quirk, spec requirement. Include a link or
  issue ID - an unattributed workaround is undeletable forever.
- **Invariant with teeth.** Ordering, locking, units, mutation, "callers must hold X".
  Something whose violation is silent.
- **Public API surface** where the ecosystem expects it: docstrings / JSDoc on exported
  functions, in the language's idiom, one line unless a param genuinely needs explaining.

## Comments - never

- Restating the code (`// increment i`, `// set the user`), or naming what a well-named
  function already names.
- Section banners, ASCII dividers, `// ---- helpers ----`.
- History: `// added 2026-07`, `// changed by Claude`, `// was: oldValue`, `// v2`,
  `// improved`. That is what the journal is for.
- Commented-out code. Delete it; git has it.
- Bare `TODO`/`FIXME` with no owner and no issue link.
- A comment explaining code that should just be rewritten to be clearer.

**Style:** one line, directly above the code, present tense, says *why*. If it needs a
paragraph, it needs a journal entry with a `#decision` tag and a one-line pointer in the
code. When editing existing code, don't strip comments that still hold - the rule governs
what you *add*.

## `docs/JOURNAL.md`

One file per repo, created on the first change if absent (`docs/` missing → put it at the
repo root). Written for a model to grep, not for a human to browse: no prose paragraphs, no
narrative, no restating the diff.

```markdown
# Journal

## Knowledge
Durable, non-obvious facts. Keyed by path. Edit in place when they change; delete when false.

- `src/auth/session.ts` - refresh tokens are single-use; reuse revokes the family. Rotation
  is why sessions die on a replayed request.
- `infra/queue.tf` - visibility timeout must exceed the worker's p99, or jobs double-run.

## Log
Newest first. Append only - correct a wrong entry with a new one, never rewrite history.

## 2026-07-29
- `src/auth/session.ts` - refresh now uses a monotonic clock; wall-clock skew was expiring
  valid tokens. `#fix`
- `docs/ARCHITECTURE.md` - chose Postgres advisory locks over Redis; one less dependency,
  costs us cross-region locking. `#decision`
```

**Entry grammar** - one line, two if the why doesn't fit:

```
- `<path or path:symbol>` - <what changed>; <why>. `#tag`
```

Tags, one per entry: `#feat` `#fix` `#refactor` `#perf` `#security` `#test` `#chore`
`#breaking` `#decision` `#revert`.

### Rules

- **Update it in the same turn as the change**, before reporting done. A change without a
  journal line isn't finished. One entry per logical change, not per file touched.
- **Only what the diff can't say.** Skip renames, formatting, mechanical edits. If the entry
  would read like `git log --stat`, don't write it.
- **Anything durable gets promoted** to `## Knowledge` instead of buried in the log - that
  section is the replacement for the comments we no longer write, so a future agent reads
  the journal *before* touching an unfamiliar area.
- **`#breaking` and `#decision` entries name the alternative rejected** and what it cost.
- **Never a substitute for commit messages or tests.** Both still happen as normal.
- **Roll it when it grows.** Past ~200 log lines, move whole months to
  `docs/journal/YYYY-MM.md` and leave a one-line pointer. `## Knowledge` never rolls.
- A project's own `CLAUDE.md` wins - if a repo already keeps a `CHANGELOG.md` or ADRs, write
  there instead of adding a second system.

## No gate

There is deliberately no `Stop` hook enforcing this. A blocking gate costs a full extra
model round-trip over the whole context at the end of every turn that touched source, which
is the most expensive thing a config can do, and it only ever checked that *a* line was
added, never that it was a useful one. The convention lives in `CLAUDE.md` instead, applied
by judgement: log the change in the same turn, skip read-only turns and mechanical ones.
