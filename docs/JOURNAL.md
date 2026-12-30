# Journal

Format and the comment allow-list live in `global/docs/code-journal.md`. Newest entries first.

## Knowledge

- `tests/hook-latency.sh` fails on the *existence* of a `Stop` hook, not its timing. That is
  deliberate and is the one check here that is a policy rather than a measurement: a blocking
  Stop gate costs an extra inference over the whole context per turn, which no timing test can
  see. `ALLOW_STOP_HOOKS=1` is the documented escape hatch.
- `tests/portability.sh` is excluded from its own `$SCAN` list. It holds every forbidden
  pattern (`sed -i`, `mapfile`, ...) as a literal string and matches itself otherwise.
- `install.sh` symlinks content but *merges* `settings.json` in place, because the installed
  file legitimately holds machine-local keys (`model`, `modelSettings`,
  `agentPushNotifEnabled`) that this repo does not and should not define. Repo keys win on
  collision; everything else is preserved. Symlinking it would silently delete them.

- Latency in this config came from turn *count*, not per-hook cost. Per-hook and status-line
  timings are irrelevant (reference numbers in `global/docs/context-budget.md`). The expensive
  items were a long-context model pin and two blocking `Stop` gates. Judge a config change by
  whether it adds a round-trip, not by whether it adds a script.
- `profile/` holds templates, not anyone's real profile. `install.sh --config` copies only
  `MEMORY.md` into `~/.claude`, and only when it is absent. `profile-me` writes `user.md` and
  `SOUL.md` to `~/.agents` (or updates them in `~/.claude`, where older installs put them), so
  they stay machine-local and out of this public repo.
- `skills/setup/profile-me/scripts/wire-profile.sh` - only Claude Code follows an `@` import of
  a home-folder file from its global instructions. Gemini CLI rejects an import from
  `~/.gemini/GEMINI.md` that resolves outside `~/.gemini` (`validateImportPath`). Copilot CLI
  skips `~/` and absolute references. Codex and labd follow no imports. So those harnesses get
  a copy between marker lines, and a profile edit needs `wire-profile.sh --apply` again. Not
  `install.sh --apply --profile`: that run also removes skill links whose tier flag is missing.
- Global instruction files that win over the obvious one: Codex reads `AGENTS.override.md`
  when it has content; labd reads `~/.labd/AGENTS.md` when it has text, else
  `~/.agents/AGENTS.md`; opencode reads `~/.claude/CLAUDE.md` only while
  `~/.config/opencode/AGENTS.md` is missing, so creating that file can hide the user's text.

- `settings.json` - `permissions.defaultMode: "auto"` only takes effect from
  `~/.claude/settings.json` or managed settings. From a project's `.claude/settings.json` or
  `.claude/settings.local.json` it is ignored *and* suppresses the user-level value, so the
  session silently starts in Manual. This repo is installed both ways, so anyone cloning it
  as a project gets Manual mode from this key and should not treat that as a bug.

- `hooks/block-no-verify.sh` inspects the *command string*, so a heredoc or test fixture
  that merely contains `git commit --no`-`verify` is refused as if it were the real thing.
  `tests/portability.sh` assembles those literals from fragments to stay writable.
- `hooks/block-no-verify.sh` checks `.env` reads in two passes. The regex finds a reader and
  a `.env` in one simple command; `hooks/env-read.awk` then exempts the pattern argument of
  grep and rg only. The awk must print `allow`, so a missing file or an awk error blocks.
  Quoted text and heredoc lines are scanned as commands, so prose that mentions `cat .env`
  still blocks. `$(`, a backtick, `<(` or `>(` outside single quotes always blocks, because
  the tokenizer cannot see the file that the substitution names. A reader right after a quote
  (`bash -c "cat .env"`) passes the regex, before and after this change.
- A PreToolUse hook can refuse two ways: exit 2, or a `permissionDecision: deny` payload at
  exit 0. `redact-env.sh` uses the payload when `jq` is present and the exit code only as a
  fallback, so any test of it must accept either.
- `settings.json` - hook and statusline commands walk three candidate roots
  (`$CLAUDE_PROJECT_DIR`, `$CLAUDE_PROJECT_DIR/.claude`, `$HOME/.claude`) and exit 0 when
  none resolve. The hooks run from `~/.claude/hooks` after `install.sh --config` and from a
  project's own `hooks/` when one vendors them; a single hardcoded path breaks one of those.
- `hooks/protect-paths.sh` - without `CLAUDE_PROJECT_DIR` it blocks any path with a `dist/` or
  `build/` folder anywhere above it, including the folder the repo is cloned into. A test that
  expects an allow must set the variable, or it fails only on some machines.
- `global/docs/code-journal.md` is the *format spec*, not the log. The two are kept separate
  because the spec is short and read on demand while the log grows without bound.

## Log
