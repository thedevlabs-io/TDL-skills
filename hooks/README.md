# Hooks

Claude Code runs these scripts on tool calls. `global/settings.json` wires them, and
`./install.sh --apply --config` links this folder to `~/.claude/hooks`. A blocked call shows the agent
the reason, so it can take another route.

| Hook | Runs on | What it does |
|---|---|---|
| `redact-env.sh` | Read | Blocks reads of `.env` files and shows the keys with every value masked. `.env.example` and other templates read normally |
| `protect-paths.sh` | Edit, Write, NotebookEdit | Blocks edits to `.env` files, lockfiles, `node_modules/`, `.venv/`, `.git/` and the project's `dist/` and `build/` |
| `block-no-verify.sh` | Bash | Blocks `git commit --no-verify`, force-pushes to `main`, `master`, `develop`, `staging` and `production` (set `CLAUDE_PROTECTED_BRANCHES`, for example `main\|release`, to change the list), and shell reads of `.env` files. Uses `env-read.awk` |
| `format-after-edit.sh` | after Edit, Write | Formats the file with prettier or biome, `ruff format`, `gofmt` or `rustfmt`, when installed. Never blocks |
| `profile-reminder.sh` | session start | Tells the agent to offer `profile-me` once when you have no profile. Prints nothing otherwise |

`make check` tests the hooks for macOS and Linux portability and checks how long each one takes.
