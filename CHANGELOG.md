# Changelog

Changes to published skills in `skills/`. Experimental skills change without an entry until
they are promoted. Dates are DD/MM/YYYY.

## Unreleased

- `./install.sh --apply` replaces links that lead nowhere, so it repairs an install whose clone
  has moved. Before, it left them alone as your own links.
- `unslop` no longer keeps an em dash "where nothing else works". `global/CLAUDE.md` allows none,
  so the two agree now.
- `review`, `ketchup`, `reframe` and `sharpen` also start when a request matches their
  description, not only when typed. Their descriptions now name the phrases that trigger
  them. `build`, `correct` and `automate-me` stay slash only, and their
  descriptions say so for harnesses that ignore `disable-model-invocation`.
- `release`, `publish` and `mobile-release` show the plan and wait for your go before they
  merge, tag or deploy anything when the agent started them without your ask.
- `profile-me` asks your name and your agent's name first, writes `~/.agents/user.md` and
  `~/.agents/SOUL.md`, and wires both into the global instructions of Claude Code, Codex CLI,
  Gemini CLI, Copilot CLI, opencode and labd without overwriting what is there. It no longer
  needs Claude Code. After you edit either file, `wire-profile.sh --apply` in the skill's
  `scripts/` folder refreshes the copies and leaves your skill links alone.
- `cleanup` counts a rebased or squash-merged commit as merged only when `git cherry` marks
  it `-` or a merged PR's head contains it; a matching subject is only a hint. It may remove a
  worktree whose only changes are generated files, with `git worktree remove --force`. It
  keeps files that kept scripts read, and passes lists to zsh as arrays.
- `client-update`, `sync` and `tune-up` were removed, with the experimental `promo-reel`,
  `retention-reel`, `explainer-reel` and `social-cards`. Re-run `./install.sh --apply` with the
  same flags to drop their links. `./install.sh --personal` now installs skills from your own
  `personal/<group>/<name>/` folder.

## 02/12/2026

- First public layout: published skills grouped under `skills/`, work in progress under
  `experimental/`, one installer for Claude Code and the `~/.agents/skills` harnesses, and a
  Claude Code plugin marketplace.
- `tdd` and `unslop` replaced by shorter rewrites.
- `catch-up` replaced by `ketchup`, which is now slash only.
- `commit` and `pr` replaced by `ship-pr`.
