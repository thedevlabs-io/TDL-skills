#!/bin/sh
# Runs local-ci.sh against a local origin and a fake gh, so no network or real PR is touched.
# Usage: test-local-ci.sh <empty-work-folder>
set -u
[ $# -eq 1 ] || { echo "usage: test-local-ci.sh <empty-work-folder>" >&2; exit 2; }
mkdir -p "$1" && root=$(cd "$1" && pwd)
[ -z "$(ls -A "$root")" ] || { echo "$root is not empty" >&2; exit 2; }
script="$(cd "$(dirname "$0")" && pwd)/local-ci.sh"
pass=0; fail=0
ok() { pass=$((pass+1)); echo "  ok   $1"; }
no() { fail=$((fail+1)); echo "  FAIL $1"; }

export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@invalid
export GIT_CONFIG_GLOBAL=/dev/null
unset LOCAL_CI_JOB

# The origin has main and two PR heads under refs/pull/<n>/head, as GitHub does.
make_origin() {
  ci=$1; o="$root/origin-$2.git"; s="$root/seed-$2"
  git init -q --bare -b main "$o"
  git init -q -b main "$s"
  mkdir -p "$s/.github/workflows"; printf '%s\n' "$ci" >"$s/.github/workflows/ci.yml"
  echo base >"$s/base.txt"; git -C "$s" add -A; git -C "$s" commit -q -m base
  git -C "$s" push -q "$o" main
  for n in 1 2; do
    git -C "$s" checkout -q -b "pr$n" main
    echo "$n" >"$s/pr$n.txt"; git -C "$s" add -A; git -C "$s" commit -q -m "pr $n"
    git -C "$s" push -q "$o" "pr$n:refs/pull/$n/head"
  done
  echo "$o"
}

mkdir -p "$root/bin"
cat >"$root/bin/gh" <<'EOF'
#!/bin/sh
# Fake gh. ORIGIN is the bare repo; merges are recorded in $ORIGIN/merged-<n>.
case "$1 $2" in
  "auth token") echo fake-token-value ;;
  "repo clone") git clone -q "$ORIGIN" "$4" ;;
  "pr view")
    pr=$3
    case "$*" in
      *mergeCommit*) cat "$ORIGIN/merged-$pr" ;;
      *) echo "main $(git --git-dir="$ORIGIN" rev-parse "refs/pull/$pr/head") ${FAKE_STATE:-OPEN}" ;;
    esac ;;
  "pr merge")
    pr=$3; w="$ORIGIN.work-$pr-$$"
    git clone -q "$ORIGIN" "$w"
    git -C "$w" fetch -q origin "refs/pull/$pr/head"
    git -C "$w" merge -q --no-ff --no-edit FETCH_HEAD
    git -C "$w" rev-parse HEAD >"$ORIGIN/merged-$pr"
    if [ -n "${FAKE_MOVE:-}" ]; then echo x >"$w/other.txt"; git -C "$w" add -A; git -C "$w" commit -q -m other; fi
    git -C "$w" push -q origin main
    echo "$pr" >>"$ORIGIN/merges" ;;
  *) echo "fake gh: unexpected $*" >&2; exit 1 ;;
esac
EOF
chmod +x "$root/bin/gh"
PATH="$root/bin:$PATH"; export PATH

GOOD='on:
  pull_request:
    branches: [main]
  push:
jobs:
  checks:
    steps:
      - uses: actions/checkout@v4
      - run: "test -f pr1.txt && test -f pr2.txt"
      - name: token
        run: test ${NODE_AUTH_TOKEN:-unset} = ${EXPECT_TOKEN:-unset}
      - run: test "$CI" = 1'
run() { ORIGIN=$1; export ORIGIN; shift; "$script" "$@" >"$root/out" 2>&1; }
merges() { cat "$1/merges" 2>/dev/null | tr '\n' ' '; }

o=$(make_origin "$GOOD" good)
run "$o" acme/app "$root/work" 1 2 && [ -z "$(merges "$o")" ] && ok "passes without merging" || no "passes without merging: $(cat "$root/out")"
h1=$(git --git-dir="$o" rev-parse refs/pull/1/head)
run "$o" acme/app "$root/work" "1:0000000" && no "refuses a moved head" || { grep -q 'head is now' "$root/out" && ok "refuses a moved head" || no "refuses a moved head: $(cat "$root/out")"; }
(export FAKE_STATE=MERGED; run "$o" acme/app "$root/work" 1) && no "refuses a closed PR" || ok "refuses a closed PR"
run "$o" --merge acme/app "$root/work" "1:$h1" 2
[ "$(merges "$o")" = "1 2 " ] && ok "merges in order after a pass" || no "merges in order: $(merges "$o") $(cat "$root/out")"

o=$(make_origin "$GOOD" move)
(export FAKE_MOVE=1; run "$o" --merge acme/app "$root/work" 1 2)
[ "$(merges "$o")" = "1 " ] && grep -q 'moved to' "$root/out" && ok "stops when the base moves between merges" || no "base moved: $(merges "$o") $(cat "$root/out")"

