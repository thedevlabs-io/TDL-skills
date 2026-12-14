---
name: review
description: Review the current diff, or a commit range, for correctness and design before it becomes a PR, and report the findings without editing. Use when the user says "review this", "review my changes", "check the diff" or "look this over before I open a PR", or when work is about to become a PR and nobody has reviewed it.
allowed-tools: Bash(git diff:*), Bash(git status:*), Bash(git log:*), Read, Grep, Glob, Task, Agent
argument-hint: optional - a commit range, defaults to the working diff
---

Review the current working changes before they become a PR.

Diff to review: !`git diff HEAD`

Delegate this to the **`code-reviewer`** subagent - it owns the review criteria and the
severity scale, and it reviews in its own context window with project memory, so it already
knows this repo's recurring issues and false positives. Pass it the diff above (or the
range in $ARGUMENTS) plus any plan or requirements the change is meant to satisfy.

Relay its findings to me unedited. Do not make edits - this is a report.
