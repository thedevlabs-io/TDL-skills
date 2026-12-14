---
name: publish
description: Release a versioned package or extension - work out which artefacts changed since their last tag, bump, package, hand over the publish step, tag, and update the repos that pin it. Use for npm packages, CLIs, VS Code extensions (.vsix) and submodule pins, when the user asks to "give me the vsix", "publish the cli", "tag vX", "bump the pin", or "which packages need publishing?".
argument-hint: optional - artefact and version, e.g. "cli 0.9.0"; with none, only reports what changed
---

# Publish

Arguments: $ARGUMENTS. With no artefact named, run step 1 only and stop. Publishing needs
the bump on production, so when an artefact is named, ask once at the start for the
production go unless the request already gives it. If you started this skill yourself, and
the user did not type `/publish` or clearly ask to publish, show the plan and wait for the
user's go before you merge, tag or publish anything.

Read the repo's `## Publish` section in `CLAUDE.md`, `AGENTS.md` or `CLAUDE.local.md`. It
must state, per artefact: its source paths, version files and changelog, the package and
publish commands, who runs the publish step (npm 2FA and Marketplace uploads are the user's),
the files the artefact must contain, the tag format, whether a GitHub release is made, and
which other repos pin it and how. If it is missing, draft it from `package.json` scripts,
the changelog and the tag history, and agree it with the user first.

## 1. What needs publishing

`git fetch -q --prune --tags origin`. For each artefact, find its last tag on the released
branch (`git describe --tags --match '<pattern>' --abbrev=0 origin/production`), then
`git log --oneline <tag>..origin/production -- <source paths>`. Report which artefacts
changed and whether a server they talk to must ship first.

## 2. Bump

On a `chore/release-<artefact>-<version>` branch off `develop`, bump with the package
manager so the lockfile follows: `npm version <version> --no-git-tag-version`, adding
`-w <workspace>` in a monorepo. Move the changelog's `Unreleased` entries under the new
version with today's date. Then take it through `/release` to production, which runs the
local CI, the review and the promotion.

## 3. Package

From a clean worktree at the released commit (`origin/production`, or the branch the
section names), with submodules initialised (`git submodule update --init`), run the
package command. Check the artefact: the version inside it, and every file the section
lists as required. An extension once shipped unstyled because a submodule was missing.
Copy it where the section says and give the path.

## 4. Publish and verify

Give the user the exact publish command or upload step when it is theirs; run it yourself only
where the section says the agent may. Then verify from the outside: `npm view <pkg> version
dist-tags --prefer-online`, a clean install in a temp folder running `--version`, or the
Marketplace listing's version.

## 5. Tag

Make an annotated tag on the published commit in the section's format, and push it. Create
a GitHub release only if the section says the repo makes them.

## 6. Update the pins

For each consuming repo the section lists, on a branch off `develop`:
- **Submodule:** `git -C <sub> fetch origin && git -C <sub> checkout <published sha> && git add <sub>`,
  then commit with the `git diff --cached --submodule=log` summary in the body.
- **Package dependency:** `npm install <pkg>@<version>`.

Then hand that repo to `/release`.
