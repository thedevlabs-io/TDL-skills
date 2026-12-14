#!/bin/sh
# Runs one job of a repo's GitHub Actions CI locally on the base branch merged with each PR
# head, in the order given, and with --merge merges each PR on GitHub pinned to the tested head.
# Usage: local-ci.sh [--merge] <owner/repo> <work-folder> <pr>[:<sha>] [<pr>[:<sha>] ...]
# Set LOCAL_CI_JOB to the job to run when the workflow has more than one.
set -eu

say() { echo "[local-ci] $*"; }
die() { echo "[local-ci] $*" >&2; exit 1; }
usage() { die "usage: local-ci.sh [--merge] <owner/repo> <work-folder> <pr>[:<sha>] ..."; }

merge=0
if [ "${1:-}" = --merge ]; then merge=1; shift; fi
[ $# -ge 3 ] || usage
repo=$1; work=$2; shift 2
case $repo in */*) ;; *) usage ;; esac
workflow=${LOCAL_CI_WORKFLOW:-.github/workflows/ci.yml}
command -v gh >/dev/null 2>&1 || die "needs the gh CLI, logged in to GitHub"

token=""
if [ -n "${LOCAL_CI_NPMRC:-}" ]; then
  [ -f "$LOCAL_CI_NPMRC" ] || die "LOCAL_CI_NPMRC=$LOCAL_CI_NPMRC is not a file"
  LOCAL_CI_NPMRC="$(cd "$(dirname "$LOCAL_CI_NPMRC")" && pwd)/$(basename "$LOCAL_CI_NPMRC")"
  if grep -Eq '_(authToken|auth|password)[[:space:]]*=[[:space:]]*[^$[:space:]]' "$LOCAL_CI_NPMRC"; then
    die "$LOCAL_CI_NPMRC holds a literal credential. Write _authToken=\${NODE_AUTH_TOKEN} instead."
  fi
  token=$(gh auth token 2>/dev/null) || token=""
  [ -n "$token" ] || die "gh has no token. Run: gh auth login -h github.com -s read:packages"
fi

mkdir -p "$work"
work=$(cd "$work" && pwd)
dir="$work/${repo#*/}-$(date +%Y%m%d-%H%M%S)-$$"
log="$dir.log"

base=""; pairs=""
for item in "$@"; do
  pr=${item%%:*}
  case $pr in ''|*[!0-9]*) die "'$item' is not <pr> or <pr>:<sha>" ;; esac
  info=$(gh pr view "$pr" -R "$repo" --json baseRefName,headRefOid,state \
    -q '.baseRefName + " " + .headRefOid + " " + .state') || die "#$pr: gh pr view failed"
  read -r pr_base head state <<EOF
$info
EOF
  [ "$state" = OPEN ] || die "#$pr is $state, not OPEN"
  case $item in *:*) [ "$head" = "${item#*:}" ] || die "#$pr head is now $head, not ${item#*:}. Review the new commits first." ;; esac
  [ -z "$base" ] || [ "$base" = "$pr_base" ] || die "#$pr targets $pr_base, the others target $base"
  base=$pr_base
  pairs="$pairs $pr:$head"
done

