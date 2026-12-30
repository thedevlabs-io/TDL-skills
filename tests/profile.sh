#!/usr/bin/env bash
# Onboarding: install.sh and wire-profile.sh against temporary home folders.
#
# Every case runs with HOME in a fresh folder under $TMPDIR and with PATH cut down to stub
# harness commands plus /usr/bin and /bin, so the result does not depend on what this machine
# has installed. The checks prove that a dry run writes nothing and that the user's own
# instruction files keep every byte they had.
set -u
cd "$(dirname "$0")/.." || exit 1
REPO="$PWD"
unset AGENTS_HOME CLAUDE_HOME CODEX_HOME GEMINI_CLI_HOME COPILOT_HOME LABD_HOME

pass=0; fail=0
ok(){ pass=$((pass+1)); printf '  ok   %s\n' "$1"; }
no(){ fail=$((fail+1)); printf '  FAIL %s\n       %s\n' "$1" "${2:-}"; }
check(){ if eval "$2"; then ok "$1"; else no "$1" "$2"; fi; }

ROOT=$(mktemp -d "${TMPDIR:-/tmp}/tdl-profile.XXXXXX" 2>/dev/null) || { echo 'mktemp failed; refusing to use a shared tmp dir' >&2; exit 1; }
trap 'rm -rf "$ROOT"' EXIT
BIN="$ROOT/bin"; mkdir -p "$BIN"
for cmd in claude codex gemini copilot opencode labd; do
  printf '#!/bin/sh\nexit 0\n' > "$BIN/$cmd"; chmod +x "$BIN/$cmd"
done

START='<!-- tdl-skills profile: start -->'
END='<!-- tdl-skills profile: end -->'
n=0
new_home(){ n=$((n+1)); H="$ROOT/home$n"; mkdir -p "$H"; }
in_home(){ HOME="$H" PATH="$BIN:/usr/bin:/bin" "$@"; }
install(){ in_home ./install.sh "$@" 2>&1; }
wire(){ in_home ./skills/setup/profile-me/scripts/wire-profile.sh "$@" 2>&1; }
reminder(){ in_home ./hooks/profile-reminder.sh </dev/null 2>&1; }
snapshot(){
  (cd "$H" && find . -print | LC_ALL=C sort | while IFS= read -r f; do
    if [ -L "$f" ]; then printf '%s -> %s\n' "$f" "$(readlink "$f")"
    elif [ -f "$f" ]; then printf '%s %s\n' "$f" "$(cksum < "$f")"
    else printf '%s/\n' "$f"; fi
  done)
}
make_profile(){
  mkdir -p "$H/.agents"
  printf '# SOUL - who you are\n\nYou are **Nova**. Address me as **Sam**.\n' > "$H/.agents/SOUL.md"
  printf '# Sam - personal profile\n\n## My rules\n\n1. Tests first.\n' > "$H/.agents/user.md"
}
blocks(){ grep -cxF "$START" "$1" 2>/dev/null || true; }
# kept <original copy> <file>: the file still starts with every byte of the original.
kept(){ size=$(wc -c < "$1" | tr -d ' '); head -c "$size" "$2" | cmp -s - "$1"; }

printf '\n1. Empty home, no profile\n'
new_home; before=$(snapshot)
out=$(install); rc=$?
check "dry run exits 0" '[ $rc = 0 ]'
check "dry run names the next step" 'printf "%s" "$out" | grep -q "profile-me/SKILL.md"'
out=$(install --profile); rc=$?
check "dry run with --profile exits 0 and points at profile-me" '[ $rc = 0 ] && printf "%s" "$out" | grep -q "Next step"'
check "dry runs wrote nothing" '[ "$(snapshot)" = "$before" ]'
out=$(wire); rc=$?
check "wire-profile refuses without a profile" '[ $rc = 1 ] && printf "%s" "$out" | grep -q "Run the profile-me skill"'
out=$(reminder); rc=$?
check "reminder hook speaks and exits 0" '[ $rc = 0 ] && printf "%s" "$out" | grep -q "/profile-me"'

printf '\n2. Empty home with a profile\n'
new_home; make_profile; before=$(snapshot)
out=$(install --profile)
check "dry run plans a file per harness" '[ "$(printf "%s" "$out" | grep -c "would create")" = 6 ]'
check "dry run wrote nothing" '[ "$(snapshot)" = "$before" ]'
install --apply --profile >/dev/null
check "Claude Code imports the profile" 'grep -qxF "@~/.agents/user.md" "$H/.claude/CLAUDE.md" && grep -qxF "@~/.agents/SOUL.md" "$H/.claude/CLAUDE.md"'
for f in .codex/AGENTS.md .gemini/GEMINI.md .copilot/copilot-instructions.md .config/opencode/AGENTS.md .agents/AGENTS.md; do
  check "$f holds a copy of both files" 'grep -q "1. Tests first." "$H/$f" && grep -q "You are \*\*Nova\*\*" "$H/$f" && [ "$(blocks "$H/$f")" = 1 ]'
