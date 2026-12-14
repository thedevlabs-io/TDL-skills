#!/usr/bin/env bash
set -euo pipefail

# Claude passes the tool-call payload as JSON on stdin.
input="$(cat)"
file="$(printf '%s' "$input" | { command -v jq >/dev/null 2>&1 && jq -r '.tool_input.file_path // empty' || sed -n 's/.*"file_path"[: ]*"\([^"]*\)".*/\1/p'; })"

[ -z "${file:-}" ] && exit 0
[ ! -f "$file" ] && exit 0

run() { command -v "$1" >/dev/null 2>&1 && "$@" >/dev/null 2>&1 || true; }

case "$file" in
  *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs|*.json|*.css|*.md)
    if command -v prettier >/dev/null 2>&1; then run prettier --write "$file"
    elif command -v biome >/dev/null 2>&1; then run biome format --write "$file"; fi ;;
  *.py)
    # `ruff format` only - no `check --fix`, which would change logic (drop imports,
    # rewrite code), surprising for a formatter. Run lint fixes explicitly if you want them.
    if command -v ruff >/dev/null 2>&1; then run ruff format "$file"; fi ;;
  *.go)
    run gofmt -w "$file" ;;
  *.rs)
    run rustfmt "$file" ;;
esac

exit 0
