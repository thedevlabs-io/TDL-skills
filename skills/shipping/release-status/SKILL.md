---
name: release-status
description: Read-only board of what is merged, waiting and live in each environment across repos. Use when the user asks "is it released?", "everything live?", "is it on staging/sandbox/production?", "anything waiting to release?", or for release status across sessions and repos.
argument-hint: optional - repos to check, or "everything" (defaults to the current repo)
---

# Release status

Answer "is it released?" from fresh evidence. Change nothing: no merges, deploys, pushes or
deletions.

Repos: $ARGUMENTS. "Everything" means every git repo in the current workspace: the
current repo, or, when the working directory is a folder of several repos, each repo
directly inside it. Run repos in parallel subagents when there are more than two.

## Per repo

Read its `## Release` section (format in `../release/RELEASE-SECTION.md`) for the chain and
the "what's deployed" signal. Then:

1. `git fetch -q --prune origin`. Local branches are often stale, so compare `origin/*`
   only.
2. Waiting at each hop of the chain:
   `git log --oneline --first-parent origin/<to>..origin/<from>`.
3. Open PRs: `gh pr list --state open --json number,title,baseRefName,headRefName,isDraft`.
   Flag a feature PR whose base is not `develop`.
4. Merged but not deployed: compare what the section's "what's deployed" signal reports
   against the head of each deploy branch. When there is no reliable signal, say so rather
   than guessing from timestamps.
5. Work in flight: `git worktree list`, plus open PRs from other sessions.

## Report

Lead with a one-line answer ("Everything in develop is live on production" or "3 commits
are on staging but not production in <repo>"). Then one table:

| Repo | develop → staging | staging → production | Live matches branch? | Open PRs |
|---|---|---|---|---|

Use the repo's own chain for the columns, adding sandbox where the chain has it. End with
the single next step if anything is waiting, for example "`/release production <repo>`".
