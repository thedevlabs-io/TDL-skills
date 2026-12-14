---
name: correct
description: Find the mistakes agents keep repeating in this repo and make each fail a check (structure, types, lint, tests) instead of adding another written rule. Use only when the user types /correct or names this skill, never on your own, because it commits checks and opens PRs.
disable-model-invocation: true
argument-hint: optional - one mistake to fix, or nothing to mine history for all of them
---

# Correct

The user keeps correcting agents for the same mistakes. Change the repo so the next agent
cannot make them. Assume every contributor is an agent that sees only the files it opened,
copies the nearest example, and takes the shortest path that compiles. A change that looks
right from one file must be right for the whole repo.

Target: $ARGUMENTS.

## 1. Find the mistake classes

Use a subagent, and have it return quotes and counts, not files. For this repo only:
- The user's typed messages in `~/.claude/projects/<slug>/*.jsonl`, for the repo path and
  each path in `git worktree list --porcelain`, where `<slug>` is the path with every
  non-alphanumeric character turned into `-`. Never widen to a prefix glob; it matches
  other repos. Keep only `type: user` entries whose content is a plain string; tool results
  and injected skill text are not the user's words. Skip `$CLAUDE_CODE_SESSION_ID.jsonl`.
- `git log` for reverts and `fix:` commits, and review feedback:
  `gh api --paginate repos/{owner}/{repo}/pulls/comments` for inline comments and each PR's
  reviews for review bodies.
- `CLAUDE.md`, `AGENTS.md`, `docs/JOURNAL.md`, and comments that explain a workaround.

Group them into classes. A class counts once it has happened twice.

## 2. Propose a level for each class

Pick the highest level that works:

1. **Structure.** One owner for each piece of state and one supported way to do each task.
   Hide internals so the wrong import fails to resolve. Replace hand-synced lists with one
   source. Remove the old way and the dead code an agent would copy.
2. **Types, then a check.** Make the bad state impossible to write. If bad code still
   compiles, add a lint rule or CI script whose error message names the file, function or
   type to use instead. If the pattern is already widespread, fail only on new instances.
3. **Tests.** Replace tests that pass when the behaviour breaks or fail when only
   internals change.
4. **Written rules last**, only for judgement calls no check can catch. Nothing fails when
   an agent skips a written rule.

GitHub Actions may be off, so a "CI" check means one the repo's local CI command runs.

**Stop here** and show the user each class with its evidence and count, the level proposed,
and why a higher level does not work. Wait for a go. A class the user named in the argument
counts as approved for that class only.

## 3. Fix and prove

For each approved class, one commit on a branch, through a normal PR. Show the new check
failing on a real past mistake (check out the old commit or reapply the bad diff) and
passing on the fix. An exception to a check goes on the offending line with a reason, an
expiry date, and the user's approval.

## 4. Keep the rule table

In the repo's `CLAUDE.md`, keep one `## Enforced rules` table: the rule, and what enforces
it (a lint rule name, a test, a type, or "written only"). In a repo the user does not own,
ask before creating or editing a committed `CLAUDE.md`, and offer `CLAUDE.local.md`.
Drop a row once its mistake can no longer happen. A "written only" rule that comes back is
a candidate for the next `/correct` run, not for enforcement inside unrelated work.

## Report

Each class with its evidence, the level chosen and why a higher one did not work, and the
proof that its check fails on the old mistake.
