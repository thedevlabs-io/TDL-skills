---
name: handoff
description: Write the current session down as a handoff doc a fresh session can pick up. Use when the user says "write this down so I can come back", "hand off", "continue in a new session" or "this context is getting long", or asks to resume work from an earlier session or a `claude --resume` ID.
argument-hint: optional - what the next session will focus on, "resume", or a session ID
---

Write a handoff document so a fresh session, with none of this context, can carry on.

Argument: $ARGUMENTS. If it is `resume`, a handoff file path or a session ID, skip to
Resume at the end. Otherwise it is the next session's focus; shape the document around it.

## Where it goes

`~/.claude/handoffs/<repo-or-folder>-<YYYYMMDD-HHMM>.md`, so it survives the session and
stays out of the project's diff. Create the folder if it is missing.

## What goes in it

- **Goal.** What we are trying to get done, in one or two sentences.
- **State.** What is finished, with branch names, PR URLs and commit SHAs. What is in
  flight and exactly where it stopped. Which environments have which change (develop,
  staging, sandbox, production) when deploys are involved.
- **Decisions.** Each choice made this session and its reason, so the next session does
  not reopen it.
- **Next steps.** An ordered list. The first item is concrete enough to start without
  asking anything.
- **Traps.** What was tried and failed, and anything surprising about this repo.
- **Skills and agents to use.** Name the ones the next session should call.

Point to material that already exists (specs, plans, issues, PRs, commits, docs) by path or
URL instead of copying it.

Replace every secret, token and password with `<REDACTED>`. Name the env var or secret
manager entry that holds it instead.

## Finish

Print the file path and a one-line prompt to start the next session with, for example:
`Read ~/.claude/handoffs/portal-app-20261017-2130.md and continue from Next steps.`

## Resume

With no path given, take the newest `~/.claude/handoffs/<this repo or folder>-[0-9]*` file.
Read it, check its State against `git status`, `git log` and the open PRs, report anything
that drifted, then continue from Next steps.

With no handoff file, or a session ID instead (`claude --resume <id>`), rebuild the context
from the session history rather than guessing:

1. Pin the scope and say it back: this repo only, the last 7 days unless told otherwise, or
   just the named session.
2. Find the transcripts. For a session ID, `find ~/.claude/projects -name '<id>.jsonl'`,
   since it may come from a worktree or another folder. Otherwise read
   `~/.claude/projects/<slug>/*.jsonl` for the repo path and for each path in
   `git worktree list --porcelain`, where `<slug>` is the path with every non-alphanumeric
   character turned into `-`. Never widen to a prefix glob; it matches other repos. Newest
   first by modification time, always skipping `$CLAUDE_CODE_SESSION_ID.jsonl`, the
   current session.
3. Mine them in subagents, one per few sessions, since one transcript can run to megabytes.
   Each greps for the topic first and reads only matching regions and the user's plain-text
   messages. Per session it returns: the goal, decisions, open threads, corrections the user
   gave, and artefacts (branches, PRs). The raw transcripts stay with the subagents.
4. Check every branch and PR they name against live `git` and `gh` state.
5. Brief the user: at most five bullets on where things stand, one line per thread tagged
   `[merged #N]`, `[open PR #N]`, `[in flight <branch>]`, `[verified, uncommitted]`,
   `[reverted #N]` or `[planned, not started]`, the problems that kept recurring, and the
   single next move. Continue only when the transcript shows the user already approved that
   next step; otherwise stop at the brief.
