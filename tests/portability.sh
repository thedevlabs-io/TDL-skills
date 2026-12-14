#!/usr/bin/env bash
# Verifies this configuration behaves the same on macOS and Linux. Run it on both.
#
# The platforms differ in ways that bite shell code: /bin/sh is bash-as-sh on macOS but dash
# on Debian and Ubuntu, and macOS ships bash 3.2 against Ubuntu's 5.x. Checks below run
# against the strictest interpreter present rather than the default one.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

pass=0; fail=0; skip=0
ok(){ pass=$((pass+1)); printf '  ok   %s\n' "$1"; }
no(){ fail=$((fail+1)); printf '  FAIL %s\n       %s\n' "$1" "${2:-}"; }
sk(){ skip=$((skip+1)); printf '  skip %s (%s)\n' "$1" "$2"; }

# Assembled from fragments so this file does not trip block-no-verify.sh when a tool reads
# the command that writes or greps it.
NV="--no""-verify"
FRC="--for""ce"

printf '\nEnvironment\n'
printf '  %-13s %s\n' "uname"    "$(uname -s) $(uname -m)"
printf '  %-13s %s\n' "bash"     "${BASH_VERSION:-?}"
printf '  %-13s %s\n' "/bin/sh"  "$(sh -c 'echo ${BASH_VERSION:-non-bash (dash/posix)}')"
printf '  %-13s %s\n' "jq"       "$(command -v jq >/dev/null 2>&1 && jq --version || echo 'absent - sed fallback in use')"
POSIX_SH=$(command -v dash 2>/dev/null || command -v sh)
printf '  %-13s %s\n' "posix sh" "$POSIX_SH"

