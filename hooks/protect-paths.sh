#!/usr/bin/env bash
set -euo pipefail

input="$(cat)"
file="$(printf '%s' "$input" | { command -v jq >/dev/null 2>&1 && jq -r '.tool_input.file_path // empty' || sed -n 's/.*"file_path"[: ]*"\([^"]*\)".*/\1/p'; })"

[ -z "${file:-}" ] && exit 0

# Deny edits to these patterns; the human should change them by hand.
# Templates carry no secrets and adding a sample key is routine - allow them.
case "$file" in
  *.env.sample|*.env.example|*.env.template|*.env.dist) ;;
  *.env|*.env.*|*/.env|*/.env.*)
    echo "Refusing to edit env/secret file: $file. Ask the human to change it." >&2; exit 2 ;;
  */node_modules/*|*/.venv/*|*/.git/*)
    echo "Refusing to edit generated/vendored path: $file." >&2; exit 2 ;;
  */package-lock.json|*/pnpm-lock.yaml|*/yarn.lock|*/uv.lock|*/poetry.lock)
    echo "Do not hand-edit lockfiles. Use the package manager to change deps." >&2; exit 2 ;;
esac

# dist/ and build/ are build output only at the project root; nested dirs with these
# names (skills/build/, src/dist/) are often real source. Scope to the project root
# when we know it, falling back to the broad match when we don't.
if [ -n "${CLAUDE_PROJECT_DIR:-}" ]; then
  case "$file" in
    "${CLAUDE_PROJECT_DIR%/}"/dist/*|"${CLAUDE_PROJECT_DIR%/}"/build/*)
      echo "Refusing to edit generated/vendored path: $file." >&2; exit 2 ;;
  esac
else
  case "$file" in
    */dist/*|*/build/*)
      echo "Refusing to edit generated/vendored path: $file." >&2; exit 2 ;;
  esac
fi

exit 0
