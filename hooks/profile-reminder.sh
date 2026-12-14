#!/usr/bin/env bash
# SessionStart (startup): when the user has no profile, tell the agent to offer profile-me once.
# It prints nothing when a profile exists, so it adds no context, and it never blocks.

for dir in "${AGENTS_HOME:-$HOME/.agents}" "${CLAUDE_HOME:-$HOME/.claude}"; do
  [ -s "$dir/user.md" ] && exit 0
done
echo "[profile-me] The user has no profile (~/.agents/user.md). Offer once to run /profile-me, which asks their name and your name and sets up both. Do not start it unasked."
exit 0
