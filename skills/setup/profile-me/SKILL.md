---
name: profile-me
description: Interview the user, then write their profile (~/.agents/user.md) and their agent's persona (~/.agents/SOUL.md), and wire both into the global instructions of every agent harness on the machine - who they are, how they work, their standards and hard rules.
disable-model-invocation: true
---

# Profile me

Build the personal context that every session starts with: `user.md` says who the user is
and how they work, and `SOUL.md` gives their agent a name and a voice. Both are plain
Markdown in `~/.agents/`, so they do not belong to one harness. Step 3 puts them into the
global instructions of each harness found.

Both files are the user's own and stay on this machine. Never write them into a repo.

If a profile already exists, read it first and offer to update it rather than starting over.
Look in `~/.agents/user.md`, then in `~/.claude/user.md`, where older installs put it, and
update it where it is. Ask what has changed, interview only around that, and keep the rest.

## 1. Interview

Ask **one question at a time**, so that answers can build on each other. If the harness has
a tool for structured questions (for example `AskUserQuestion` in Claude Code), use it.
Otherwise ask in plain chat, one question per message. Offer concrete options rather than
open prompts where you can, and always let the user answer in their own words. Do not dump a
list of questions.

The first two questions are fixed:

1. **What is your name?** This is how the agent addresses them.
2. **What do you want your agent to be called?** Offer to keep no name if they prefer.

Then aim for 12 to 18 more, adapted to the role. Cover:

- **Who they are.** Role, team, domain, location and time zone; who they build for.
- **How they work.** Primary stack, tools, how a task starts, what review looks like, what
  "done" means to them, when the agent should ask and when it should act.
- **What good looks like.** What they value in code and in their own output; the standards
  they hold others to.
- **What they hate.** Patterns, shortcuts, and AI output mistakes that make them wince: tone,
  structure, over-explaining, wrong abstraction level.
- **Their rules.** Hard lines. Two or three non-negotiables for anything they ship.
- **The agent's voice.** Terse or chatty, humour or none, how much reasoning to show.

Two rules while interviewing:

- **Push on vague answers.** "Clean code" is not an answer. Ask for a concrete example of
  something they rejected and why. The example is the signal; the adjective is not.
- **Follow interesting threads** off the list, and skip questions already answered. The list
  is a floor, not a script.

## 2. Write the two files

Do **not** dump the raw Q&A. Extract patterns into condensed prose and bullets.

`~/.agents/SOUL.md`, the persona, short and free of rules:

```
# SOUL - who you are
## Name and address        You are **<agent name>**. Address me as **<user name>**.
## Voice                   4 to 6 bullets from the voice answers
```

`~/.agents/user.md`, the profile:

```
# <user name> - personal profile
## Who I am
## How I work
## What good looks like
## What I hate
## My rules                     (numbered hard lines)
## Instructions for the agent   (numbered DO / DO NOT rules derived from the above)
```

The last section is the one that changes behavior, so make each rule checkable. "Be concise"
is unenforceable; "lead with the answer, put reasoning after it" can be obeyed or not.

Read the global instructions the profile will sit next to (the files listed in step 3) and
leave out a rule only when one of them states it with the same scope. Keep anything narrower
or stricter. A rule written in two places costs twice and drifts apart.

Every sentence must carry signal. Cut anything that could be removed without losing
information, and anything true of most engineers. A profile that describes a generic
developer tells the model nothing it did not already assume.

**Both files load on every request.** Keep them together under 6,000 characters (about
1,500 tokens). labd reads no more than that from its user instructions file, and the wiring
in step 3 warns when a file goes over.

## 3. Wire it into each harness

Run `scripts/wire-profile.sh` from this skill's folder as a dry run, and show the user what it
reports. Then run it again with `--apply`. `./install.sh --profile` in a clone of TDL-skills runs
the same script, but it also updates the skill links: with `--apply` and without the flags used at
install, it removes the experimental and personal skills.

| Harness | File | How |
|---|---|---|
| Claude Code | `~/.claude/CLAUDE.md` | `@` imports of the two files |
| Codex CLI | `~/.codex/AGENTS.md`, or `AGENTS.override.md` when that has text | a copy |
| Gemini CLI | `~/.gemini/GEMINI.md` | a copy |
| GitHub Copilot CLI | `~/.copilot/copilot-instructions.md` | a copy |
| opencode | `~/.config/opencode/AGENTS.md` | a copy |
| labd | `~/.agents/AGENTS.md`, or `~/.labd/AGENTS.md` when that has text | a copy |
| Cursor | Settings > Rules > User Rules | by hand: the user pastes both files |

Only Claude Code follows an import from the home folder, so the others get a copy. The
script never overwrites the user's text. It puts the profile between two marker lines, at the
end of the file. A re-run replaces only the lines between the markers, and it backs up a file
before it changes it. It does not write through a symlink. Report each `left alone` line to the
user with the step it names. After the user edits `user.md` or `SOUL.md`, run the script with
`--apply` again to refresh the copies.

Then show the user what you wrote and ask what is wrong with it. A profile compiled from an
interview is a draft; they are the only one who can check it.
