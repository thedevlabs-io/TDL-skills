---
name: prototype
description: Build throwaway prototypes that answer a design question before real code is written. Use when the user asks for several layouts, mocks or design variants ("build 5 layouts in HTML"), wants to compare UI options for a page, or wants to check whether a state model or flow feels right by clicking through it.
---

# Prototype

A prototype is **throwaway code that answers one question**. The question decides its shape.

## Pick a branch

- **"What should this look like?"** → [UI.md](UI.md). Several structurally different
  variants, switchable in the browser.
- **"Does this logic or state model hold up?"** → [LOGIC.md](LOGIC.md). One HTML file with
  buttons that drive the model through awkward cases.

The two produce different artefacts, so a wrong pick wastes the run. If the question is
ambiguous and the user is away, pick by the surrounding code (a page or component means UI,
a backend module means logic) and state the assumption at the top of the prototype.

## Rules for both

1. **Throwaway, and named as such.** Put it next to what it prototypes, with `prototype`
   in the file or route name so nobody mistakes it for production.
2. **One command to run.** A UI prototype starts from the project's task runner; a
   standalone or logic prototype is one HTML file opened with `open -a Safari <file>`.
3. **No persistence.** State lives in memory unless persistence is the question, and then
   it uses a scratch store named so it is obviously safe to wipe.
4. **No polish.** No tests, no error handling beyond what keeps it running, no
   abstractions. The goal is to learn fast.
5. **Show the state.** After every action or variant switch, render the state that changed.
6. **Keep the answer, drop the prototype.** Once a variant or model wins, record which one
   and why (in the PR, the issue, or `docs/JOURNAL.md`), rebuild the winner properly in the
   real code, and keep the prototype off `develop` and `main`. If it is worth keeping as
   evidence, push it to a `chore/prototype-<name>` branch.
