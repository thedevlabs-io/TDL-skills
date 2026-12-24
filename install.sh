#!/usr/bin/env bash
# Link this repo's skills (and, with --config, the Claude Code config) into each agent harness.
#
#   ./install.sh                     dry run: show what would change, touch nothing
#   ./install.sh --apply             link the published skills
#   ./install.sh --apply --experimental   also link experimental/ skills
#   ./install.sh --apply --personal  also link your own skills from personal/<group>/<name>/,
#                                    a folder git ignores, when it exists
#   ./install.sh --apply --config    also link the Claude Code config (standards, agents, hooks,
#                                    rules, docs, status line) and merge settings.json
#   ./install.sh --apply --profile   also copy or import the user's profile and persona into each
#                                    harness's global instructions (skills/setup/profile-me)
#   ./install.sh --uninstall         remove only the links that point back at this repo
#   --target claude|agents|all       where skills go; default: every harness found on this machine
#
# Skills are linked one folder at a time, flattened out of their group folders, so `git pull`
# updates them in place and a repo-wide skill name is the installed name. Re-run with the same
# flags after a pull that adds, renames or promotes a skill: links that no longer match a
# selected skill are removed.
#
#   claude  -> $CLAUDE_HOME/skills  (default ~/.claude/skills)   Claude Code
#   agents  -> $AGENTS_HOME/skills  (default ~/.agents/skills)   Codex, Gemini CLI, Cursor,
#                                                                Copilot CLI, opencode, labd
#
# settings.json is merged, never replaced: machine-local keys survive, repo keys win.
# The MEMORY.md template is copied once and never overwritten. The profile-me skill writes the
# user's profile (user.md) and persona (SOUL.md) to ~/.agents.

set -u

REPO="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_DIR="${CLAUDE_HOME:-$HOME/.claude}"
AGENTS_DIR="${AGENTS_HOME:-$HOME/.agents}"

MODE=dry; EXPERIMENTAL=0; PERSONAL=0; CONFIG=0; PROFILE=0; TARGET=auto
while [ $# -gt 0 ]; do
  case "$1" in
    --apply)        MODE=apply ;;
    --uninstall)    MODE=uninstall ;;
    --dry-run)      MODE=dry ;;
    --experimental) EXPERIMENTAL=1 ;;
    --personal)     PERSONAL=1 ;;
    --config)       CONFIG=1 ;;
    --profile)      PROFILE=1 ;;
    --target)       shift; TARGET="${1:-}" ;;
    *) echo "usage: $0 [--apply|--dry-run|--uninstall] [--experimental] [--personal] [--config] [--profile] [--target claude|agents|all]" >&2; exit 2 ;;
  esac
  shift
done

RST=$(printf '\033[0m'); GRN=$(printf '\033[32m'); YEL=$(printf '\033[33m'); RED=$(printf '\033[31m'); DIM=$(printf '\033[90m')
act()  { printf "  ${GRN}%-13s${RST} %s\n" "$1" "$2"; }
skip() { printf "  ${DIM}%-13s${RST} %s\n" "$1" "$2"; }
warn() { printf "  ${YEL}%-13s${RST} %s\n" "$1" "$2"; }
die()  { printf "${RED}[install] %s${RST}\n" "$1" >&2; exit 1; }

points_into_repo() { [ -L "$1" ] && case "$(readlink "$1")" in "$REPO"/*) return 0 ;; esac; return 1; }

has_any() { for c in "$@"; do command -v "$c" >/dev/null 2>&1 && return 0; done; return 1; }

resolve_targets() {
  case "$TARGET" in
    claude) echo claude ;;
    agents) echo agents ;;
    all)    echo claude agents ;;
    auto)
      t=""
      { has_any claude || [ -d "$CLAUDE_DIR" ]; } && t="claude"
      { has_any codex gemini cursor-agent copilot opencode labd || [ -d "$AGENTS_DIR/skills" ] || [ -d "${LABD_HOME:-$HOME/.labd}" ]; } && t="$t agents"
      [ -n "$t" ] || die "No agent harness found. Pass --target claude, agents or all."
      echo $t ;;
    *) die "Unknown --target '$TARGET'. Use claude, agents or all." ;;
  esac
}

skills_dir_for() { case "$1" in claude) echo "$CLAUDE_DIR/skills" ;; agents) echo "$AGENTS_DIR/skills" ;; esac; }

# One line per selected skill: "<name> <absolute source dir>".
# Skills sit at exactly <tier>/<group>/<name>/SKILL.md, the depth scripts/skills.py validates.
selected_skills() {
  for f in "$REPO"/skills/*/*/SKILL.md; do
    [ -f "$f" ] && printf '%s\t%s\n' "$(basename "$(dirname "$f")")" "$(dirname "$f")"
  done
  if [ "$EXPERIMENTAL" = 1 ]; then
    for f in "$REPO"/experimental/*/*/SKILL.md; do
      [ -f "$f" ] && printf '%s\t%s\n' "$(basename "$(dirname "$f")")" "$(dirname "$f")"
    done
  fi
  if [ "$PERSONAL" = 1 ]; then
    for f in "$REPO"/personal/*/*/SKILL.md; do
      [ -f "$f" ] && printf '%s\t%s\n' "$(basename "$(dirname "$f")")" "$(dirname "$f")"
    done
  fi
}

