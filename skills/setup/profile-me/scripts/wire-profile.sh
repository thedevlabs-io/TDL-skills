#!/usr/bin/env bash
# Wire the user's profile (user.md) and persona (SOUL.md) into the global instructions of each
# agent harness found on this machine.
#
#   wire-profile.sh            dry run: show what would change, touch nothing
#   wire-profile.sh --apply    write it
#
# The profile lives in ~/.agents (AGENTS_HOME), or in ~/.claude when an older install put it
# there. Claude Code gets @-imports of those files. The other harnesses get a copy, because none
# of them follows an import that leaves its own folder. Either way the profile sits between two
# marker lines: a re-run replaces only those lines, and the user's own text is kept. A file that
# changes is backed up first. A file that is a symlink is never written through.

set -u

AGENTS_DIR="${AGENTS_HOME:-$HOME/.agents}"
CLAUDE_DIR="${CLAUDE_HOME:-$HOME/.claude}"
CODEX_DIR="${CODEX_HOME:-$HOME/.codex}"
GEMINI_DIR="${GEMINI_CLI_HOME:-$HOME}/.gemini"
COPILOT_DIR="${COPILOT_HOME:-$HOME/.copilot}"
OPENCODE_DIR="$HOME/.config/opencode"
LABD_DIR="${LABD_HOME:-$HOME/.labd}"

START='<!-- tdl-skills profile: start -->'
END='<!-- tdl-skills profile: end -->'
LABD_FILE_LIMIT=6000

MODE=dry
case "${1:-}" in
  --apply) MODE=apply ;;
  ''|--dry-run) ;;
  *) echo "usage: $0 [--apply|--dry-run]" >&2; exit 2 ;;
esac

RST=$(printf '\033[0m'); GRN=$(printf '\033[32m'); YEL=$(printf '\033[33m'); DIM=$(printf '\033[90m')
act()  { printf "  ${GRN}%-13s${RST} %s\n" "$1" "$2"; }
skip() { printf "  ${DIM}%-13s${RST} %s\n" "$1" "$2"; }
warn() { printf "  ${YEL}%-13s${RST} %s\n" "$1" "$2"; }
would() { if [ "$MODE" = apply ]; then echo "$1"; else echo "would $2"; fi; }

