# Claude Code config

An opinionated `~/.claude` setup. `./install.sh --apply --config` installs it. Read this before
you do.

| Path | Installed to | What it does |
|---|---|---|
| `global/CLAUDE.md` | `~/.claude/CLAUDE.md` | Working standards: how to collaborate, verify, write code and comments, test and use git. Imports `SOUL.md`, `user.md` and `MEMORY.md` |
| `global/settings.json` | merged into `~/.claude/settings.json` | Permission allow and deny lists, `defaultMode: auto`, hook wiring and the status line |
| `global/statusline-command.sh` | `~/.claude/statusline-command.sh` | Directory, branch, model, context bar and dirty files. Needs `jq` |
| `global/docs/` | `~/.claude/docs` | TypeScript and Python guides and context-budget notes, read on demand |
| `agents/` | `~/.claude/agents` | `implementer`, `code-reviewer`, `debugger`, `tech-researcher` |
| `hooks/` | `~/.claude/hooks` | Safety and format hooks. See [`hooks/README.md`](../hooks/README.md) |
| `rules/` | `~/.claude/rules` | Load the TypeScript or Python guide when you touch those files |
| `profile/MEMORY.md` | copied once to `~/.claude` | A template. An existing `MEMORY.md` is never overwritten |

Everything except `settings.json` and `MEMORY.md` is a symlink, so `git pull` updates it in
place.

## How `settings.json` merges

Each top-level key the repo sets replaces yours whole: `permissions`, `effortLevel` (`medium`),
`hooks` and `statusLine`. Keys the repo does not set, such as `model`, are kept. When you
already have a `settings.json`, the installer first backs it up to
`settings.json.pre-install.<timestamp>`. If you have your own
permissions or hooks, copy what you need back from that backup. `./install.sh --uninstall`
does not touch `settings.json`, so restore the backup to undo the merge.

## Checks

`make check` runs the skill validator, a macOS and Linux portability suite, the onboarding
tests and the hook latency budget. [`docs/context-budget.md`](docs/context-budget.md) explains
what the config costs per turn.
