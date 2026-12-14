---
name: local-ci
description: Run one job of a repo's GitHub Actions CI locally on the base branch merged with one or more reviewed PR heads, and merge those PRs only when every step passes. Use when GitHub Actions cannot start (billing, quota, an outage) or is too slow for a batch of approved PRs, or when the user says "run CI locally", "merge these once local CI passes" or "test the batch together".
argument-hint: owner/repo and PR numbers in merge order, e.g. "acme/api 41 42", plus "merge" to merge on success
---

# Local CI

Arguments: $ARGUMENTS

`scripts/local-ci.sh` next to this file does the work. Run it with `sh`, not zsh:

```sh
sh <this skill's folder>/scripts/local-ci.sh [--merge] <owner/repo> <work-folder> <pr>:<sha> ...
```

It clones the repo with `gh`, checks out the PRs' base branch, merges each PR head in the order
given, and runs every single-line `run:` step of one job in `.github/workflows/ci.yml` with
`CI=1`. With `--merge`, and only after every step passed, it merges each PR with
`gh pr merge --merge --match-head-commit <sha>`. It stops before the next merge if the base
branch moved after the test, because the tested tree is then out of date.

**Use it only on reviewed PRs.** It runs the PRs' code on this machine as the user, with the
user's gh token in reach: the steps get it as `NODE_AUTH_TOKEN` when `LOCAL_CI_NPMRC` is set,
and any step can run `gh auth token`. Code that nobody reviewed can read or send that token.

## Steps

1. **Check that the PRs may merge.** Each one is open, approved or reviewed as the repo
   requires, and targets the same base branch. A red GitHub check is not a reason to use this
   skill; fix the failure instead.
2. **Pin the heads.** Read each head with `gh pr view <n> -R <owner/repo> --json headRefOid`
   and pass it as `<pr>:<sha>`. The script refuses a PR whose head moved, so commits nobody
   reviewed never merge.
3. **Choose the work folder** inside the session's own scratch folder, never `/tmp`. Each run
   makes a new clone and log there.
4. **Private packages.** If `npm ci` needs GitHub Packages, write an npmrc file that refers to
   the token and never holds it:

   ```
   //npm.pkg.github.com/:_authToken=${NODE_AUTH_TOKEN}
   @<scope>:registry=https://npm.pkg.github.com
   ```

   Set `LOCAL_CI_NPMRC=<that file>`. The script refuses a file with a literal token. It reads
   the token from `gh auth token`, which needs the `read:packages` scope
   (`gh auth refresh -s read:packages`), and passes it to the steps only. Do not print it.
5. **Pick the job.** When the workflow has more than one job, set `LOCAL_CI_JOB=<job>` to the
   test job. Without it the script stops and lists the jobs. It never runs a job with `if:` or
   `needs:`, so a deploy job cannot run from here.
6. **Run.** Add `--merge` only when the user asked to merge these PRs. Without it the script
   only tests. Set `LOCAL_CI_WORKFLOW` for a workflow file other than `ci.yml`.
7. **Report** pass or fail, the log path, and for each merged PR its merge commit. On a failure,
   quote the failing step and the lines around the error from the log. Say whether the base
   branch alone fails too: check out `origin/<base>` in the clone and run the failing step.
   Remove the clone with the `cleanup` skill when the user no longer needs it.

## Limits

The script stops and names the line when the job it runs, or the workflow around it, has
something it cannot reproduce:

- an `on:` without `pull_request`, because GitHub never runs that workflow on a PR, and a
  push-only workflow is often a deploy
- more than one job and no `LOCAL_CI_JOB`
- a step in flow style, such as `- { run: ... }` or `steps: [ ... ]`
- `if:` or `needs:`, because it cannot tell whether GitHub would run the job or step
- a multi-line `run: |` or `run: >` step
- `services:`, `matrix:`, `container:` or `working-directory:`
- a `shell:` other than `bash` or `sh`
- a `${{ ... }}` expression inside a `run:` step or an `env:` value, such as a secret

It reports but does not apply these. Check them by hand when they matter:

- `uses:` steps are skipped. The local toolchain (Node, pnpm, Python versions) must match what
  the setup actions would install.
- `env:` blocks without expressions are not applied.
- The other jobs in the workflow do not run.
- The steps run on this machine's OS and time zone. GitHub's hosted runners use Ubuntu and UTC.

`gh pr merge` still applies branch protection. If the base branch requires status checks that
cannot run, the merge is refused. Ask the user how to proceed. Never add `--admin` on your own.