shown() { case "$1" in "$HOME"/*) printf '~/%s' "${1#"$HOME"/}" ;; *) printf '%s' "$1" ;; esac; }
found() { command -v "$1" >/dev/null 2>&1 || [ -d "$2" ]; }
has_text() { [ -f "$1" ] && grep -q '[^[:space:]]' "$1"; }

if [ -s "$AGENTS_DIR/user.md" ] || [ ! -s "$CLAUDE_DIR/user.md" ]; then PROFILE="$AGENTS_DIR"; else PROFILE="$CLAUDE_DIR"; fi
if [ ! -s "$PROFILE/user.md" ]; then
  printf '[wire-profile] No profile at %s. Run the profile-me skill first.\n' "$(shown "$AGENTS_DIR/user.md")" >&2
  exit 1
fi
PROFILE_FILES="user.md"
[ -s "$PROFILE/SOUL.md" ] && PROFILE_FILES="SOUL.md user.md"

import_block() {
  printf '%s\n' "$START"
  for name in $PROFILE_FILES; do printf '@%s\n' "$(shown "$PROFILE/$name")"; done
  printf '%s\n' "$END"
}

copy_block() {
  printf '%s\n' "$START"
  printf '<!-- Copied from %s by the profile-me skill. Edit those files, not this copy. -->\n' \
    "$(for name in $PROFILE_FILES; do printf '%s ' "$(shown "$PROFILE/$name")"; done | sed 's/ $//; s/ / and /')"
  for name in $PROFILE_FILES; do printf '\n'; cat "$PROFILE/$name"; done
  printf '%s\n' "$END"
}

# Prints <file> with the lines from START to END swapped for $BLOCK.
replace_block() {
  BLOCK="$2" awk -v s="$START" -v e="$END" '
    $0 == s { print ENVIRON["BLOCK"]; inside = 1; next }
    inside && $0 == e { inside = 0; next }
    !inside { print }' "$1"
}

backup() {
  stem="$1.pre-install.$(date +%Y%m%d%H%M%S)"; copy="$stem"; i=1
  while [ -e "$copy" ] || [ -L "$copy" ]; do i=$((i+1)); copy="$stem.$i"; done
  cp "$1" "$copy" && printf '%s' "$(basename "$copy")"
}

# write_block <harness> <file> <block>
write_block() {
  harness="$1"; file="$2"; block="$3"; label="$(shown "$file") ($harness)"
  if [ -L "$file" ]; then
    warn "left alone" "$label is a symlink to $(readlink "$file"). Add the profile there by hand."
    return
  fi
  if [ ! -e "$file" ]; then
    if [ "$MODE" = apply ]; then
      mkdir -p "$(dirname "$file")" && printf '%s\n' "$block" > "$file" || { warn failed "$label"; return; }
    fi
    act "$(would created create)" "$label"
    return
  fi
  starts=$(grep -cxF "$START" "$file"); ends=$(grep -cxF "$END" "$file")
  if [ "$starts" = 0 ] && [ "$ends" = 0 ]; then
    lines=$(awk 'END { print NR }' "$file")
    if [ "$MODE" = apply ]; then
      saved="$(backup "$file")" || { warn failed "$label"; return; }
      { [ -s "$file" ] && [ -n "$(tail -c 1 "$file")" ] && printf '\n'
        [ -s "$file" ] && printf '\n'
        printf '%s\n' "$block"; } >> "$file"
      act added "$label, after your $lines lines (backup: $saved)"
    else
      act "would add" "$label, after your $lines lines, which stay as they are"
    fi
    return
  fi
  if [ "$starts" != 1 ] || [ "$ends" != 1 ]; then
    warn "left alone" "$label has $starts start and $ends end markers. Fix them so each appears once."
    return
  fi
  if [ "$(grep -nxF "$START" "$file" | cut -d: -f1)" -gt "$(grep -nxF "$END" "$file" | cut -d: -f1)" ]; then
    warn "left alone" "$label has its end marker above its start marker. Put the start marker first."
    return
  fi
  updated="$(replace_block "$file" "$block")"
  if [ "$updated" = "$(cat "$file")" ]; then skip ok "$label"; return; fi
  if [ "$MODE" = apply ]; then
    saved="$(backup "$file")" || { warn failed "$label"; return; }
    printf '%s\n' "$updated" > "$file"
    act updated "$label (backup: $saved)"
  else
    act "would update" "$label, only the lines between the markers"
  fi
}

# Claude Code follows @~/ imports, so it reads the profile in place.
wire_claude() {
  found claude "$CLAUDE_DIR" || return 0
  file="$CLAUDE_DIR/CLAUDE.md"
  wanted="$(import_block | grep '^@')"
  if [ -f "$file" ] && ! grep -qxF "$START" "$file" \
     && [ "$(printf '%s\n' "$wanted" | grep -vxF -f "$file")" = "" ]; then
    skip ok "$(shown "$file") (claude) already imports the profile"
    return
  fi
  if { [ -L "$file" ] && grep -qxF '@~/.claude/user.md' "$file"; } \
     || { [ ! -e "$file" ] && [ ! -L "$file" ] && [ "${TDL_CONFIG:-0}" = 1 ]; }; then
    link_into_claude_dir
    return
  fi
  write_block claude "$file" "$(import_block)"
}

# A CLAUDE.md linked from this repo's global/ imports ~/.claude/SOUL.md and ~/.claude/user.md.
# install.sh sets TDL_CONFIG=1 with --config, because a dry run has not made that link yet.
link_into_claude_dir() {
  for name in $PROFILE_FILES; do
    target="$CLAUDE_DIR/$name"; label="$(shown "$target") (claude)"
    if [ "$target" -ef "$PROFILE/$name" ]; then skip ok "$label"; continue; fi
    if [ -e "$target" ] || [ -L "$target" ]; then
      warn "left alone" "$label exists and is not the profile in $(shown "$PROFILE"). Merge the two by hand."
      continue
    fi
    [ "$MODE" = apply ] && { ln -s "$PROFILE/$name" "$target" || { warn failed "$label"; continue; }; }
    act "$(would linked link)" "$label -> $(shown "$PROFILE/$name")"
  done
}

# Codex reads AGENTS.override.md instead of AGENTS.md when the override has content.
wire_codex() {
  found codex "$CODEX_DIR" || return 0
  file="$CODEX_DIR/AGENTS.md"
  [ -s "$CODEX_DIR/AGENTS.override.md" ] && file="$CODEX_DIR/AGENTS.override.md"
  write_block codex "$file" "$(copy_block)"
}

# Gemini CLI rejects an import from ~/.gemini/GEMINI.md that resolves outside ~/.gemini.
wire_gemini() {
  found gemini "$GEMINI_DIR" || return 0
  write_block gemini "$GEMINI_DIR/GEMINI.md" "$(copy_block)"
}

# Copilot CLI does not load @ references that start with ~/ or /.
wire_copilot() {
  found copilot "$COPILOT_DIR" || return 0
  write_block copilot "$COPILOT_DIR/copilot-instructions.md" "$(copy_block)"
}

# Without its own AGENTS.md, opencode reads ~/.claude/CLAUDE.md. Creating the file would hide the
# user's text there. A CLAUDE.md that holds only the import block has nothing to hide.
wire_opencode() {
  found opencode "$OPENCODE_DIR" || return 0
  file="$OPENCODE_DIR/AGENTS.md"
  if [ ! -e "$file" ] && [ -f "$CLAUDE_DIR/CLAUDE.md" ] \
     && replace_block "$CLAUDE_DIR/CLAUDE.md" "" | grep -q '[^[:space:]]'; then
    warn "left alone" "opencode reads $(shown "$CLAUDE_DIR/CLAUDE.md") while $(shown "$file") is missing. Add \"instructions\": [$(for name in $PROFILE_FILES; do printf '"%s", ' "$(shown "$PROFILE/$name")"; done | sed 's/, $//')] to $(shown "$OPENCODE_DIR/opencode.json") instead."
    return
  fi
  write_block opencode "$file" "$(copy_block)"
}

# labd reads ~/.labd/AGENTS.md when it has text, otherwise ~/.agents/AGENTS.md. It follows no imports.
wire_labd() {
  found labd "$LABD_DIR" || return 0
  file="$AGENTS_DIR/AGENTS.md"
  has_text "$LABD_DIR/AGENTS.md" && file="$LABD_DIR/AGENTS.md"
  block="$(copy_block)"
  write_block labd "$file" "$block"
  chars=$( { [ -f "$file" ] && replace_block "$file" ""; printf '%s\n' "$block"; } | wc -c | tr -d ' ')
  [ "$chars" -le "$LABD_FILE_LIMIT" ] || warn "too long" "$(shown "$file") comes to about $chars characters. labd reads its user file only up to $LABD_FILE_LIMIT."
}

# Cursor keeps User Rules in its settings, not in a file.
note_cursor() {
  found cursor-agent "$HOME/.cursor" || return 0
  warn manual "Cursor keeps User Rules in its settings. Paste $PROFILE_FILES from $(shown "$PROFILE") into Settings > Rules."
}

printf '\nProfile (%s) -> agent instructions\n' "$(shown "$PROFILE")"
wire_claude
wire_codex
wire_gemini
wire_copilot
wire_opencode
wire_labd
note_cursor
exit 0
