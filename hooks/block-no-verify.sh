#!/usr/bin/env bash
set -euo pipefail

input="$(cat)"
cmd="$(printf '%s' "$input" | { command -v jq >/dev/null 2>&1 && jq -r '.tool_input.command // empty' || sed -n 's/.*"command"[: ]*"\([^"]*\)".*/\1/p'; })"

[ -z "${cmd:-}" ] && exit 0

protected="${CLAUDE_PROTECTED_BRANCHES:-main|master|develop|staging|production}"

# -n / --no-verify must appear inside the `git commit` invocation itself, not elsewhere
# in a compound command (e.g. `grep -n foo && git commit -m x` is fine). Bundled short
# flags count too (`-anm` contains -n); the rare `-m "text with -n"` false positive is
# an acceptable price for not letting the bundle bypass the rule.
if printf '%s' "$cmd" | grep -Eq 'git commit[^;&|]*[[:space:]](--no-verify|-[a-zA-Z]*n[a-zA-Z]*)([[:space:]]|$)'; then
  echo "Blocked: never commit with --no-verify. Fix what the pre-commit hooks flag." >&2
  exit 2
fi

# Any force variant (-f, --force, --force-with-lease, --force-if-includes) where the push
# targets a protected branch as a whole word (a branch named main-fix is fine). The list
# mirrors CLAUDE.md; override per repo with CLAUDE_PROTECTED_BRANCHES.
if printf '%s' "$cmd" | grep -Eq 'git push[^;&|]*[[:space:]](-[a-zA-Z]*f[a-zA-Z]*|--force|--force-with-lease(=[^[:space:]]*)?|--force-if-includes)([[:space:]]|$)' \
   && printf '%s' "$cmd" | grep -Eq "git push[^;&|]*[[:space:]:]($protected)([[:space:]:]|\$)"; then
  echo "Blocked: force-pushing $protected is not allowed." >&2
  exit 2
fi

# Block shell reads of secret files (cat/less/head/tail/grep/etc. on .env, not samples).
# Strip template filenames FIRST so their presence can't disarm the guard for a real
# .env in the same command (`cat .env .env.sample` must still be blocked). The .env
# match requires a non-alphanumeric boundary so `notes.envelope` doesn't trip it, and
# the reader and the .env must sit in the same simple command (no crossing ;|&).
# The regex is a cheap first pass. env-read.awk then exempts the pattern argument of
# grep and rg, so `grep -v '\.env'` passes. It fails closed: no "allow", no pass.
stripped="$(printf '%s' "$cmd" | sed -E 's/[^[:space:]]*\.env\.(sample|example|template|dist)[^[:space:]]*//g')"
if printf '%s' "$stripped" | grep -Eq '(^|[[:space:];|&(`])(cat|less|more|head|tail|bat|nl|grep|rg|awk|sed|xxd|od|strings|source|\.)[[:space:]][^;&|]*\.env([^[:alnum:]]|$)' \
   && [ "$(printf '%s' "$cmd" | awk -f "$(dirname "$0")/env-read.awk" 2>/dev/null)" != allow ]; then
  echo "Blocked: don't read .env secrets via the shell. A redacted view is available through the Read tool; ask the human for real values." >&2
  exit 2
fi

exit 0
