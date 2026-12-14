#!/usr/bin/env bash
# Claude Code status line - clean, color-coded.
#
# Segments:   dir │ branch* ↑N↓N │ ✦ model │ ctx ▓▓░░ NN% │ Nf +A/-R │ ✎ session name
#
# Reads the status JSON on stdin; see
# https://code.claude.com/docs/en/statusline for the schema.

set -u

input=$(cat)

# ---- helpers ----

# Read a field from the status JSON; empty string when absent.
field() { printf '%s' "$input" | jq -r "$1 // empty" 2>/dev/null; }

cwd=$(field '.workspace.current_dir')
[ -z "$cwd" ] && cwd=$(field '.cwd')

in_repo=false
if [ -n "$cwd" ] && command git -C "$cwd" rev-parse --git-dir >/dev/null 2>&1; then
  in_repo=true
fi

# Run git against the session's working directory.
git() { command git -C "$cwd" "$@"; }

# ---- appearance ----

RST=$'\033[0m'   DIM=$'\033[90m'
RED=$'\033[31m'  GREEN=$'\033[32m'   YELLOW=$'\033[33m'
BLUE=$'\033[34m' MAGENTA=$'\033[35m' CYAN=$'\033[36m'

ICON_DIR=''      # nerd font: folder
ICON_BRANCH=''   # nerd font: git branch
ICON_MODEL='✦'
ICON_TITLE='✎'

BAR_FULL='▓'
BAR_EMPTY='░'
BAR_WIDTH=10

SEPARATOR="${DIM}│${RST}"

# Thresholds for colouring the context bar, in percent.
CTX_WARN=50
CTX_ALERT=80

# ---- directory ----

dir_seg=""
if [ -n "$cwd" ]; then
  dir_seg="${BLUE}${ICON_DIR} $(basename "$cwd")${RST}"
fi

# ---- git: branch, dirty marker, ahead/behind ----

git_seg=""
dirty_files=0

if [ "$in_repo" = true ]; then
  branch=$(git symbolic-ref --short HEAD 2>/dev/null \
           || git rev-parse --short HEAD 2>/dev/null)

  # One call covers both the dirty marker and the changed-file count.
  # --porcelain lists staged, unstaged, and untracked files, one per line.
  dirty_files=$(git status --porcelain 2>/dev/null | grep -c '^' || true)

  dirty=""
  [ "$dirty_files" -gt 0 ] && dirty="*"

  tracking=""
  if git rev-parse --abbrev-ref '@{u}' >/dev/null 2>&1; then
    read -r ahead behind < <(
      git rev-list --left-right --count 'HEAD...@{u}' 2>/dev/null
    )

    [ "${ahead:-0}" -gt 0 ] && tracking="${tracking} ↑${ahead}"
    [ "${behind:-0}" -gt 0 ] && tracking="${tracking} ↓${behind}"
  fi

  branch_color="$GREEN"
  [ -n "$dirty" ] && branch_color="$YELLOW"

  git_seg="${branch_color}${ICON_BRANCH} ${branch}${dirty}${tracking}${RST}"
fi

# ---- model ----

model_seg=""
model=$(field '.model.display_name')
[ -n "$model" ] && model_seg="${CYAN}${ICON_MODEL} ${model}${RST}"

# ---- context usage bar ----

ctx_seg=""
pct=$(field '.context_window.used_percentage')

if [ -n "$pct" ]; then
  used=$(printf '%.0f' "$pct")

  filled=$(( (used * BAR_WIDTH + 50) / 100 ))
  [ "$filled" -gt "$BAR_WIDTH" ] && filled=$BAR_WIDTH

  bar=""
  for i in $(seq "$BAR_WIDTH"); do
    if [ "$i" -le "$filled" ]; then
      bar="${bar}${BAR_FULL}"
    else
      bar="${bar}${BAR_EMPTY}"
    fi
  done

  ctx_color="$GREEN"
  [ "$used" -ge "$CTX_WARN" ] && ctx_color="$YELLOW"
  [ "$used" -ge "$CTX_ALERT" ] && ctx_color="$RED"

  ctx_seg="${ctx_color}${bar} ${used}%${RST}"
fi

# ---- changes: dirty file count + lines touched this session ----
#
# The two numbers have different scopes, deliberately:
#   Nf     files currently dirty in the working tree (any source of edit)
#   +A/-R  lines this session added and removed, reported by Claude Code
#
# There is no per-session file count in the status JSON, and edits made
# through shell commands leave no file path in the transcript to count,
# so the working tree is the only reliable source for Nf.

changes_seg=""
added=$(field '.cost.total_lines_added')
removed=$(field '.cost.total_lines_removed')

if [ "$dirty_files" -gt 0 ]; then
  changes_seg="${YELLOW}${dirty_files}f${RST}"
fi

if [ "${added:-0}" -gt 0 ] || [ "${removed:-0}" -gt 0 ]; then
  lines="${GREEN}+${added:-0}${RST}${DIM}/${RST}${RED}-${removed:-0}${RST}"
  changes_seg="${changes_seg:+${changes_seg} }${lines}"
fi

# ---- session title ----
#
# The custom name from /rename or --name when set, otherwise the title
# Claude Code generates for the session. Absent until one of those exists,
# so a brand new session simply shows no title.

title_seg=""
title=$(field '.session_name')

if [ -n "$title" ]; then
  title_seg="${MAGENTA}${ICON_TITLE} $(printf '%.60s' "$title")${RST}"
fi

# ---- assemble ----

out=""
for seg in "$dir_seg" "$git_seg" "$model_seg" \
           "$ctx_seg" "$changes_seg" "$title_seg"; do
  [ -z "$seg" ] && continue
  out="${out:+${out} ${SEPARATOR} }${seg}"
done

printf '%s' "$out"