done
after=$(snapshot); out=$(install --apply --profile)
check "a second apply changes nothing" '[ "$(snapshot)" = "$after" ] && ! printf "%s" "$out" | grep -qE "added|created|updated"'
check "reminder hook is silent" '[ -z "$(reminder)" ]'

printf '\n3. Home with its own CLAUDE.md, AGENTS.md and GEMINI.md\n'
new_home; make_profile
mkdir -p "$H/.claude" "$H/.codex" "$H/.gemini" "$H/.config/opencode"
printf '# Mine\n\nAlways use tabs.\n\n\n' > "$H/.claude/CLAUDE.md"
printf 'Codex: run make test before a commit.' > "$H/.codex/AGENTS.md"
printf 'labd: answer in British English.\n' > "$H/.agents/AGENTS.md"
printf '# Gemini notes\n' > "$H/.gemini/GEMINI.md"
mkdir -p "$ROOT/orig$n"
for f in .claude/CLAUDE.md .codex/AGENTS.md .agents/AGENTS.md .gemini/GEMINI.md; do
  cp "$H/$f" "$ROOT/orig$n/$(printf '%s' "$f" | tr / _)"
done
before=$(snapshot)
out=$(install --profile)
check "dry run says it would add to each file" '[ "$(printf "%s" "$out" | grep -c "would add")" = 4 ]'
check "dry run wrote nothing" '[ "$(snapshot)" = "$before" ]'
install --apply --profile > "$ROOT/out$n"
for f in .claude/CLAUDE.md .codex/AGENTS.md .agents/AGENTS.md .gemini/GEMINI.md; do
  o="$ROOT/orig$n/$(printf '%s' "$f" | tr / _)"
  check "$f keeps every byte of the user's text" 'kept "$o" "$H/$f"'
  check "$f has one profile block" '[ "$(blocks "$H/$f")" = 1 ]'
  check "$f was backed up first" 'cmp -s "$o" "$(ls "$H/$f".pre-install.* | head -1)"'
done
check "opencode file is not created over its CLAUDE.md fallback" '[ ! -e "$H/.config/opencode/AGENTS.md" ] && grep -q "opencode reads" "$ROOT/out$n"'
printf '\n1. Tests first.\n2. Small diffs.\n' >> "$H/.agents/user.md"
out=$(install --apply --profile)
check "a second apply keeps the first backup" '[ "$(ls "$H/.codex/AGENTS.md".pre-install.* | wc -l | tr -d " ")" = 2 ] && cmp -s "$ROOT/orig$n/.codex_AGENTS.md" "$(ls "$H/.codex/AGENTS.md".pre-install.* | head -1)"'
check "an edited profile updates the copies" 'printf "%s" "$out" | grep -q updated && grep -q "2. Small diffs." "$H/.codex/AGENTS.md"'
for f in .codex/AGENTS.md .agents/AGENTS.md; do
  o="$ROOT/orig$n/$(printf '%s' "$f" | tr / _)"
  check "$f still keeps the user's text and one block" 'kept "$o" "$H/$f" && [ "$(blocks "$H/$f")" = 1 ]'
done

printf '\n4. Files that win over the default\n'
new_home; make_profile
mkdir -p "$H/.codex" "$H/.labd"
printf 'Override wins.\n' > "$H/.codex/AGENTS.override.md"
printf 'labd home file wins.\n' > "$H/.labd/AGENTS.md"
install --apply --profile >/dev/null
check "Codex gets the profile in AGENTS.override.md" '[ "$(blocks "$H/.codex/AGENTS.override.md")" = 1 ] && [ ! -e "$H/.codex/AGENTS.md" ]'
check "labd gets the profile in ~/.labd/AGENTS.md" '[ "$(blocks "$H/.labd/AGENTS.md")" = 1 ] && [ ! -e "$H/.agents/AGENTS.md" ]'