o=$(make_origin "$GOOD" npmrc)
printf '//npm.pkg.github.com/:_authToken=%s\n' '${NODE_AUTH_TOKEN}' >"$root/npmrc-ref"
(export EXPECT_TOKEN=fake-token-value LOCAL_CI_NPMRC="$root/npmrc-ref"; run "$o" acme/app "$root/work" 1 2) && ok "passes the token to steps through the env reference" || no "token by reference: $(cat "$root/out")"
grep -rq fake-token-value "$root/work"/*.log && no "token reached a log" || ok "no log holds the token"
printf '//npm.pkg.github.com/:_authToken=ghp_literal\n' >"$root/npmrc-literal"
(export LOCAL_CI_NPMRC="$root/npmrc-literal"; run "$o" acme/app "$root/work" 1) && no "refuses a literal token" || { grep -q 'literal credential' "$root/out" && ok "refuses a literal token" || no "literal token: $(cat "$root/out")"; }

o=$(make_origin 'on: pull_request
jobs:
  checks:
    steps:
      - run: test -f pr1.txt
      - run: "false"' failing)
run "$o" --merge acme/app "$root/work" 1 && no "a failing step merges nothing" || { [ -z "$(merges "$o")" ] && ok "a failing step merges nothing" || no "failing step merged $(merges "$o")"; }

o=$(make_origin 'on: [pull_request]
jobs:
  checks:
    strategy:
      matrix:
        node: [20, 22]
    steps:
      - run: |
          echo one
          echo two' multiline)
run "$o" acme/app "$root/work" 1 && no "stops on multi-line run and matrix" || { grep -q 'multi-line run' "$root/out" && grep -q 'matrix' "$root/out" && ok "stops on multi-line run and matrix" || no "unsupported: $(cat "$root/out")"; }

o=$(make_origin '"on":
  - pull_request
jobs:
  checks:
    env:
      TOKEN: ${{ secrets.TOKEN }}
    steps:
      - run: "true"' envexpr)
run "$o" acme/app "$root/work" 1 && no "stops on an expression in env" || { grep -q 'expression in env: TOKEN' "$root/out" && ok "stops on an expression in env" || no "env expression: $(cat "$root/out")"; }

# A deploy job that GitHub runs only on a push to main, with a secret in its env.
o=$(make_origin "on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: echo testing
  deploy:
    needs: test
    if: github.event_name == 'push' && github.ref == 'refs/heads/main'
    runs-on: ubuntu-latest
    env:
      VERCEL_TOKEN: \${{ secrets.VERCEL_TOKEN }}
    steps:
      - run: touch '$root/deploy-ran'" deploy)
run "$o" acme/app "$root/work" 1 && no "stops and lists the jobs when LOCAL_CI_JOB is unset" || { grep -q 'jobs (test, deploy)' "$root/out" && ok "stops and lists the jobs when LOCAL_CI_JOB is unset" || no "job list: $(cat "$root/out")"; }
(export LOCAL_CI_JOB=deploy; run "$o" acme/app "$root/work" 1) && no "refuses a job with if, needs and a secret in env" || { grep -q 'needs: test is not evaluated' "$root/out" && grep -q 'if: github' "$root/out" && grep -q 'expression in env' "$root/out" && ok "refuses a job with if, needs and a secret in env" || no "deploy job: $(cat "$root/out")"; }
(export LOCAL_CI_JOB=nope; run "$o" acme/app "$root/work" 1) && no "refuses an unknown LOCAL_CI_JOB" || { grep -q 'no job named nope. Jobs: test, deploy' "$root/out" && ok "refuses an unknown LOCAL_CI_JOB" || no "unknown job: $(cat "$root/out")"; }
(export LOCAL_CI_JOB=test; run "$o" acme/app "$root/work" 1) && ok "runs only the job named by LOCAL_CI_JOB" || no "named job: $(cat "$root/out")"
[ -e "$root/deploy-ran" ] && no "the deploy job ran" || ok "the deploy job never ran"

# A deploy workflow that GitHub runs only on a push to main. It has no if, needs or env.
o=$(make_origin "on:
  push:
    branches: [main]
jobs:
  release:
    runs-on: ubuntu-latest
    permissions:
      id-token: write
    steps:
      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: \${{ secrets.DEPLOY_ROLE }}
      - run: echo aws s3 sync dist s3://prod >> '$root/s3-sync-ran'" pushonly)
run "$o" acme/app "$root/work" 1 && no "refuses a push-only workflow" || { grep -q 'no pull_request event' "$root/out" && ok "refuses a push-only workflow" || no "push-only: $(cat "$root/out")"; }
[ -e "$root/s3-sync-ran" ] && no "the s3 sync step ran" || ok "the s3 sync step never ran"

o=$(make_origin 'on: { pull_request_target: { branches: [main] } }
jobs:
  checks:
    steps:
      - run: "true"' prtarget)
run "$o" acme/app "$root/work" 1 && no "refuses pull_request_target without pull_request" || { grep -q 'no pull_request event' "$root/out" && ok "refuses pull_request_target without pull_request" || no "pull_request_target: $(cat "$root/out")"; }

o=$(make_origin "on: [push, pull_request]
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - run: echo test
      - { name: deploy, if: \"github.event_name == 'push'\", run: touch '$root/flow-ran' }" flowstep)
run "$o" acme/app "$root/work" 1 && no "refuses a step in flow style" || { grep -q 'flow style' "$root/out" && ok "refuses a step in flow style" || no "flow step: $(cat "$root/out")"; }
[ -e "$root/flow-ran" ] && no "the flow-style step ran" || ok "the flow-style step never ran"

echo "pass $pass   fail $fail"
[ "$fail" -eq 0 ]
