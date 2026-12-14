---
name: blast-radius
description: Find what a change can break outside its diff before it ships, and prove the fact that makes it safe by running real code. Use for "blast radius of X", "what could this break", or a small diff that the user does not trust.
---

# Blast radius

Find what a change breaks somewhere else. A list of callers is not the job, because grep finds them in seconds. The job is the breakage that grep does not show.

A written analysis that sounds right proves nothing. It reads the same whether it is true or false. So find the one or two facts that the change's safety depends on, and prove them by running code.

## Proof levels

For each fact that the safety depends on, reach the highest level that is cheap. Say which level you reached.

1. **Claimed.** You said it. This has no value alone.
2. **Cited.** You point at a real `file:line` in the code or in the library source.
3. **Traced.** You followed the failure path step by step and showed that it cannot happen.
4. **Ran.** A script or test calls the real code and fails loudly if you are wrong.
5. **Reproduced.** You showed it in the running app.

Level 4 is usually one small script that imports the same library version that the app uses and calls the exact function you worry about.

## Steps

1. **Read the change.** Read the diff (`gh pr diff <n>` for a PR) and the commits. List the symbols that it adds, changes and deletes. Say what the code now does differently, including what the diff does not show.
2. **Find the safety fact.** Most changes that look risky are safe because of one fact, such as "this call only removes cache entries that are already expired". If that fact holds, most risks are cleared at once. Spend your time here, not on a long list of possible risks.
3. **Look where grep stops.**
   - Read the source of each library that the change calls, at the pinned version. Check for local patches.
   - Work out when code runs: async order, effects, unmount and cleanup in the framework that the project uses.
   - Follow data that a symbol search misses: API response JSON, database columns, wire formats, other services or languages that read the same data, feature flags, and code several calls downstream.
4. **Rate each risk.** Give it a real likelihood and a real cost. Keep confirmed risks and cleared risks in separate lists. Cite a real `file:line`. A search with no results is also an answer. Never invent a caller or an API.
5. **Prove the safety fact.** Write a script or test that runs the real code. Run it and paste the output.

## Safety rules for the proof

- Write proof scripts in the session scratchpad, not in the repository. Do not change the code under review.
- Do not run code that writes to a shared database, calls a production service or sends messages. If the proof needs one of these, stop at level 3 and say why.

## Large changes

For a large or wide change, offer an independent review. Spawn a subagent with no shared context, and optionally a different model. Give it the diff and the question, not your conclusions. Merge its findings with yours. Do this only when the user agrees, because it adds cost.

## Reply

Apply the **unslop** skill. Use these sections:

- **What it does.** What changed, including the part that is not obvious.
- **Safety fact.** The fact, the proof level, and the proof. If you could not prove it, write "unproven".
- **Risks.** For each risk: how it breaks, the `file:line`, the likelihood and cost, and how to check it. Paste the proof for the important ones.
- **Cleared.** What you checked and why it is safe.
- **Before you merge.** The cheapest test or reproduction that catches the real bug. Include the script you wrote, or its path.
