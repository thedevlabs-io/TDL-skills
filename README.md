# TDL-skills

Agent skills from [thedevlabs.io](https://thedevlabs.io) for planning, testing, reviewing and
shipping code. Each skill is a folder with a `SKILL.md` in the
[agentskills.io](https://agentskills.io/specification) format, so the same files work in Claude
Code, Codex CLI, Gemini CLI, Cursor, GitHub Copilot CLI, opencode and labd.

## Install

Paste this into your agent:

```
Install TDL-skills on this machine by following https://github.com/thedevlabs-io/TDL-skills/blob/main/INSTALL.md
```

It asks which skills you want, shows a dry run, then installs and checks the result.

Or pick one of these. Use one method per machine, or every skill shows up twice.

| Method | Command |
|---|---|
| [skills.sh](https://skills.sh), any harness | `npx skills add thedevlabs-io/TDL-skills`. It lists both tiers; pick with `--skill` |
| Claude Code plugin | `/plugin marketplace add thedevlabs-io/TDL-skills`, then `/plugin install tdl-skills@tdl-skills`. Add `tdl-skills-experimental@tdl-skills` for the experimental tier |
| By hand, with hooks and config | [INSTALL.md](INSTALL.md#install-by-hand) |

## Skills

Type `/<name>`, or describe the task and the agent picks the skill. *Slash only* skills run
only when you type them, because they commit, open PRs or rewrite config.
[`docs/COMMANDS.md`](docs/COMMANDS.md) has example arguments.

### Published

Used on real work. They change only with a [changelog](CHANGELOG.md) entry.

| Group | Skill | For |
|---|---|---|
| planning | `kickoff` | Interview, then scaffold the planning docs for a new project |
| | `plan` | An implementation plan to agree before any code |
| | `build` | Drive subagents through a scope of work. *Slash only* |
| | `prototype` | Throwaway UI variants or a clickable logic demo |
| quality | `tdd` | Failing test first, then the smallest change that passes it |
| | `write-tests` | Tests for code that already exists |
| | `review` | Review a diff for correctness and design |
| | `debug-methodically` | Feedback loop first, then ranked hypotheses |
| | `yagni` | Strip speculative code out of a change |
| | `dependency-security-audit` | Vulnerable, outdated and risky dependencies |
| | `correct` | Turn repeated agent mistakes into checks. *Slash only* |
| shipping | `ship-pr` | Commit, push and open a pull request |
| | `release` | Promote through a branch chain, deploying and verifying each step |
| | `release-status` | What is merged, waiting and live per environment |
| | `publish` | Bump, package, tag and re-pin a package or extension |
| | `mobile-release` | Version bump, APK/AAB/IPA builds and store steps |
| | `cleanup` | Remove merged worktrees, branches and stale builds |
| workflow | `handoff` | Write the session down for a fresh session to resume |
| | `ketchup` | What changed since your last message, and the decisions waiting on you |
| | `caveman` | Shorter replies for the rest of the session |
| | `unslop` | Edit prose so it reads like a person wrote it |
| | `wizard` | A bash script that walks you through browser and console steps |
| setup | `profile-me` | Interview you, then write your profile and your agent's persona into every harness. *Slash only* |

### Experimental

In progress. They may change, be renamed or be dropped, and install only when you ask for them.

| Group | Skill | For |
|---|---|---|
| planning | `architect` | Sketch two designs as types and boundaries, then build the one you pick |
| | `reframe` | The expert terms for what you are building |
| | `sharpen` | Rewrite a prompt to ask for deeper work, not more work |
| quality | `blast-radius` | What a change can break outside its diff, proved by running code |
| | `typescript-best-practices` | Type-safety rules, loaded for `.ts` and `.tsx` files |
| shipping | `local-ci` | Run one CI job locally on the base plus reviewed PR heads, then merge |
| workflow | `recall` | Rebuild recent context from transcripts, git and trackers |
| | `session-cost` | What a conversation cost at API prices, and what it did |
| | `show-me-your-work` | A decision log for long or unattended runs |
| | `teach` | Explain a body of work until you understand it |
| | `technical-writing` | Structure and sentence rules for docs, RFCs and PRs |
| setup | `automate-me` | Turn your working style into `CLAUDE.md` rules. *Slash only* |
| | `upstream-watch` | Audit the skill repos we learn from for changes since their last audit |
| content | `motion-graphics` | Kinetic titles and UI motion. Needs Palmier Pro |

## Also in this repo

| Folder | What it is |
|---|---|
| [`global/`](global/README.md) | An opinionated Claude Code config. Installed only with `--config` |
| [`agents/`](agents/) | Claude Code subagents: implementer, code-reviewer, debugger, tech-researcher |
| [`hooks/`](hooks/README.md) | Safety hooks (no `.env` reads, no `--no-verify`, no force-push to `main`) and format after edit |
| [`profile/`](profile/) | Templates for your profile and persona, which `profile-me` fills in |

To add or change a skill, read [`AGENTS.md`](AGENTS.md).

## Credits

- `prototype` and `wizard` are adapted from [mattpocock/skills](https://github.com/mattpocock/skills)
  (MIT). `debug-methodically` draws on its `diagnosing-bugs`, and the plugin manifest follows its layout.
- `correct` is adapted from [pstack](https://github.com/cursor/plugins/tree/0317eb8/pstack) by
  Lauren Tan (MIT). The resume steps in `handoff` and the `code-reviewer` review lens draw on it.
- `motion-graphics` is Palmier's, from [palmier-io/palmier-skills](https://github.com/palmier-io/palmier-skills)
  (Apache-2.0), unchanged apart from an attribution note.

Each adapted skill keeps its upstream licence in its folder.

## Licence

[MIT](LICENSE). Star the repo if it helps.
