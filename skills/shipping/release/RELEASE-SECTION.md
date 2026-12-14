# The `## Release` section

`/release`, `/release-status` and `/cleanup` read one section in each repo instead of
guessing. It holds everything that differs between repos. It lives in the repo's
`CLAUDE.md` or `AGENTS.md`, or in `CLAUDE.local.md` when the repo is a client's and the
section should not be committed there.

When a repo has none, draft it from what the repo already documents (`docs/release.md`, a
`RUNBOOK`, the README's deployment notes, `package.json` scripts, deploy scripts, CI
workflows). Show the user the draft and ask where it goes: for the user's own repos, a normal PR
to `CLAUDE.md`; for a client repo, `CLAUDE.local.md` unless the user says to commit it. Never
invent a deploy command that no file in the repo shows.

```markdown
## Release

- **Chain:** develop → staging → production. Every hop is a PR; nothing is pushed directly.
- **Feature PR merge style:** `--merge` (or `--squash`). Promotion PRs are always `--merge`.
- **Local CI** (run before every merge; GitHub Actions is off):
  `npm ci && npm run check`
- **Deploy:**
  - staging: from a clean `staging` checkout, `npm run release -- staging`
  - production: from a clean `production` checkout, `npm run release -- production`
  - (or "merging into develop deploys staging through Cloud Build in ~20 min")
- **Verify live:**
  - staging: `curl -fsS https://staging.example.com/health`
  - production: `curl -fsS https://example.com/health`
- **What's deployed:** how to tell which commit is live, such as a version endpoint,
  `wrangler deployments list`, an asset hash, or `gh run list --branch sandbox` when Actions
  does the deploy.
- **Needs the user's go:** production deploy, store uploads, `npm publish`.
- **Order with other repos:** ship `<server repo>` before this one unless a protocol change
  says otherwise.
- **Protected branches:** develop, staging, production. Never deleted.
- **Worktrees:** `.worktrees/`.
- **After release:** seed or migration steps, if any.
```

Keep it to the facts that differ per repo. The flow itself lives in the skills.
