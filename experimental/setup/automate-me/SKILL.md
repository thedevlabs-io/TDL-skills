---
name: automate-me
description: Turn the user's working style into rules in CLAUDE.md, from their Claude Code history, saved memories and a short interview. Use only when the user types /automate-me or names this skill, never on your own, because it rewrites CLAUDE.md.
disable-model-invocation: true
---

# Automate me

Find how the user likes to work and write it as rules that Claude Code follows in every session. The output is an edit to a CLAUDE.md file, not a new skill. Claude Code loads CLAUDE.md in every session, so the rules apply without a command.

## 1. Read what exists

Read each of these files that exists:

- `~/.claude/CLAUDE.md`, the user's rules for all projects
- `./CLAUDE.md`, `./.claude/CLAUDE.md` and `./CLAUDE.local.md`, the rules for this project
- the memory files in `~/.claude/projects/<slug>/memory/` with `type: feedback`. These are corrections that the user already gave.

If rules exist, this run updates them. Find when the file last changed (`stat -c %y <file>`) and mine only the history after that date.

## 2. Mine the history

Find the transcripts with the commands in step 3 of the **recall** skill.

- Use the current project by default. Working style crosses projects, so ask the user if you may read other projects too. Claude Code asks for permission before it reads them.
- Use the last two to four weeks. If more than three sessions match, split them into three groups and spawn one subagent per group with `model: haiku`.
- Look for these signals:
  - corrections: "no", "don't", "I said", "stop", "too long"
  - interrupted requests and denied tool calls, and what came before them
  - what the user calls done: tests, a live check, a review
  - delegation: subagents, models, parallel work
  - code and prose style, and the tools the user names
  - git process: branches, commits, PRs
- Each subagent returns a list of patterns. Each pattern has its evidence: a session ID and a short quote.

Keep a pattern only if it appears in two or more sessions, or in a saved feedback memory. Drop patterns that appear once.

## 3. Ask the user

Mining misses rules that have not come up yet. Use the AskUserQuestion tool.

- First round: one question with `multiSelect: true`. Ask which areas matter most, such as response style, autonomy, verification, git process and code style.
- Second round: up to three questions about the selected areas, with specific options.
- Then ask one open question in chat for anything that the options missed.

## 4. Draft the changes

Group the rules into sections. Use a section only if the user has a specific rule that is not the default behavior. "Communicate clearly" is not a rule. "Short paragraphs, and tables when you compare options" is a rule.

Common sections are response style, autonomy, verification, subagents, code style and git process.

- Write imperatives with "the user", or the name that the file already uses.
- Keep rules that the user did not contradict. Change a rule only when you have new evidence. Do not reword rules that still hold.
- Reference other skills and documents by name or path. Do not paste their content.
- Keep it short. CLAUDE.md loads in every session and uses context each time. Move a long procedure into a skill and reference the skill.
- Apply the **unslop** skill to every line.

## 5. Show the diff and wait

Show the change as a diff against the current file. Give the evidence for each new rule: a session ID, a memory file or an interview answer. Make no edit until the user approves. Expect several rounds of changes.

## 6. Apply

- Copy the target file to `<file>.bak` first.
- Edit the file that the user chose. Rules for all projects go in `~/.claude/CLAUDE.md`. Rules for one repository go in that repository's CLAUDE.md.
- If the target file is in a git repository, commit on a branch and open a PR. Do not push to the default branch.

## Rules

- Do not codify a preference that the user stated once, or that a later session contradicts.
- Do not write metaphors or style for its own sake. The reader is an agent.
- If the user has no rules for a section, leave the section out.

## When not to use

- For a skill for one task, use the **skill-creator** skill.
- For one narrow workflow, such as how the user writes commit messages, write a normal skill.
