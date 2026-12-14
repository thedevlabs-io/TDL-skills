#!/usr/bin/env bash
set -euo pipefail

input="$(cat)"

get() { printf '%s' "$input" | { command -v jq >/dev/null 2>&1 && jq -r "$1 // empty" || sed -n "s/.*\"${2}\"[: ]*\"\([^\"]*\)\".*/\1/p"; }; }
file="$(get '.tool_input.file_path' 'file_path')"

[ -z "${file:-}" ] && exit 0

base="$(basename "$file")"

# Allow-list: sample/example templates carry no real secrets - read them normally.
case "$base" in
  .env.sample|.env.example|.env.template|.env.dist|*.env.sample|*.env.example|*.env.template|*.env.dist) exit 0 ;;
esac

# Match .env and any .env.* variant (.env.production, .env.local, service.env, ...).
case "$base" in
  .env|.env.*|*.env) ;;
  *) exit 0 ;;
esac

# Build a redacted view: keep keys, comments, blanks; mask every value.
if [ -f "$file" ]; then
  redacted="$(awk '
    /^[[:space:]]*#/ || /^[[:space:]]*$/ { print; next }
    /=/ {
      eq = index($0, "=")
      key = substr($0, 1, eq)                 # includes the "="
      val = substr($0, eq + 1)
      gsub(/^[[:space:]]*(export[[:space:]]+)?/, "", key)
      if (length(val) > 0) print key "<redacted>"
      else print key
      next
    }
    { print }
  ' "$file")"
  reason="Reading $base is blocked to protect secrets. Here is a value-redacted view (keys only):"$'\n\n'"$redacted"$'\n\n'"If you need a real value, ask the human - do not attempt to read it another way (cat, grep, etc.)."
else
  reason="$file does not exist. (Reads of .env files are redacted by policy regardless.)"
fi

if command -v jq >/dev/null 2>&1; then
  jq -n --arg r "$reason" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
else
  # Fallback: plain deny via exit 2 with the reason on stderr.
  echo "$reason" >&2
  exit 2
fi
exit 0
