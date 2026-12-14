---
name: mobile-release
description: Cut a mobile app release - bump version and build numbers, build per environment and platform (APK, AAB, IPA), tag the exact commit, and walk through App Store Connect and Play Console. Use when the user asks to "bump to X and build", "build both", "give me the apk/aab/ipa", or asks how to upload or submit to the App Store or Play Store.
argument-hint: <version> <env> <android|ios|both>, or "staging android" for a tester build
---

# Mobile release

Arguments: $ARGUMENTS. A **store release** names a version. It needs the bump on
production, so ask once at the start for the production go unless the request also names
production. A **tester build** (staging, no version) skips the bump, the tag and the store
steps: run steps 1 and 3 only, from `origin/staging`. If you started this skill yourself, and
the user did not type `/mobile-release` or clearly ask for a release or a build, show the plan
and wait for the user's go before you merge, tag or build anything.

Read the repo's `## Mobile release` section in `CLAUDE.md`, `AGENTS.md`, `CLAUDE.local.md`
or `docs/release.md`. It must state: where the version and build number live per platform,
the build command per environment and platform, the artefact folder and naming, how the
environment is selected, the **Apple team ID and who owns it**, the keystore path (path
only), the tag format, the order relative to backend releases, and the store app IDs. If
any of it is missing, find it in the build scripts and config and agree a draft with the user.
Do not guess.

## Signing guard

The team that signs is the one in the build config, not the one Xcode happens to be signed
into. Before building, read `DEVELOPMENT_TEAM` from the `.pbxproj`, `teamID` from the export
options plist, and any fastlane or EAS credentials, and check they all match the section.
After building, confirm with `codesign -dv --verbose=4` on the app inside the IPA
(`TeamIdentifier`).

If any of them is a team your standards or memory files tie to one owner (a client's team,
say), the repo's GitHub owner must be that owner; otherwise stop and ask, and no AFK go
covers it. The same goes for that owner's accounts and keystores.

## 1. Make sure the build will contain everything

`git fetch -q origin`. Every PR meant for this release is merged, and the backend it talks
to is already released (`/release-status`). List what the build contains since the last tag
for that platform; the user asks "is this the latest?" otherwise.

## 2. Bump (store release only)

On a `chore/release-<version>` branch off `develop`, bump the version and build numbers in
every place the section lists. iOS and Android build numbers are independent, and a build
number App Store Connect has already seen can't be reused. Take it through `/release` to
the environment branch the store build comes from (usually `production`), so it gets the
local CI, the review and the promotion.

## 3. Build

From a clean worktree at `origin/<environment branch>`, run the section's build command per
environment and platform. Then check:
- the artefact's version and build number match the bump
- the bundle points only at the target environment's backend; a mixed bundle has shipped
  before
- the artefact sits where the section says, with its name

Report each artefact path and size.

## 4. Tag (store release only)

An annotated tag on the exact commit built, in the section's format (for example
`android/v<ver>+<code>`, `ios/v<ver>+<build>`), pushed to origin.

## 5. Store steps (store release only)

Uploading and submitting are the user's. Give the exact steps for this upload, checked
against the current Apple and Google docs, or generate a `/wizard` when there are several.
Before submitting, check the usual causes of rejection or delay:

- **iOS:** upload through Transporter or Xcode Organizer (App Store Connect has no web
  upload). "What's New" text is filled in for every localisation. In-app purchases and
  subscriptions are attached to this version. The Paid Apps agreement, tax and banking are
  active. A rejected build needs a new build number.
- **Android:** the AAB is signed with the upload key. The right track (internal, closed or
  production) and its testers are set. A first upload is needed before subscriptions can be
  configured.

## 6. Report

Version and build per platform, artefact paths, tags pushed, and the store steps left for
The user. Old artefacts can go with `/cleanup builds` once the store has the build.
