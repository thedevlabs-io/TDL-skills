---
name: ship-pr
description: Commit the current work, push the branch and open a pull request, then report the URL. Use when the user says "ship it", "commit and push", "raise a PR" or "push and give me the link".
---

# Ship PR

Free text after the command is a hint. Read it for:

- a branch name or ticket id, for example `SNGW-8629`
- a base branch, for example `to develop`
- `no-pr`: stop after the push
- `amend`: fold the changes into the last commit and force push

## Steps

1. **Read the state.** Run `git status --short`, `git diff --stat`, `git log --oneline -5` and `git branch --show-current`. If there are no changes, say so and stop.
2. **Branch.** If the current branch is the default branch (`main`, `master`, `develop`), create a new branch. Copy the naming convention from `git branch -a --sort=-committerdate | head -20`. Ask for a ticket id only if the hint has none and the convention requires one.
3. **Check the diff.** Look for secrets, debug leftovers (`console.log`, `print(`, `debugger`, `pdb`) and files that do not belong in the change. If you find a secret, stop and report it. Report debug leftovers and do not remove them without approval.
4. **Stage.** If files are already staged, commit only those. If not, stage files by name. Never use `git add -A` or `git add .`.
5. **Commit.** Copy the message style from `git log`. Write a subject line, and add a body only when the reason for the change is not obvious. Add no attribution, emoji or "Generated with" footer.
6. **Push.** Run `git push -u origin <branch>`. For `amend`, use `git push --force-with-lease`. Never force push the default branch.
7. **Pull request.** Skip this step for `no-pr`. If the branch already has an open PR, get its URL with `gh pr view --json url` and do not create a second one. If not, run `gh pr create` against the base branch from the hint, or the repo default from `gh repo view --json defaultBranchRef`. Put the ticket id in the title. Write a short body that says what changed and why.
8. **Report.** Print this block:

   ```
   branch:  <name>
   commit:  <short sha> <subject>
   PR:      <url>
   ```

   Add one line for each item you skipped or flagged. Do not add a summary or next steps.

## Rules

- Do not run tests, builds or the dev server unless the user asks.
- Do not change files outside the current diff.
- If a command fails, print the exact error and stop. Do not try variations.
