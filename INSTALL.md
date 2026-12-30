# Install TDL-skills (instructions for an agent)

You are an AI coding agent and the user has asked you to set up TDL-skills on this machine.
Follow these steps in order. Run every command yourself and show the user the output. Stop and
ask only where a step says so.

## 1. Check the prerequisites

```sh
command -v git bash python3
```

`git` and `bash` are required. `python3` is needed only for `--config` (it merges
`settings.json`). On Windows, use WSL. The installer is a bash script.

## 2. Get the repo

If the user already has a clone, use it and run `git pull --ff-only` in it. Otherwise:

```sh
git clone https://github.com/thedevlabs-io/TDL-skills.git ~/.tdl-skills
```

If the clone fails with an authentication error, try
`gh repo clone thedevlabs-io/TDL-skills ~/.tdl-skills`. Run everything below from the clone.

## 3. Ask the user two questions, in one message

1. **Which skills?** *Published* (default) or *published + experimental*. Experimental skills
   may change or disappear between updates.
2. **Claude Code config too?** Default: no. With `--config` the installer also links an
   opinionated `~/.claude/CLAUDE.md`, subagents, safety hooks, path rules and a status line, and
   merges `global/settings.json` into the user's settings. Each top-level key the repo sets
   replaces the user's whole: their `permissions` (the repo sets `defaultMode: auto` and its own
   allow/deny lists), `hooks` and `statusLine` are overwritten, and other keys are kept. It
   writes a backup first. If the user has their own permissions or hooks, say so before they
   choose.
   Recommend it only if the user wants the whole setup, not just the skills.

Map the answers to flags: `--experimental` for question 1, `--config` for question 2.

## 4. Dry run, then install

```sh
./install.sh <flags>            # shows what would change; writes nothing
```

The installer finds the harnesses on this machine and links each skill into:

| Folder | Read by |
|---|---|
| `~/.claude/skills` | Claude Code |
| `~/.agents/skills` | Codex CLI, Gemini CLI, Cursor, GitHub Copilot CLI, opencode, labd |

Summarise the dry run for the user in two or three lines. If it lists `left alone` or
`would relink` for anything, tell the user what is there now and ask before going on.

If it stops because a skills folder is itself a symlink, ask the user before changing
anything. That folder belongs to another setup. If they agree, move the old link aside
(`mv ~/.claude/skills ~/.claude/skills.old-link`) and `mkdir ~/.claude/skills`, then run the
dry run again.

Then:

```sh
./install.sh --apply <flags>
```

## 5. Verify

```sh
./install.sh <flags>            # nothing should read "would link", "would relink" or "would remove"
ls ~/.claude/skills ~/.agents/skills 2>/dev/null
```

Expected tags are `ok`, `kept` (a `MEMORY.md` the user already had) and `left alone` (a
real file or folder the installer did not replace, which you reported in step 4). A `missing`
or `found` line under *Profile* is for step 6.

If `--config` was used, run `make check` in the clone to confirm the hooks and status line
work on this machine.

## 6. Profile and persona

```sh
ls ~/.agents/user.md ~/.claude/user.md 2>/dev/null
```

If neither file exists, the user has no profile yet. Tell them you will now ask about 15
short questions to set up their profile and give their agent a name, then do it: read
`skills/setup/profile-me/SKILL.md` in the clone and follow it. Read the file instead of
calling the skill, because skills installed in this session load only in the next one. The
first two questions are the user's name and what they want their agent to be called. If the
user says no, skip to step 7.

Profile-me writes `~/.agents/user.md` and `~/.agents/SOUL.md`. To put them into each agent's
global instructions, run a dry run first:

```sh
./install.sh --profile <flags>
```

Claude Code gets an `@` import in `~/.claude/CLAUDE.md`. Codex, Gemini CLI, Copilot CLI,
opencode and labd get a copy in their own global file, because they do not follow imports
from the home folder. The user's text in those files is kept: the profile goes between two
marker lines at the end, and each changed file is backed up first. Show the user the dry run,
including each `left alone` line and the step it names, then:

```sh
./install.sh --apply --profile <flags>
```

Cursor keeps its User Rules in its settings, not in a file. If the user runs Cursor, tell them
to paste both files into Settings > Rules > User Rules.

## 7. Finish

Tell the user to restart their agent. New skills and instructions load at session start. In
Claude Code they can type `/` to see the skills.

## Updating

```sh
cd ~/.tdl-skills && git pull --ff-only && ./install.sh --apply <same flags as before>
```

After the user edits `~/.agents/user.md` or `SOUL.md`, refresh the copies in each agent's
instructions with:

```sh
~/.tdl-skills/skills/setup/profile-me/scripts/wire-profile.sh --apply
```

It changes nothing else. `./install.sh --apply --profile` also updates the skill links, so without
the other flags of the install it removes the experimental and personal ones.

Skills are symlinked, so a pull updates existing skills straight away. The re-run picks up
skills that were added, renamed or promoted, and removes links to ones that are gone.

## Uninstalling

```sh
./install.sh --uninstall
```

This removes only the links that point into the clone. It leaves `settings.json`, the
profile files and the profile copies in each agent's instructions alone.

## Do not combine install methods

The README also lists the Claude Code plugin marketplace and `npx skills add`. Use one method
per machine. Installing the same skill twice shows it twice.

opencode reads both `~/.claude/skills` and `~/.agents/skills`, so with both installed it lists
each skill twice. If the user runs opencode and Claude Code but none of the other harnesses,
install with `--target claude`, which both of them read.

## Install by hand

For people installing without an agent:

```sh
git clone https://github.com/thedevlabs-io/TDL-skills.git ~/.tdl-skills
cd ~/.tdl-skills
./install.sh                    # dry run: shows what would change
./install.sh --apply            # published skills, into every harness found
```

| Flag | Effect |
|---|---|
| `--experimental` | Also install `experimental/` skills |
| `--personal` | Also install your own skills from a `personal/<group>/<name>/` folder in the clone. Git ignores `personal/` |
| `--config` | Also install the Claude Code config. Read [`global/README.md`](global/README.md) first |
| `--profile` | Also put your profile and persona (`~/.agents/user.md`, `SOUL.md`) into each harness's global instructions, keeping what is already there |
| `--target claude\|agents\|all` | Skip harness detection. `claude` is `~/.claude/skills`; `agents` is `~/.agents/skills` |
| `--uninstall` | Remove only the links that point back at this clone |

Each skill is a symlink, so `git pull` updates it in place. After a pull that adds, renames or
promotes a skill, or after you move the clone, run `./install.sh --apply` again with the same flags.
