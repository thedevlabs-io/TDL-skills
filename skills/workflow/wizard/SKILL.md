---
name: wizard
description: Generate an interactive bash script that walks the user through a multi-step procedure only a human can do in a browser or console. Use when a setup needs several credentials, env values or CI secrets from third-party dashboards (AWS, Firebase, Supabase, Vercel, Cloudflare, Stripe), when submitting to App Store Connect or Play Console, or for a one-off migration or cutover. For a single value, just ask for it. Not for steps the agent can run itself.
---

# Wizard

A **wizard** is a bash script that takes a human through a manual procedure one stage at a
time. It opens each URL, says exactly what to click and copy, captures the values, writes
them where they belong (`.env`, GitHub secrets), confirms before anything irreversible, and
shows how many stages are left. The point is that the procedure gets written down once
instead of re-explained in chat every time.

[template.sh](template.sh) already provides the UX: stage progress, confirmation gates,
cross-platform URL opening, hidden secret entry, idempotent `.env` upserts, `gh secret` and
`gh variable` writes, and a closing summary. **Your job is to scope the procedure and write
its stages.** Never edit the library above the `STAGES` marker in a generated wizard.

A wizard is ephemeral by default: written to a scratch path, run once, and deleted once
The user confirms it finished. Commit it under `scripts/` only when the user wants a repeatable
setup path in the repo.

## 1. Scope the procedure

Read the repo before asking anything:

- **Setup:** `.env.example` and other `.env.*` templates, `README`, `docker-compose*`,
  framework config, `app.json`/`eas.json` for Expo, and `.github/workflows/*` (every
  `secrets.*` and `vars.*` reference is a value the wizard must produce). Real `.env` files
  come back redacted, which is enough: you need the keys, not the values.
- **Migration or cutover:** the current state, the target state, and the irreversible
  actions between them.
- **Store submission:** the version and build number, the artefact (`.ipa`, `.aab`, `.apk`)
  and where it was built, and which track or test group it goes to.

Decide the env file the values belong in (`.env`, `.env.local` for Next.js, and so on) and
run `git check-ignore -q <env file>` from the repo root. If it is not ignored, raise that and
fix it before writing any stage: the wizard creates the file and puts live secrets in it.

Show the user the ordered stages and the values each produces, and let them add, drop or
reorder.

**Done when** every stage is named in order and, for each captured value, you know where
the human finds it, where it is written (`.env`, a GitHub secret, both, or nowhere), and
whether it is secret.

## 2. Map each stage

Write the exact path a human follows: which URL, what to click, where the value appears,
which variable it fills. For example: "Firebase console → Project settings → Service
accounts → Generate new private key". Where you do not know the current UI, check the
provider's docs or say so. Never invent a menu that may not exist.

**Done when** a stranger could follow every stage without asking.

## 3. Write the wizard

Copy `template.sh` to the target path. Replace the example with one `stage` per step, in
dependency order, using the helpers: `stage`, `say`, `step`, `note`, `warn`, `open_url`,
`ask`, `ask_secret`, `write_env`, `set_secret`, `set_var`, `pause`, `confirm`. Set
`TOTAL_STAGES` to the number of stages.

Open the URL before asking for its value. Use `ask_secret` for anything secret. `write_env`
every value that persists, `set_secret` only what CI actually reads, and `confirm` before
any irreversible action. Keep each stage to one task, since each one clears the screen.

## 4. Verify and hand over

- `bash -n <script>`, plus `shellcheck` if installed.
- `chmod +x <script>`.
- Do not run it yourself: it opens browsers and waits for a human. Trace it instead. Every
  value from step 1 is captured and lands where step 1 said, and every `set_secret` name
  matches a `secrets.*` reference in CI exactly.
- Give the user the one command to run it, from the repo root with the env file named, since
  the script writes relative to where it runs: `cd <repo> && ENV_FILE=<file> bash <script>`.
