---
name: show-me-your-work
description: Keep a decision log for long or unattended work, with one TSV row per decision (what, why, evidence, result), so that a person can review the run afterwards. Use when the user asks for a decision trail or a log of the work, and for autonomous, looped or multi-phase runs that a person reviews later.
---

# Show me your work

Keep one decision log for the run. A person who was away must be able to read it and check each claim.

## The log

The log is a TSV file with one row per decision. Each cell is one line.

| Column | Content |
|--------|---------|
| `ts` | UTC timestamp. The helper script adds it. |
| `phase` | The phase or workstream. |
| `decision` | What you chose or did, in one line. |
| `why` | The reason, in plain words. |
| `evidence` | A pointer that proves the claim: a commit SHA, a PR number, `file:line`, a command, or a screenshot path. Never a paragraph. |
| `result` | The outcome: `tests green`, `reverted`, `blocked`, `open`. |

Example:

```
ts	phase	decision	why	evidence	result
2026-05-24T09:40:00Z	baseline	took screenshots of every page before the change	to compare old and new and find visual changes	scripts/snapshot.sh, baseline/	120 screenshots saved
2026-05-24T11:15:00Z	widget	moved the widget styles to the new file	keep each change small and the output identical	commit 7c21e0a, pixel diff 0	tests green
2026-05-24T12:30:00Z	widget	discarded a subagent's result	its screenshots were blank, so its summary was wrong	worktree reset	reverted
```

## Add a row

Run the helper:

```
scripts/log.sh <logfile> <phase> <decision> <why> <evidence> <result>
```

The helper adds the timestamp and writes the header on first use. It replaces tabs and newlines in cells with spaces. It also puts a quote in front of cells that start with `=`, `+`, `-` or `@`, because spreadsheets run those cells as formulas.

Write each row the way you tell a teammate what you did. Apply the **unslop** skill to the text.

Log decisions, not every action:

- a choice between two or more options
- a finished unit of work, with its verification result
- a change of plan or a revert, with the reason
- a blocker

In a loop, write one row per iteration. Skip steps that are obvious.

## Rules

- Write the first row of each run with phase `start`. Put the session or agent ID in `evidence`.
- Only append. To correct a row, add a new row that says which row it replaces and why. Never edit or delete a row.
- Keep the log at `decisions.tsv` in the work directory. If several tasks run at the same time, use `.audit/<task-name>.tsv`. Do not commit the log unless the user asks or a reviewer needs it to trust the result.

## Check the log before you hand back

At the end of the run, compare the log with what you did in this session:

- Each row matches a real decision or action.
- Each evidence pointer exists and shows what the row claims. Open the file, run `git show`, or run the command.
- Each change of plan or abandoned approach has a row. Add the missing rows.

Correct the log with new rows. Do not edit old rows.

## Independent review

For a long autonomous run, or when the user asks, spawn one subagent with no shared context. Give it the log and the diff, not your conclusions. Ask it to flag:

- rows with weak or missing evidence
- verification that the log claims but nothing shows
- choices that look risky now, such as scope creep or a fix for a symptom instead of the cause

## Reply

End the reply with an **Attention** section. List each item that the user should check, and point to the row or the commit. If a reviewer subagent ran, say which model it used. If there is nothing to flag, write "No flags."

To read the log in a terminal, run `column -s$'\t' -t decisions.tsv`.
