---
name: release
description: Merge work and promote it through a repo's branch chain (develop → staging → sandbox → production), deploying and verifying each environment. Use when the user asks to "merge and release", "release everything", "promote to staging/production", "merge to develop to staging to production", or approves a release while AFK.
argument-hint: optional - target environment and repos, e.g. "staging", "production <repo>"
---

# Release

Take finished work from a PR to a verified, live environment. The flow is the same in every
repo; the specifics (chain, CI commands, deploy and verify commands, gated steps) come from
the repo's `## Release` section. Its format is in [RELEASE-SECTION.md](RELEASE-SECTION.md).

Arguments: $ARGUMENTS. With no target, stop at the last environment before production.
Repos default to the current one. "Everything" means every repo with
commits waiting on a chain hop; it promotes work already merged into `develop`, including
other sessions' merged work. It does not merge other sessions' open PRs.

## 0. Load the plan

For each repo, read its `## Release` section. If it is missing, draft one as
RELEASE-SECTION.md describes. Until the user agrees it, release nothing in that repo.

Show one short plan, in the cross-repo order the sections give, then carry on:

- the PRs that will merge: the ones this session opened or the user named, never drafts
- the commits waiting at each hop
  (`git fetch -q --prune origin && git log --oneline --first-parent origin/<to>..origin/<from>`)
- each environment that will deploy, and the gated steps

**Approval.** If you started this skill yourself, and the user did not type `/release` or
clearly ask to release, show the plan and wait for the user's go before you merge or
deploy anything. Otherwise the request is the go for every environment up to the target it
names. Production, and every step the section marks as needing the user's go, runs only
when the request or a message in this conversation names it: "/release production",
"release everything to production", "I'm AFK, ship it to production once review is clean".
A general "don't wait for me" without production in it stops at the last environment
before production. Ask once for every gated step together, and run the rest meanwhile.

## 1. Bring each branch up to date

Other agents merge in parallel. Before review and again right before merge: `git fetch -q
origin`, merge `origin/<base>` into the feature branch (merge, never rebase a pushed
branch), and rerun the local CI if anything came in. A feature PR targets `develop`; fix a
wrong base with `gh pr edit <n> --base develop`.

## 2. Gate the merge

- **Local CI** from the section, run in the branch's worktree. Show the result.
  "no checks reported" on GitHub is not a pass.
- **Skeptical review.** Dispatch the `code-reviewer` agent on the PR's diff. Fix blockers
  and should-fix findings and have the fixes reviewed again; relay suggestions to the user
  and do not act on them, whatever up-front approval was given. Merge only on a "ship"
  verdict.
- `gh pr merge <n> <merge style> --match-head-commit <reviewed sha>`, without
  `--delete-branch`. The section's merge style applies to feature PRs only. Afterwards
  delete the remote feature branch only if this session created it; leave the rest to
  `/cleanup`.

## 3. Promote hop by hop

Before the first promotion merge in a repo, check `gh api repos/{owner}/{repo} --jq
.delete_branch_on_merge`. If it is true, a merged promotion PR can delete its head branch
(`staging`, `sandbox`). Check each chain branch is protected
(`gh api repos/{owner}/{repo}/branches/<b>/protection`); if any is not, ask before merging.

For each hop up to the target:

1. `git fetch -q origin`, since the previous hop just moved a branch. Show what ships:
   `git log --oneline --first-parent origin/<to>..origin/<from>`. Nothing listed means
   nothing to promote; skip the hop.
2. Reuse an open promotion PR if one exists (`gh pr list --head <from> --base <to> --state
   open`); otherwise
   `gh pr create --base <to> --head <from> --title "release: <summary>" --body "Promotes #<n>, #<m>"`.
3. Merge with `gh pr merge <n> --merge --match-head-commit <sha>`, where `<sha>` is the full
   `git rev-parse origin/<from>` from step 1, or the head verified on the previous
   environment. Promotion PRs are always `--merge`, never squash, so the next hop's
   `git log` comparison stays meaningful.
   Then `git ls-remote --exit-code origin <from>`. If the chain branch was deleted, stop and
   tell the user.
4. Deploy, if this hop deploys by command: from a clean checkout or worktree of `<to>` at
   `origin/<to>`, run the section's deploy command. If the section says the merge deploys
   automatically, follow its "what's deployed" signal until the new commit is live.
5. Verify with the section's live probes, and record the verified SHA. A hop is done only
   when its probes pass.

**Staging before production.** Production is promoted only with the SHA verified on
staging in this run, unless the user explicitly waives the staging check.

## 4. When something blocks

Stop that repo, keep the others going, and say exactly what is needed. Never route around
a gate.

- **Expired auth** (`aws login`, `wrangler login`, npm `ENEEDAUTH`, `gh auth`): name the
  login command for the user to run.
- **The permission classifier blocks a production merge, deploy or data write:** give the
  exact command for the user to run, then verify after it.
- **Merge conflict, the base moved, or `--match-head-commit` refused:** go back to step 1.
- **A probe fails after deploy:** report the failing output and stop promoting that repo.
  Roll back only on the user's word.

## 5. Report

One table, one row per repo and environment:

| Repo | Env | PRs | Deployed SHA | Verified |
|---|---|---|---|---|

Follow it with anything blocked and the command that unblocks it, then offer `/cleanup`
for the worktrees this release used.
