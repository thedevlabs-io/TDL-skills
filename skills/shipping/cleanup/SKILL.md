---
name: cleanup
description: Remove merged worktrees, merged local and remote branches, and stale build folders, keeping anything unmerged, unpushed or uncommitted. Use when the user asks to clean up worktrees or branches, "delete everything merged", tidy a repo after a release, or free disk space from old builds.
argument-hint: optional - scope, e.g. "worktrees", "branches", "builds", or a repo path (defaults to everything in the current repo)
---

# Cleanup

Delete only what is provably finished. Scope: $ARGUMENTS.

## 1. Inventory

`git fetch -q --prune origin`. Find the default branch with
`gh repo view --json defaultBranchRef -q .defaultBranchRef.name`. Then list, deleting
nothing yet:

- **Worktrees:** `git worktree list --porcelain`. For each, record its branch or detached
  HEAD, whether `git -C <wt> status --short` is empty, and its unpushed commits from
  `git -C <wt> log --oneline HEAD --not --remotes`. That works without an upstream, so a
  never-pushed branch shows its commits instead of looking pushed. Note any ignored files
  that exist only there, such as a `.env`: removing the worktree deletes them.
- **Unpushed is not always unmerged.** After a rebase or squash merge, the old commits stay
  unpushed but their work can be on the default branch. A commit counts as merged only when
  `git cherry origin/<default> <b>` marks it `-`, or when it is a merged PR's `headRefOid` or
  an ancestor of it (`git merge-base --is-ancestor <commit> <headRefOid>`). A squash merge
  shows `+`, so it passes only through its PR. A subject that matches
  `git log --format=%s origin/<default>` or a merged PR title is a hint to show the user,
  never grounds to delete: the same subject can hold a different change.
- **Merged PRs:** `gh pr list --state merged --limit 1000 --json number,headRefName,headRefOid,headRepositoryOwner`,
  keeping only heads owned by this repo's owner.
- **A branch counts as merged** only when its tip (local, or `origin/<b>` for remote) is the
  merged PR's `headRefOid` or an ancestor of it (`git merge-base --is-ancestor <tip>
  <headRefOid>`), or when `git branch --merged origin/<default>` lists it (strip the `* `
  and `+ ` markers). A name match alone is not enough, since names get reused.
- **Build folders** the repo's `## Release` or `## Mobile release` section names as build
  output, such as `builds/`, with `du -sh` for each.

## 2. Never delete

- Chain and default branches: `develop`, `staging`, `sandbox`, `production`, `main`,
  `master`, the default branch, and anything the `## Release` section protects.
- A worktree with uncommitted changes or unmerged commits, or any folder that is a path in
  `git worktree list` or contains one. Remove worktrees only with `git worktree remove`.
  One exception: the only changes are untracked files that a tool writes, such as an
  `AGENTS.md` that `next dev` rewrote or `.claude/agent-memory/`. Show that each one is
  generated, or identical to a tracked copy (`git diff --no-index <tracked> <file>` is
  empty), then remove the worktree with `--force` (see Commands) and name those files in
  the report.
- Files that a kept script reads. Before you trash a scratch or build folder, grep the
  scripts you keep (CI wrappers, release scripts) for paths into it and keep those files.
  A run trashed an `npmrc-github` file that the local CI wrapper needed.
- A branch with an open PR, or one that fails the merged test above.
- An artefact newer than the latest tag for its platform; it may not be uploaded yet.
- Secrets folders and env files (`secrets/`, `.env*`), session scratch folders under
  `/private/tmp`, and anything outside the repo you were not pointed at.

## 3. Delete

Show the list grouped as "deleting" and "keeping (why)". Then:

- **Without asking:** worktrees this conversation created and local branches it created,
  once they pass the merged test and the rules above.
- **Ask once for the whole batch:** merged remote branches, worktrees and local branches
  from other sessions, and build folders. A request that names them ("delete all merged
  remote branches") is the answer. An AFK go for a release does not cover deletions.

Commands:
- worktrees: `git worktree remove <path>`; then `git worktree prune`. Add `--force` in two
  cases only: a clean worktree that refuses because of submodules, and a worktree whose only
  changes are the generated untracked files of the exception above. Git refuses any untracked
  file without `--force`. Run `git -C <path> status --short` just before, and stop if it
  shows anything else.
- local branches: `git branch -d <b>`, or `-D` only when the merged test passed through the
  PR's `headRefOid` or `git cherry` marks every commit of the branch `-`
- remote branches: `git push origin --delete <b>`
- build folders: `trash <path>` on macOS, so a mistake can be undone from the Trash

Pass a list of paths or branches as an array. zsh does not split an unquoted `$list` on
spaces, so `trash $list` gets one path that does not exist. Use
`paths=(a b); trash "${paths[@]}"`, and the same for `du`, `git branch -d` and
`git push origin --delete`.

## 4. Report

What was deleted, what was kept and why, and the disk freed.