# Prints the lines outside `jobs:` and the lines of one job: the only job, or LOCAL_CI_JOB.
# Lines of the other jobs are not read, so a deploy job never runs and never stops the run.
steps_of() {
  awk -v want="${LOCAL_CI_JOB:-}" '
    BEGIN { env_key = -1 }
    function emit(line) { n[job]++; out[job, n[job]] = line }
    function bad(why) { emit("UNSUPPORTED line " NR ": " why); nbad[job]++ }
    function lead(re) { match($0, re); return RLENGTH }
    function event_value(v) {
      sub(/[[:space:]]#.*/, "", v)
      if (v ~ /(^|[^A-Za-z0-9_])pull_request([^A-Za-z0-9_]|$)/) has_pr = 1
    }
    function event_key(v) {
      sub(/^[[:space:]]*(-[[:space:]]+)?/, "", v); sub(/[[:space:]]*(:.*)?$/, "", v); gsub(/["'\'']/, "", v)
      if (v == "pull_request") has_pr = 1
    }
    /^[[:space:]]*(#|$)/ { next }
    {
      key = lead("^[[:space:]]*(-[[:space:]]+)?")
      if (env_key >= 0 && key > env_key) {
        if ($0 ~ /\$\{\{/) bad("expression in env: " substr($0, key + 1))
        next
      }
      env_key = -1
      indent = lead("^[[:space:]]*")
      if (indent == 0) {
        job = ""; in_jobs = ($0 ~ /^jobs:/); job_indent = -1
        in_on = ($0 ~ /^["'\'']?on["'\'']?:/); on_indent = -1
        if (in_on) { v = $0; sub(/^[^:]*:/, "", v); event_value(v); next }
        if (in_jobs) next
      } else if (in_on) {
        if (on_indent < 0) on_indent = indent
        if (indent == on_indent) event_key($0)
        next
      } else if (in_jobs && (job_indent < 0 || indent <= job_indent)) {
        job_indent = indent
        job = substr($0, indent + 1); sub(/:.*/, "", job)
        jobs[++njobs] = job
        next
      }
    }
    /^[[:space:]]*-[[:space:]]*\{/ || /^[[:space:]]*steps:[[:space:]]*\[/ { bad("step in flow style { ... } or [ ... ]: write it as a block mapping"); next }
    /^[[:space:]]*(-[[:space:]]+)?(if|needs):/ { bad(substr($0, key + 1) " is not evaluated, so the job may not run on GitHub"); next }
    /^[[:space:]]*(-[[:space:]]+)?run:[[:space:]]*[|>]/ { bad("multi-line run step"); next }
    /^[[:space:]]*(services|matrix|container|working-directory):/ { bad($1 " is not reproduced"); next }
    /^[[:space:]]*shell:/ && $2 != "bash" && $2 != "sh" { bad("shell " $2); next }
    /^[[:space:]]*(-[[:space:]]+)?run:[[:space:]]*[^[:space:]]/ {
      step = $0
      sub(/^[[:space:]]*(-[[:space:]]+)?run:[[:space:]]*/, "", step)
      if (step ~ /\$\{\{/) { bad("expression in: " step); next }
      if (step ~ /^".*"$/ || step ~ /^'\''.*'\''$/) step = substr(step, 2, length(step) - 2)
      emit("STEP " step)
      next
    }
    /^[[:space:]]*(-[[:space:]]+)?uses:/ { sub(/^[[:space:]]*(-[[:space:]]+)?/, ""); emit("SKIP " $0) }
    /^[[:space:]]*(-[[:space:]]+)?env:/ {
      if ($0 ~ /\$\{\{/) { bad("expression in env: " $0); next }
      env_key = key
      emit("NOTE line " NR ": env block not applied")
    }
    END {
      for (i = 1; i <= n[""]; i++) print out["", i]
      if (!has_pr) { print "UNSUPPORTED: on: has no pull_request event, so GitHub never runs this workflow on a PR"; exit 1 }
      if (want == "" && njobs == 1) want = jobs[1]
      for (i = 1; i <= njobs; i++) { names = names (i > 1 ? ", " : "") jobs[i]; if (jobs[i] == want) known = 1 }
      if (!njobs) { print "UNSUPPORTED: no jobs found"; exit 1 }
      if (want == "") { print "UNSUPPORTED: " njobs " jobs (" names "). Set LOCAL_CI_JOB to the one to run"; exit 1 }
      if (!known) { print "UNSUPPORTED: no job named " want ". Jobs: " names; exit 1 }
      for (i = 1; i <= n[want]; i++) print out[want, i]
      exit (nbad[""] + nbad[want] > 0)
    }
  ' "$1"
}

build_and_test() {
  gh repo clone "$repo" "$dir" -- -q || return 1
  cd "$dir" || return 1
  git checkout -q "$base" || return 1
  say "$base $(git rev-parse HEAD)"
  for pair in $pairs; do
    pr=${pair%%:*}; sha=${pair#*:}
    git fetch -q origin "refs/pull/$pr/head" || return 1
    [ "$(git rev-parse FETCH_HEAD)" = "$sha" ] || { say "#$pr head moved during the run"; return 1; }
    git -c user.name=local-ci -c user.email=local-ci@invalid merge -q --no-ff --no-edit "$sha" \
      || { say "#$pr does not merge cleanly"; return 1; }
    say "merged #$pr $sha"
  done
  [ -f "$workflow" ] || { say "FAILED: no $workflow"; return 1; }
  steps_of "$workflow" >"$dir.steps" || { grep -v '^STEP ' "$dir.steps"; say "FAILED: $workflow uses features this script cannot run"; return 1; }
  grep -v '^STEP ' "$dir.steps" || true
  grep -q '^STEP ' "$dir.steps" || { say "FAILED: no single-line run steps in $workflow"; return 1; }
  mkdir -p "$dir.runner-temp"
  sed -n 's/^STEP //p' "$dir.steps" | while IFS= read -r step; do
    say ">> $step"
    if [ -n "$token" ]; then
      NPM_CONFIG_USERCONFIG="$LOCAL_CI_NPMRC" NODE_AUTH_TOKEN="$token" CI=1 RUNNER_TEMP="$dir.runner-temp" \
        bash -e -c "$step" </dev/null || { say "FAILED: $step"; exit 1; }
    else
      CI=1 RUNNER_TEMP="$dir.runner-temp" bash -e -c "$step" </dev/null || { say "FAILED: $step"; exit 1; }
    fi
  done
}

if ! (build_and_test) >"$log" 2>&1; then
  tail -5 "$log" >&2
  die "$repo: local CI FAILED on$pairs, nothing merged (log $log)"
fi
say "$repo: local CI PASS on $base +$pairs (log $log)"
[ "$merge" = 1 ] || exit 0

expected=$(git -C "$dir" rev-parse "origin/$base")
for pair in $pairs; do
  pr=${pair%%:*}; sha=${pair#*:}
  tip=$(git -C "$dir" ls-remote origin "refs/heads/$base" | cut -f1)
  [ "$tip" = "$expected" ] || die "$base moved to $tip after the tested $expected. Run again before #$pr merges."
  gh pr merge "$pr" -R "$repo" --merge --match-head-commit "$sha" || die "#$pr: GitHub refused the merge, stopping"
  expected=$(gh pr view "$pr" -R "$repo" --json mergeCommit -q .mergeCommit.oid)
  say "#$pr merged as $expected"
done