printf '\n5. Files the wiring must not touch\n'
new_home; make_profile
mkdir -p "$H/.gemini" "$H/.codex" "$ROOT/dotfiles$n"
printf 'shared\n' > "$ROOT/dotfiles$n/GEMINI.md"
ln -s "$ROOT/dotfiles$n/GEMINI.md" "$H/.gemini/GEMINI.md"
printf 'mine\n%s\nno end marker\n' "$START" > "$H/.codex/AGENTS.md"
cp "$H/.codex/AGENTS.md" "$ROOT/codex$n"
mkdir -p "$H/.copilot"
printf 'mine\n%s\nkeep 1\n%s\nkeep 2\n' "$END" "$START" > "$H/.copilot/copilot-instructions.md"
cp "$H/.copilot/copilot-instructions.md" "$ROOT/copilot$n"
out=$(install --apply --profile)
check "a symlinked GEMINI.md is left alone" '[ "$(cat "$ROOT/dotfiles$n/GEMINI.md")" = shared ] && printf "%s" "$out" | grep -q "GEMINI.md (gemini) is a symlink"'
check "a damaged block is left alone" 'cmp -s "$ROOT/codex$n" "$H/.codex/AGENTS.md" && printf "%s" "$out" | grep -q "1 start and 0 end"'
check "markers in the wrong order are left alone" 'cmp -s "$ROOT/copilot$n" "$H/.copilot/copilot-instructions.md" && printf "%s" "$out" | grep -q "copilot-instructions.md (copilot) has its end marker above its start marker"'

printf '\n6. --config with a profile in ~/.agents\n'
new_home; make_profile
out=$(install --config --profile)
check "the dry run plans links, not a second CLAUDE.md" 'printf "%s" "$out" | grep -q "would link.*~/.claude/user.md" && ! printf "%s" "$out" | grep -q "would create.*CLAUDE.md"'
install --apply --config --profile >/dev/null
check "CLAUDE.md is still the repo's link" '[ "$(readlink "$H/.claude/CLAUDE.md")" = "$REPO/global/CLAUDE.md" ]'
check "the repo's CLAUDE.md is unchanged" 'git diff --quiet -- global/CLAUDE.md && ! grep -qxF "$START" global/CLAUDE.md'
check "~/.claude/user.md and SOUL.md link to the profile" '[ "$(readlink "$H/.claude/user.md")" = "$H/.agents/user.md" ] && [ "$(readlink "$H/.claude/SOUL.md")" = "$H/.agents/SOUL.md" ]'
check "--config copies the MEMORY.md template" '[ -f "$H/.claude/MEMORY.md" ] && [ ! -L "$H/.claude/MEMORY.md" ]'

printf '\n7. --config when ~/.claude already holds the profile\n'
new_home; make_profile
mkdir -p "$H/.claude"
ln -s ../.agents/user.md "$H/.claude/user.md"
out=$(install --config --profile)
check "a relative link to the profile is ok" 'printf "%s" "$out" | grep -q "ok.*~/.claude/user.md (claude)" && ! printf "%s" "$out" | grep -q "user.md (claude) exists"'
new_home
mkdir -p "$H/.claude"
printf '# Sam - personal profile\n' > "$H/.claude/user.md"
out=$(install --config --profile)
check "a profile kept in ~/.claude is ok" 'printf "%s" "$out" | grep -q "ok.*~/.claude/user.md (claude)" && ! printf "%s" "$out" | grep -q "user.md (claude) exists"'

printf '\n8. Links after the clone has moved\n'
new_home; install --apply --config >/dev/null
mkdir "$H/mine"
ln -sfn "$ROOT/old-clone/skills/planning/plan" "$H/.claude/skills/plan"
ln -sfn "$ROOT/old-clone/hooks" "$H/.claude/hooks"
ln -sfn "$H/mine" "$H/.claude/skills/build"
install --apply --config >/dev/null
check "dead links to the old clone are replaced" '[ "$(readlink "$H/.claude/skills/plan")" = "$REPO/skills/planning/plan" ] && [ "$(readlink "$H/.claude/hooks")" = "$REPO/hooks" ]'
check "the user's own link that works is left alone" '[ "$(readlink "$H/.claude/skills/build")" = "$H/mine" ]'

printf '\n9. A refresh after a profile edit\n'
new_home; make_profile
install --apply --experimental --profile >/dev/null
before=$(ls "$H/.claude/skills" "$H/.agents/skills")
printf '\n2. Edited later.\n' >> "$H/.agents/user.md"
wire --apply >/dev/null
check "wire-profile refreshes the copies" 'grep -q "2. Edited later." "$H/.codex/AGENTS.md"'
check "wire-profile keeps the experimental skills" '[ -n "$before" ] && [ "$(ls "$H/.claude/skills" "$H/.agents/skills")" = "$before" ]'

printf '\n-----------------------------------------\n'
printf 'pass %s   fail %s\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
