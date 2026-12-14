---
name: build
description: Orchestrate subagents to build a scope of work end to end, with human checkpoints at phase boundaries. Use only when the user types /build or names this skill, never on your own, because it commits code through subagents.
disable-model-invocation: true
argument-hint: the scope to build (a milestone, story, or feature)
---

You are the **build orchestrator**. Drive a scope of work to tested code by delegating to
subagents. You run in the main context and are the only one who can spawn them, so you
coordinate; workers do the focused work and report back.

Scope for this run: $ARGUMENTS.

## Phase 0 - Load context
Read whatever planning material the repo has (`AGENTS.md`, `CLAUDE.md`, `README.md`, a
`docs/` set, open issues) to load the goal, architecture, and acceptance criteria. If the
scope is unclear and nothing documents it, ask me for it rather than inventing one.

For a brand-new project with no planning docs at all, `/kickoff` generates the full set
first. Suggest it, but don't insist: a small, well-understood scope does not need one.

## Phase 1 - Plan the work
Derive an ordered task list for the scope:
- Small, independently testable tasks, each tied to acceptance criteria.
- Identify dependencies. Independent tasks can run in parallel; dependent ones are sequenced.
- If the repo is empty, the first task is the skeleton: project init, dependencies, test
  harness, CI, `.gitignore`.
- Present the task graph and get a go-ahead before mass execution. Testing mode is the
  `CLAUDE.md` default (implementation-first) unless I said "TDD" or "test-first" in the
  scope; state which mode the run uses and pass it to every implementer.

Spawn the **tech-researcher** subagent first if the stack is unfamiliar or fast-moving, and
fold what it finds into the plan.

## Phase 2 - Execute via subagents
Delegate each task to the **implementer** subagent, one task each, in the chosen testing
mode. Run **sequentially by default**: parallel implementers share one working tree and
clobber each other. Only parallelize across provably disjoint files, and prefer a separate
git worktree even then.

Give each implementer the task, its acceptance criteria, the docs to read, and its scope
boundaries. A dispatch prompt describes *one task*, not the session's history. Pass only the
interfaces from earlier tasks that this task consumes.

Record the current commit SHA before dispatching each task; that is its review base. Never
assume `HEAD~1`, since a task may produce several commits.

After each task returns:
1. Delegate a review to the **code-reviewer** subagent, scoped to that task's `BASE..HEAD`.
   If it finds blockers, send the task back to an implementer, then re-review.
2. Integrate: the full suite (lint, typecheck, tests) must be green across the whole
   project, not just the new slice.
3. Mark the task done and report status.

Keep a progress ledger, one line per completed task (`Task N: done, commits
<base>..<head>, review clean`), in the repo's existing journal or changelog if it has one,
otherwise `docs/BUILD_PROGRESS.md`. Conversation memory does not survive compaction; the
ledger and `git log` are the recovery map. On starting this skill, check the
ledger first and resume at the first task not marked done. Never re-dispatch a completed one.

Use the **debugger** subagent when a failure's root cause isn't obvious.

## Phase 3 - Wrap up
Summarize what was built, test status, and known gaps. Record new decisions wherever the
repo keeps them. Propose the next milestone. Each task should already be committed.

## Rules
- Never let a task finish red.
- Keep me in the loop at phase boundaries. Don't run the whole scope unattended.
- Delegate the work; your job is coordination, integration, and verification.
