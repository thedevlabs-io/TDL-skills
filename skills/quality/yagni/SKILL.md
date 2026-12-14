---
name: yagni
description: Strip speculative code out of a change - features, abstractions, and options nobody asked for. Use when a diff looks over-engineered, before finishing build work, or when the user mentions YAGNI, over-engineering, or scope creep.
argument-hint: files, diff, or feature to hold to YAGNI
---

Apply YAGNI - "You Aren't Gonna Need It" - to the work below.

Target: $ARGUMENTS (default: the current working diff, `git diff HEAD`)

Core rule: code earns its place by a requirement that exists **today**. A guess about next
quarter is not a requirement. Every speculative line is a line that has to be read,
maintained, and debugged before it is ever used, and most of them are never used.

## What to flag

Report each one as `path:line - what it is - what to do instead`.

1. **Features nobody asked for.** Anything outside the stated request.
2. **Abstractions with one caller.** An interface, base class, factory, or strategy with a
   single implementation. Inline it; extract when the second caller actually arrives.
3. **Options and configuration.** Parameters, flags, and env vars with one call site
   passing one value. Hardcode the value.
4. **Premature optimization.** Caches, pools, indexes, and batching added without a
   measurement. Ask for the number; no number means remove it.
5. **Guards for impossible states.** Branches for input the type system or caller already
   rules out.
6. **Dead scaffolding.** Unused exports, commented-out code, `TODO: future` hooks, feature
   flags nobody has flipped.
7. **Generality in tests.** Fixture frameworks and helpers used once.

## Where the rule stops

Say so explicitly rather than deleting quietly:

- **Auth, payments, permissions, data deletion, and anything regulated.** The "impossible"
  state is next year's incident. Validate the input, keep the guard.
- **A defect that already exists.** YAGNI blocks speculative additions; it never justifies
  leaving a real bug unfixed. If you catch yourself saying "YAGNI" about a bug, stop.
- **An external contract** - a published API, a wire format, a migration - where the extra
  parameter is already someone else's dependency.
- **Something I explicitly asked for.** Argue the case once, then do what I said.

## Output

A list, most costly first, and one line per item on what removing it costs. Do not edit
until I pick. If the answer is "nothing to cut", say that in one sentence - a clean diff is
the expected outcome most days, not a failure to find something.
