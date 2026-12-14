---
name: recall
description: Rebuild the user's recent working context from Claude Code session transcripts, git and GitHub, and connected trackers, then give a short brief of the current state and the next step. Use for "recall my work on X", "what have I been working on" or "where did I leave off". For changes inside the current session, use ketchup.
---

# Recall

Rebuild where the work stands and what to do next. Read only what the topic needs, then stop.

## 1. Route the request

- To continue one specific earlier session, tell the user to run `claude --resume` and stop.
- If the user already gave the branch, the paths and the change, use them and skip the transcript search.
- Otherwise, continue.

## 2. Fix the scope

- **Window:** the last 7 days, unless the user gives another range. Do not shorten "all" to "recent".
- **Topic:** the feature, file, ticket or bug that the user names, if any.
- **Project:** the current project only. Read another project's transcripts only when the user asks.

Say the scope in one line before you search.

## 3. Search the transcripts

Claude Code stores each session as one JSONL file. The folder name is the project path with each `/` and `.` changed to `-`.

```bash
P=~/.claude/projects/$(pwd | sed 's#[/.]#-#g')

# Sessions in the window, newest first. Use the file time, not the file name.
find "$P" -maxdepth 1 -name '*.jsonl' -mtime -7 -printf '%TY-%Tm-%Td %TH:%TM  %f\n' | sort -r

# Sessions that mention the topic, with the title and the git branches.
for f in $(grep -l -i "<topic>" "$P"/*.jsonl); do
  echo "$(basename "$f" .jsonl)  $(jq -r 'select(.type=="ai-title") | .aiTitle' "$f" | tail -1)  $(jq -r '.gitBranch // empty' "$f" | sort -u | tr '\n' ' ')"
done

# The prompts that the user typed in one session.
jq -r 'select(.type=="user" and .isSidechain==false and (.message.content|type)=="string")
  | "\(.timestamp[0:16]) \(.message.content[0:200] | gsub("\n";" "))"' "$P/<session-id>.jsonl"
```

Skip the current session. Records with `isSidechain: true` come from subagents. Read them only when the question is about what a subagent did.

Also read `$P/memory/MEMORY.md` and the memory files that relate to the topic.

If more than three sessions match, spawn one subagent per group of sessions with `model: haiku`. Give each subagent the file paths and the topic. Ask it to return one block per session, and nothing else:

- session ID and title
- the user's goal
- decisions
- open threads
- corrections from the user
- PRs, tickets and branches

For three or fewer sessions, read them yourself.

## 4. Check the shared record

Do this step when the topic names a feature, file, subsystem or bug. Skip it for a general question such as "what did I do this week".

- **Git:** `git log --since="7 days ago" --oneline --all`, then `git log -S"<symbol>"` or `git log -- <path>` for the topic. Look for reverts.
- **GitHub:** `gh pr list --state all --search "<topic>"` and `gh issue list --search "<topic>"`.
- **Trackers and chat:** use the connected MCP tools, such as Jira, Slack, Linear or Datadog. Ask each source for the current state, what was tried and did not hold, and what users still report. If a tool is not connected or not authenticated, skip it and say so in the brief.

A source with no results is a finding. Report it.

## 5. Verify the live state

Check each PR, branch and ticket from steps 3 and 4 before you report it. Run `git status`, `git branch -a` and `gh pr view <n>`. A transcript tells you what was planned. Only git and the tracker tell you what is true now.

## 6. Write the brief

Apply the **unslop** skill. Use this order:

- **Summary.** Up to five bullets: what the work is and where it stands.
- **Threads.** One line each, with one status tag: `[merged #N]`, `[open PR #N]`, `[in progress <branch>]`, `[verified, uncommitted]`, `[reverted #N]` or `[planned, not started]`.
- **Problems.** Up to five recurring problems. Include symptoms that users still report and fixes that were reverted.
- **Next step.** One concrete action.

Cite each finding: a session ID for a transcript, a PR number, a ticket ID or a link for the shared record. Keep work on other features out of the brief unless it blocks this one. If the brief is longer than one screen, cut detail before you cut threads.
