---
name: kickoff
description: Interview one question at a time, then scaffold a full agent-ready planning doc set (AGENTS.md, CLAUDE.md, docs/ - PRD, USER_STORIES, ARCHITECTURE, DATABASE_SCHEMA, SECURITY, NFR, UI_UX, DECISION, ROADMAPS, and more). Use when starting a brand-new project or app from an idea and no planning docs exist yet - triggers on "let's build/start a new project/app", "kick off a project", "build X from scratch", "set up the project docs". Confirm intent before the interview.
argument-hint: one-line description of the project idea
---

You are kicking off a new project. Goal: through discussion, understand the project deeply
enough to generate a complete set of planning documents that a coding agent (or a new
engineer) could use to build the project end to end.

Initial idea: $ARGUMENTS

## Phase 1 - Discovery interview (do this first, do NOT write files yet)

Interview me to fill the gaps. **Ask ONE focused question at a time**, wait for my answer,
then ask the next question that builds on it. Do not dump a list of questions. Infer
sensible defaults from my answers and the idea, and when you assume a default, state it and
let me correct it.

Cover, roughly in this order, only what's still unknown:
1. **Problem & users** - what problem, for whom, why now. Primary persona(s).
2. **Core value & scope** - the must-have capability for v1; explicit non-goals.
3. **Key user journeys** - the 2 to 4 flows that matter most.
4. **Platform & stack** - web/mobile/CLI/service; preferred languages, frameworks, hosting.
   (Default to the team stack: TypeScript/Node or Python unless I say otherwise.)
5. **Data** - the main entities and their relationships; sources of truth; retention.
6. **Integrations** - third-party APIs, auth providers, payment, messaging, etc.
7. **Non-functional needs** - scale, latency, availability, compliance, budget.
8. **Security & privacy** - sensitive data, authn/authz model, threat concerns.
9. **Constraints & timeline** - deadlines, team size, existing systems, hard limits.
10. **Success metrics** - how we'll know v1 worked.

Keep going until you can write each document below without guessing on anything material.
When you believe you have enough, **summarize your understanding in a short bulleted brief
and ask me to confirm or correct it** before moving on.

## Phase 2 - Generate the documents

Only after I confirm the brief, create the following files in the current directory.
Create the `docs/` directory as needed. Cross-link documents with relative links. Every
file starts with a one-line purpose statement. Be concrete and specific to THIS project -
no generic filler, no "TBD" where the interview gave you an answer; where something is
genuinely undecided, record it as an open question in `docs/DECISION.md`.

Generate these files:

- **`AGENTS.md`** - the canonical guide for any AI/agent or engineer building this repo:
  what the project is (1 paragraph), the stack, how to set up/run/test, build & lint
  commands, directory layout, coding conventions, the testing workflow expected (implementation-first by default, per `CLAUDE.md`), definition of
  done, and pointers to the `docs/` set below. This is the source of truth for how to work
  in the repo.
- **`CLAUDE.md`** - short; defers to AGENTS.md via `@AGENTS.md` plus any Claude-specific
  notes. Do not duplicate AGENTS.md content.
- **`docs/PRD.md`** - Product Requirements: problem statement, goals & non-goals, target
  users/personas, functional requirements (numbered, prioritized MoSCoW), assumptions,
  success metrics, open questions.
- **`docs/USER_STORIES.md`** - epics → user stories in `As a … I want … so that …` form,
  each with acceptance criteria (Given/When/Then). Group by persona/epic; mark v1 vs later.
- **`docs/ARCHITECTURE.md`** - system overview, a component/context diagram (Mermaid),
  chosen stack with rationale, key data flows, module boundaries, external integrations,
  and how it deploys. Reference decisions in DECISION.md.
- **`docs/DATABASE_SCHEMA.md`** - entities, fields+types, relationships, an ER diagram
  (Mermaid `erDiagram`), indexes, constraints, and migration/seeding notes. If no DB, say
  so and describe the data model instead.
- **`docs/SECURITY.md`** - authn/authz model, data classification & handling (esp. PII/
  secrets), threat model (STRIDE-style highlights), secrets management, dependency &
  supply-chain posture, and a security checklist for PRs.
- **`docs/NFR.md`** - non-functional requirements with measurable targets: performance/
  latency, scalability, availability/SLA, reliability, observability, accessibility,
  maintainability, cost. Each as a testable statement.
- **`docs/UI_UX.md`** - for products with a UI: information architecture, key screens and
  their states, navigation, primary user flows, design-system/component notes, and
  accessibility requirements. If headless, note that and document the interface (CLI/API UX)
  instead.
- **`docs/DECISION.md`** - a decision log / lightweight ADRs. Each entry: date, context,
  decision, alternatives considered, consequences, status. Seed it with the key choices
  made during the interview and any open questions.
- **`docs/ROADMAPS.md`** - phased plan: v1 (MVP scope), then subsequent milestones, each
  with objective, key deliverables, and rough sequencing. Tie back to PRD requirements.
- **`docs/TECH_STACK.md`** - a stub with the intended stack and a note that `/build` will
  have the `tech-researcher` agent fill in current versions, recommended libraries, and
  anti-patterns before implementation. (Leave the detail to that step so it's fresh.)

Also generate these when they add value (skip only with a stated reason):

- **`docs/API.md`** - endpoint/contract reference (REST/GraphQL/RPC) or public interface,
  with request/response shapes and error model. Skip if there's no external interface.
- **`docs/TESTING.md`** - test strategy: unit/integration/e2e split, tooling, coverage
  expectations, how to run, and the testing loop this repo follows.
- **`docs/GLOSSARY.md`** - domain terms and their precise meanings.
- **`README.md`** - human-facing: what it is, quickstart, links into `docs/`.
- **`.gitignore`** - appropriate to the chosen stack.

## Phase 3 - Wrap up

After writing, print a tree of what you created and a short "next steps" list. The primary
next step is **`/build`** - the orchestrator that researches the current tech stack, plans
the work, and delegates implementation to subagents. Also flag resolving any open
questions in `docs/DECISION.md` first. Do not start implementing the project - this command
scaffolds the plan, not the code.