check_unique_names() {
  dupes=$(EXPERIMENTAL=1 PERSONAL=1 selected_skills | cut -f1 | sort | uniq -d)
  [ -z "$dupes" ] || die "Skill names must be unique across skills/, experimental/ and personal/. Duplicated: $dupes"
}

link() { # link <src> <target> <label>
  src="$1"; target="$2"; label="$3"
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$src" ]; then skip ok "$label"; return; fi
  if [ -e "$target" ] && [ ! -L "$target" ]; then
    warn "left alone" "$label (a real file or folder is already there; move it and re-run)"
    return
  fi
  # A clone that has moved leaves dead links behind. They hold nothing, so they are replaced below.
  if [ -e "$target" ] && ! points_into_repo "$target"; then
    warn "left alone" "$label (your own link to $(readlink "$target"); move it and re-run)"
    return
  fi
  if [ "$MODE" = apply ]; then
    if [ -L "$target" ]; then old="$(readlink "$target")"; rm "$target" && warn relinked "$label (pointed at $old)"; fi
    ln -s "$src" "$target" && act linked "$label"
  else
    if [ -L "$target" ]; then warn "would relink" "$label"; else act "would link" "$label"; fi
  fi
}

install_skills() { # install_skills <skills dir>
  dir="$1"
  if [ -L "$dir" ]; then
    die "$dir is itself a symlink (to $(readlink "$dir")). Linking skills into it would write into that folder. Replace it with a real directory, then re-run."
  fi
  [ "$MODE" = apply ] && mkdir -p "$dir"
  wanted="$(selected_skills)"
  [ -n "$wanted" ] || die "No skills found under $REPO/skills. Is this a complete clone?"

  printf '%s\n' "$wanted" | while IFS="$(printf '\t')" read -r name src; do
    link "$src" "$dir/$name" "$name"
  done

  [ -d "$dir" ] || return 0
  for target in "$dir"/*; do
    points_into_repo "$target" || continue
    name="$(basename "$target")"
    if ! printf '%s\n' "$wanted" | grep -qxF "$name$(printf '\t')$(readlink "$target")"; then
      if [ "$MODE" = apply ]; then rm "$target" && warn removed "$name (no longer selected or no longer in the repo)"
      else warn "would remove" "$name (no longer selected or no longer in the repo)"; fi
    fi
  done
}

uninstall_dir() { # remove every link in <dir> that points into this repo
  [ -d "$1" ] || return 0
  for target in "$1"/*; do
    points_into_repo "$target" && rm "$target" && act removed "${target#$HOME/}"
  done
}

merge_settings() {
  repo_settings="$REPO/global/settings.json"
  dest_settings="$CLAUDE_DIR/settings.json"
  if [ ! -e "$dest_settings" ]; then
    if [ "$MODE" = apply ]; then cp "$repo_settings" "$dest_settings" && act copied "settings.json (none existed)"
    else act "would copy" "settings.json (none existed)"; fi
    return
  fi
  command -v python3 >/dev/null 2>&1 || { warn manual "settings.json exists and python3 is absent. Hand-merge global/settings.json."; return; }
  MERGE_MODE="$MODE" python3 -I - "$repo_settings" "$dest_settings" <<'PY'
import json, os, shutil, sys, time

repo_path, dest_path = sys.argv[1], sys.argv[2]
apply_ = os.environ.get("MERGE_MODE") == "apply"
line = lambda colour, tag, msg: print("  \033[%sm%-13s\033[0m %s" % (colour, tag, msg))
would = lambda tag: tag if apply_ else "would " + tag

if os.path.islink(dest_path):
    line("33", "left alone", "settings.json is a symlink (to %s). Replace it with a copy to merge." % os.readlink(dest_path))
    sys.exit(0)
repo = json.load(open(repo_path))
try:
    dest = json.load(open(dest_path))
except (ValueError, OSError) as e:
    line("33", "manual", "existing settings.json is unreadable (%s). Hand-merge it." % e)
    sys.exit(0)

merged = dict(dest)
merged.update(repo)
if merged == dest:
    line("90", "ok", "settings.json already matches")
    sys.exit(0)
for k in repo:
    if k in dest and dest[k] != repo[k]:
        line("33", would("override"), "settings.json %s (repo value replaces yours)" % k)
    elif k not in dest:
        line("32", would("add"), "settings.json %s" % k)
if apply_:
    backup = "%s.pre-install.%s" % (dest_path, time.strftime("%Y%m%d%H%M%S"))
    shutil.copy2(dest_path, backup)
    with open(dest_path, "w") as f:
        json.dump(merged, f, indent=2)
        f.write("\n")
    line("32", "merged", "settings.json (backup: %s)" % os.path.basename(backup))
PY
}

copy_memory_template() {
  target="$CLAUDE_DIR/MEMORY.md"
  if [ -e "$target" ] || [ -L "$target" ]; then skip kept "MEMORY.md (yours)"; return; fi
  if [ "$MODE" = apply ]; then cp "$REPO/profile/MEMORY.md" "$target" && act copied "MEMORY.md (template, edit it)"
  else act "would copy" "MEMORY.md (template)"; fi
}

profile_found() { [ -s "$AGENTS_DIR/user.md" ] || [ -s "$CLAUDE_DIR/user.md" ]; }

profile_step() {
  if ! profile_found; then
    printf '\nProfile\n'
    warn missing "no user.md in ~/.agents or ~/.claude"
    printf '  Next step: ask your agent to read %s and follow it.\n' "$REPO/skills/setup/profile-me/SKILL.md"
    printf "  It asks your name and your agent's name, then runs ./install.sh --profile for you.\n"
    return
  fi
  if [ "$PROFILE" = 1 ]; then
    if [ "$MODE" = apply ]; then TDL_CONFIG="$CONFIG" "$REPO/skills/setup/profile-me/scripts/wire-profile.sh" --apply
    else TDL_CONFIG="$CONFIG" "$REPO/skills/setup/profile-me/scripts/wire-profile.sh" --dry-run; fi
  else
    printf '\nProfile\n'
    skip found "add --profile to put it in each agent's global instructions"
  fi
}

install_config() {
  printf '\nClaude Code config -> %s\n' "$CLAUDE_DIR"
  [ "$MODE" = apply ] && mkdir -p "$CLAUDE_DIR"
  link "$REPO/global/CLAUDE.md"              "$CLAUDE_DIR/CLAUDE.md"              CLAUDE.md
  link "$REPO/global/statusline-command.sh"  "$CLAUDE_DIR/statusline-command.sh"  statusline-command.sh
  for name in agents hooks rules; do link "$REPO/$name" "$CLAUDE_DIR/$name" "$name"; done
  link "$REPO/global/docs" "$CLAUDE_DIR/docs" docs
  merge_settings
  copy_memory_template
}

[ "$MODE" = dry ] && printf '\nDry run. Nothing is written. Re-run with --apply.\n'

if [ "$MODE" = uninstall ]; then
  printf '\nRemoving links into %s\n' "$REPO"
  uninstall_dir "$CLAUDE_DIR/skills"
  uninstall_dir "$AGENTS_DIR/skills"
  uninstall_dir "$CLAUDE_DIR"
  printf '\nDone. settings.json, profile files, profile copies in agent instructions and anything not\n'
  printf 'linked from this repo were left alone.\n\n'
  exit 0
fi

check_unique_names
if [ "$PERSONAL" = 1 ] && [ ! -d "$REPO/personal" ]; then
  printf '\n'; warn skipped "--personal: $REPO/personal does not exist"
fi
targets="$(resolve_targets)" || exit 1
for t in $targets; do
  dir="$(skills_dir_for "$t")"
  printf '\nSkills (%s) -> %s\n' "$t" "$dir"
  install_skills "$dir"
done

[ "$CONFIG" = 1 ] && install_config
profile_step

if [ "$MODE" = dry ]; then printf '\nNothing was written. Re-run with --apply and the same flags.\n\n'
else printf '\nInstalled. Restart your agent so it picks up new skills.\n\n'; fi
