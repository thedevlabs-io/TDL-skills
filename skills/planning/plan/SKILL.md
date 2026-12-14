---
name: plan
description: Write an implementation plan and stop before any code. Use when the user asks for a plan, says "plan this", or describes a non-trivial change with hedged or exploratory wording. Its output is the task list `/build` executes.
argument-hint: feature or task to plan
---

Produce an implementation plan for the following. Do NOT write code yet.

Task: $ARGUMENTS

Deliver:
1. **Understanding** - restate the goal and list assumptions. Flag open questions that
   need my decision before starting.
2. **Affected areas** - the files/modules/systems you expect to touch and why (explore the
   codebase to ground this in reality).
3. **Approach** - the chosen design in a few sentences, plus one alternative you rejected
   and why.
4. **Steps** - an ordered checklist of small, independently testable increments.
5. **Risks** - what could go wrong, migration/rollout concerns, and how you'll verify.

No placeholders: "TBD", "add appropriate error handling", "handle edge cases", or "write
tests for this" are plan failures - name the actual errors, cases, and tests. Use exact
file paths, not "the relevant module".

Before presenting, self-review the plan: does every part of the goal map to a step? Any
placeholder language left? Do names/signatures used in later steps match earlier steps?
Fix inline, then present.

Keep it tight. Wait for my go-ahead before implementing.
