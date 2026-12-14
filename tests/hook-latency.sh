#!/usr/bin/env bash
# Times every hook in global/settings.json against the published latency budgets.
#
# A hook runs on the critical path of a turn, so a slow one is paid on every tool call.
# Budgets and the reasoning behind them: global/docs/context-budget.md.
#
# Exit 0 if every hook is inside budget, 1 otherwise. Safe to run in CI.

set -u
cd "$(dirname "$0")/.." || exit 1

# Budgets in milliseconds, per hook event. Anything over CRITICAL_MS fails regardless.
BUDGET_PRETOOLUSE=2000
BUDGET_POSTTOOLUSE=2000
BUDGET_USERPROMPTSUBMIT=2000
BUDGET_STOP=5000
CRITICAL_MS=5000

# A Stop hook is an anti-pattern here regardless of speed: it costs a whole extra inference
# over the full context on every turn it fires. Fail on its presence, not its timing.
ALLOW_STOP_HOOKS=${ALLOW_STOP_HOOKS:-0}

pass=0; fail=0
RST=$(printf '\033[0m'); RED=$(printf '\033[31m'); GRN=$(printf '\033[32m'); YEL=$(printf '\033[33m')

ok()   { pass=$((pass+1)); printf "  ${GRN}ok${RST}   %s\n" "$1"; }
no()   { fail=$((fail+1)); printf "  ${RED}FAIL${RST} %s\n" "$1"; }
warn() { printf "  ${YEL}warn${RST} %s\n" "$1"; }

command -v python3 >/dev/null 2>&1 || { echo "python3 required"; exit 1; }

# Milliseconds since epoch, portable across macOS (no date +%N) and Linux.
now_ms() { python3 -c 'import time;print(int(time.time()*1000))'; }

budget_for() {
  case "$1" in
    PreToolUse)        echo "$BUDGET_PRETOOLUSE" ;;
    PostToolUse)       echo "$BUDGET_POSTTOOLUSE" ;;
    UserPromptSubmit)  echo "$BUDGET_USERPROMPTSUBMIT" ;;
    Stop|SubagentStop) echo "$BUDGET_STOP" ;;
    *)                 echo "$CRITICAL_MS" ;;
  esac
}

# A payload broad enough that any hook finds the field it reads and takes a real code path.
payload() {
  printf '{"tool_input":{"command":"git status","file_path":"%s/README.md"},"stop_hook_active":false}' "$PWD"
}

printf '\nHook latency (budgets: PreToolUse/PostToolUse %sms, Stop %sms, critical %sms)\n' \
  "$BUDGET_PRETOOLUSE" "$BUDGET_STOP" "$CRITICAL_MS"

# One "event<TAB>command" line per configured hook.
hooks=$(python3 -c "
import json
d = json.load(open('global/settings.json'))
for event, blocks in d.get('hooks', {}).items():
    for b in blocks:
        for h in b.get('hooks', []):
            print(event + '\t' + h['command'].replace(chr(10), ' '))
")

if [ -z "$hooks" ]; then
  echo "  (no hooks configured)"
else
  # A subshell would lose the counters, so feed the loop from a here-doc, not a pipe.
  while IFS="$(printf '\t')" read -r event cmd; do
    [ -z "${event:-}" ] && continue
    budget=$(budget_for "$event")

    start=$(now_ms)
    out=$(payload | CLAUDE_PROJECT_DIR="$PWD" sh -c "$cmd" 2>&1)
    end=$(now_ms)

    ms=$((end - start))
    chars=$(printf '%s' "$out" | wc -c | tr -d ' ')
    label=$(printf '%-16s %5sms %6s chars' "$event" "$ms" "$chars")

    if [ "$ms" -gt "$CRITICAL_MS" ]; then
      no "$label  CRITICAL, over ${CRITICAL_MS}ms"
    elif [ "$ms" -gt "$budget" ]; then
      no "$label  over the ${budget}ms budget for $event"
    else
      ok "$label"
    fi

    # UserPromptSubmit output is injected into the prompt and truncated past 10k chars.
    if [ "$event" = "UserPromptSubmit" ] && [ "$chars" -gt 9000 ]; then
      warn "$event emits $chars chars; the hard limit is 10000"
    fi
  done <<EOF
$hooks
EOF
fi

printf '\nStop hooks\n'
n_stop=$(python3 -c "
import json
d = json.load(open('global/settings.json')).get('hooks', {})
print(sum(len(b.get('hooks', [])) for e in ('Stop','SubagentStop') for b in d.get(e, [])))
")
if [ "$n_stop" -eq 0 ]; then
  ok "none configured (a blocking Stop gate costs an extra inference per turn)"
elif [ "$ALLOW_STOP_HOOKS" = "1" ]; then
  warn "$n_stop configured, allowed by ALLOW_STOP_HOOKS=1"
else
  no "$n_stop configured. Each one that blocks costs a full extra round-trip over the whole context. Move the check to PostToolUse, or set ALLOW_STOP_HOOKS=1 if it genuinely earns the cost."
fi

printf '\nStatus line\n'
sl=$(python3 -c "
import json
print(json.load(open('global/settings.json')).get('statusLine', {}).get('command', ''))")
if [ -n "$sl" ]; then
  slj=$(printf '{"workspace":{"current_dir":"%s"},"model":{"display_name":"Test"},"context_window":{"used_percentage":42}}' "$PWD")
  start=$(now_ms)
  printf '%s' "$slj" | CLAUDE_PROJECT_DIR="$PWD/global" sh -c "$sl" >/dev/null 2>&1
  end=$(now_ms)
  ms=$((end - start))
  # The status line re-renders far more often than a hook fires, so it gets a tighter bar.
  if [ "$ms" -gt 500 ]; then
    no "$(printf 'statusLine       %5sms  over the 500ms budget' "$ms")"
  else
    ok "$(printf 'statusLine       %5sms' "$ms")"
  fi
else
  ok "none configured"
fi

printf '\n-----------------------------------------\n'
printf 'pass %s   fail %s\n\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
