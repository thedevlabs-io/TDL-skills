# Commands

Every command can be typed as `/name`, and most also start when you say the thing in the
"Or just say" column. Arguments are optional unless shown in angle brackets.

## Shipping

| Type | What it does | Or just say |
|---|---|---|
| `/release` | Merge the current PR and promote it up to staging, deploying and checking each step; add `production` to go all the way | "merge and release", "release to production" |
| `/release staging` | Same, stopping at staging | "release to staging" |
| `/release production <repo> <repo>` | Release several repos, in the order their docs give | "release everything to production" |
| `/release-status` | What's merged, waiting and live per environment. Changes nothing | "is it released?", "everything live?" |
| `/release-status everything` | The same for every repo in the current workspace folder | "anything waiting to release?" |
| `/publish` | Which packages or extensions changed since their last tag. Changes nothing | "which packages need publishing?" |
| `/publish cli 0.9.0` | Bump, package, hand you the publish command, tag, update the pins | "publish the cli", "give me the vsix" |
| `/mobile-release 2.5.7 production both` | Bump, release, build APK/AAB/IPA, tag, then store steps | "bump to 2.5.7 and build both" |
| `/mobile-release staging android` | A tester APK from staging: no bump, tag or store steps | "give me a staging apk" |

A release request is the go for every environment up to the one it names. Production, and
any step a repo marks as gated, runs only when the request or a message in the
conversation names it, for example "I'm AFK, release everything to production once the
review is clean". A plain "don't wait for me" stops before production. When the agent starts
`/release`, `/publish` or `/mobile-release` on its own, it shows the plan and waits for your
go before it merges, tags or deploys anything.

## Housekeeping

| Type | What it does | Or just say |
|---|---|---|
| `/cleanup` | Remove merged worktrees and branches; keeps anything unmerged, unpushed or uncommitted, and asks before touching other sessions' work or remote branches | "delete everything merged" |
| `/cleanup builds` | Move old build output to the Trash, keeping anything newer than its platform's last tag | "free up disk" |
| `/handoff` | Write this session to `~/.claude/handoffs/` with a one-line resume prompt | "write this down so I can come back" |
| `/handoff resume` | Pick up the newest handoff for this repo, or rebuild the last week's context from session history when there is none | "continue where we left off" |
| `/handoff <session id>` | Rebuild one earlier session's state and carry on | "finish what was pending in claude --resume <id>" |
| `/ketchup` | What happened since your last message, plus only the decisions waiting on you. Changes nothing | "catch me up", "what did I miss?" |
| `/ship-pr` | Commit, push the branch and open a pull request, then give the URL | "ship it", "raise a PR" |

## Building

| Type | What it does | Or just say |
|---|---|---|
| `/prototype` | 3 structurally different UI variants, or a clickable logic demo | "build 5 layouts in HTML" |
| `/wizard` | A script that walks you through dashboard, credential or store steps | "walk me through setting up Firebase" |
| `/debug-methodically` | Feedback loop first, then ranked hypotheses | "why is this failing?" |
| `/plan` | A plan to agree before any code | "plan this" |
| `/build <scope>` | Implementer and reviewer agents work through a scope | (type it; it never starts on its own) |
| `/tdd` | Strict red → green → refactor | "do this TDD" |
| `/write-tests` | Tests for code that already exists | "add tests for this" |
| `/yagni` | Find speculative code in a diff | "is this over-engineered?" |
| `/review` | Review the current diff, or a range, before it becomes a PR. Changes nothing | "review my changes" |
| `/correct` | Find mistakes agents keep repeating here, propose a check for each, and build the ones you approve | (type it; it never starts on its own) |

## Talking to people

| Type | What it does | Or just say |
|---|---|---|
| `/unslop <file>` | Strip AI tells from text that already exists | "unslop this" |

## Per-repo setup the shipping commands read

Each repo's `CLAUDE.md` carries the facts that differ between repos. The first time a
command finds a section missing, it drafts one from the repo and asks you to agree it.

- `## Release`: branch chain, local CI, deploy and verify commands, which steps need your
  go. Template in `skills/shipping/release/RELEASE-SECTION.md`. For a client repo it can live in the
  uncommitted `CLAUDE.local.md` instead.
- `## Publish`: version files, package and publish commands, tag format, pinning repos.
- `## Mobile release`: version locations, build commands, Apple team, tag format.