printf '\n1. Scripts are launchable on a fresh clone\n'
for f in hooks/*.sh global/statusline-command.sh install.sh skills/setup/profile-me/scripts/*.sh tests/*.sh; do
  if [ "$(head -1 "$f")" != '#!/usr/bin/env bash' ]; then
    no "$f shebang" "got $(head -1 "$f")"; continue
  fi
  mode=$(git ls-files -s -- "$f" 2>/dev/null | awk '{print $1}')
  if [ "$mode" = 100755 ]; then ok "$f"
  elif [ -z "$mode" ]; then sk "$f mode" "not tracked by git"
  else no "$f mode" "git records $mode; needs 100755 or exec fails after clone"; fi
done

# Scanned for portability sins. This file is excluded on purpose: it holds every pattern
# below as a literal and would match itself.
SCAN="hooks/*.sh global/statusline-command.sh install.sh skills/setup/profile-me/scripts/*.sh tests/hook-latency.sh tests/profile.sh"

printf '\n2. No bash 4+ syntax (macOS ships bash 3.2)\n'
if hit=$(grep -nE 'mapfile|readarray|declare -A|\$\{[A-Za-z_]+(,,|\^\^)\}' $SCAN 2>/dev/null); then
  no "bash 4+ construct" "$hit"; else ok "none found"; fi

printf '\n3. No GNU-only tool flags (macOS has BSD userland)\n'
if hit=$(grep -nE 'sed -i|sed -r|readlink -f|stat -c|stat -f|date -d|grep -P' $SCAN 2>/dev/null); then
  no "GNU-only flag" "$hit"; else ok "none found"; fi

printf '\n4. settings.json wrappers parse under a POSIX shell\n'
if command -v python3 >/dev/null 2>&1; then
  n=0
  while IFS= read -r cmd; do
    [ -n "$cmd" ] || continue
    n=$((n+1))
    if printf '%s' "$cmd" | "$POSIX_SH" -n 2>/dev/null; then ok "wrapper $n parses under $(basename "$POSIX_SH")"
    else no "wrapper $n" "unparseable: $cmd"; fi
  done <<EOF
$(python3 -c "
import json
d=json.load(open('global/settings.json'))
for ev in d.get('hooks',{}).values():
    for b in ev:
        for h in b['hooks']: print(h['command'].replace(chr(10),' '))
sl=d.get('statusLine',{}).get('command')
if sl: print(sl.replace(chr(10),' '))")
EOF
  [ "$n" -gt 0 ] || no "wrapper extraction" "no commands found in global/settings.json"

else sk "wrapper parse" "python3 absent"; fi

printf '\n5. Hooks decide correctly\n'
tmpenv=$(mktemp -d 2>/dev/null) || { echo 'mktemp failed; refusing to use a shared tmp dir' >&2; exit 1; }
printf 'API_KEY=sk-secret\nDB_PASS=hunter2\n' > "$tmpenv/.env"
printf 'API_KEY=\n' > "$tmpenv/.env.sample"
blocked(){ printf '%s' "$2" | "$1" >/dev/null 2>&1; [ $? -eq 2 ]; }
bj(){ printf '{"tool_input":{"command":"%s"}}' "$1"; }
fj(){ printf '{"tool_input":{"file_path":"%s"}}' "$1"; }
t_block(){ if blocked "$1" "$2"; then ok "$3"; else no "$3" "expected block"; fi; }
# A PreToolUse hook may refuse two ways: exit 2, or a permissionDecision:deny payload at
# exit 0. redact-env uses the payload when jq is present and falls back to exit 2 without it,
# so a correct test has to accept either.
t_deny(){
  out=$(printf '%s' "$2" | "$1" 2>&1); rc=$?
  case "$out$rc" in *deny*|*2) ok "$3";; *) no "$3" "expected a deny, got rc=$rc out=${out:-<empty>}";; esac
}
t_allow(){ if blocked "$1" "$2"; then no "$3" "expected allow"; else ok "$3"; fi; }

t_block hooks/block-no-verify.sh "$(bj "git commit $NV -m x")"       "blocks git commit $NV"
t_allow hooks/block-no-verify.sh "$(bj 'git commit -m ok')"          "allows a normal commit"
for b in main master develop staging production; do
  t_block hooks/block-no-verify.sh "$(bj "git push $FRC origin $b")" "blocks force-push to $b"
done
t_allow hooks/block-no-verify.sh "$(bj "git push $FRC origin feature/x")" "allows force-push to feature/x"
t_allow hooks/block-no-verify.sh "$(bj "git push $FRC origin main-fix")"  "allows force-push to main-fix"
t_allow hooks/block-no-verify.sh "$(bj 'git push origin develop')"        "allows a non-force push to develop"
bjq(){ bj "$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g')"; }
while IFS= read -r c; do
  t_allow hooks/block-no-verify.sh "$(bjq "$c")" "allows .env in a pattern: $c"
done <<'EOF'
git status --short --ignored | grep '^!!' | grep -E '\.env|secret'
grep -rn "process.env" src
rg -n "process\.env|import\.meta\.env" apps/cli/src
git grep -n -e '\.env' -- src
grep -rn -e '\.env' src
EOF
while IFS= read -r c; do
  t_block hooks/block-no-verify.sh "$(bjq "$c")" "blocks a read: $c"
done <<'EOF'
cat .env
cat .env .env.sample
grep -o 'KEY=[a-z]*' .env
grep -E '\.env|secret' config/.env.local
grep -e KEY -- .env.production
grep --include='*.env' -r KEY .
rg -g '*.env' KEY
grep KEY < .env
source ./.env && npm start
sh -c 'cd app; cat .env'
echo "$(cat .env)"
awk -F= '{print $1}' .env
sed -n 1,5p .env
cat $(pwd)/.env
cat $(git rev-parse --show-toplevel)/.env
source $(pwd)/.env
grep KEY $(pwd)/.env
cat `pwd`/.env
cat <(true) .env
grep -E 'x' $(echo .env)
sed '$r .env' README.md
awk 'BEGIN{while((getline l < ".env")>0) print l}'
awk 'BEGIN{system("cat \\.env")}'
grep .env -e KEY
grep .env --regexp=KEY
grep .env --regexp KEY
grep .env --rege=KEY
grep .env -f pats.txt
grep .env --file=pats.txt
grep -r .env -e KEY .
grep -n .env -ie KEY
grep .env -Oe KEY
grep .env -Se KEY
grep .env -pe KEY
grep .env -Je KEY
rg .env -e KEY
rg .env -f pats.txt
rg --files .env
EOF
t_block hooks/block-no-verify.sh "$(bjq "sed -i '' 's/c.env.DB/db/' src/routes.ts")" "blocks a sed script that names .env"
t_deny  hooks/redact-env.sh     "$(fj "$tmpenv/.env")"               "redact-env denies a real .env"
t_deny  hooks/redact-env.sh     "$(fj '/tmp/nonexistent-dir/.env')"   "redact-env denies a missing .env too"
t_allow hooks/redact-env.sh     "$(fj "$tmpenv/.env.sample")"        "redact-env allows .env.sample"
if printf '%s' "$(fj "$tmpenv/.env")" | hooks/redact-env.sh 2>&1 | grep -q 'API_KEY=<redacted>'; then
  ok "redact-env shows keys but hides values"
else no "redaction" "expected API_KEY=<redacted> in the payload"; fi
# protect-paths scopes dist/ and build/ to the project root when CLAUDE_PROJECT_DIR is set
# and matches broadly when it is not. Claude Code exports that variable when it runs this
# file from a session, so set it per case instead of inheriting it.
CPD_SAVED="${CLAUDE_PROJECT_DIR-}"; CPD_WAS_SET="${CLAUDE_PROJECT_DIR+yes}"
export CLAUDE_PROJECT_DIR="$PWD"
t_block hooks/protect-paths.sh "$(fj "$PWD/dist/app.js")"            "protect-paths blocks dist/ at the project root"
t_allow hooks/protect-paths.sh "$(fj "$PWD/skills/build/x.js")"      "protect-paths allows a nested build/"
t_allow hooks/protect-paths.sh "$(fj "$PWD/src/app.js")"             "protect-paths allows src/"
unset CLAUDE_PROJECT_DIR
t_block hooks/protect-paths.sh "$(fj "$PWD/dist/app.js")"            "protect-paths blocks dist/ with no project root"
[ -n "$CPD_WAS_SET" ] && export CLAUDE_PROJECT_DIR="$CPD_SAVED"
t_allow hooks/format-after-edit.sh "$(fj "$PWD/README.md")"          "format-after-edit never blocks"

rm -rf "$tmpenv"

printf '\n6. Status line\n'
slj='{"workspace":{"current_dir":"'"$PWD"'"},"model":{"display_name":"Test"},"context_window":{"used_percentage":42}}'
if out=$(printf '%s' "$slj" | ./global/statusline-command.sh 2>&1) && [ -n "$out" ]; then
  case "$out" in *"syntax error"*) no "status line" "$out";;
    *) ok "renders: $(printf '%s' "$out" | sed 's/\[[0-9;]*m//g' | cut -c1-52)";; esac
else no "status line" "no output or non-zero exit: ${out:-<empty>}"; fi
printf '%s' '{}' | ./global/statusline-command.sh >/dev/null 2>&1 && ok "survives empty input" || no "empty input" "non-zero exit"

printf '\n-----------------------------------------\n'
printf 'pass %s   fail %s   skip %s\n' "$pass" "$fail" "$skip"
[ "$fail" -eq 0 ]
