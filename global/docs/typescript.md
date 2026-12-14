# TypeScript / JavaScript / Node Standards

## Language

- **TypeScript by default.** New code is `.ts`/`.tsx` with `strict: true`. Avoid `any`;
  prefer `unknown` + narrowing, generics, or a precise type.
- Prefer `type` aliases and discriminated unions for data shapes; `interface` for object
  contracts meant to be implemented/extended.
- No non-null assertions (`!`) to silence the compiler - handle the null case.
- Prefer `const`; never `var`. Use `readonly` and `as const` where it clarifies intent.
- Use ES modules (`import`/`export`), async/await over raw Promise chains, and optional
  chaining / nullish coalescing (`?.`, `??`).

## Tooling

- **Package manager:** match the repo's lockfile (`pnpm-lock.yaml` → pnpm,
  `package-lock.json` → npm, `yarn.lock` → yarn, `bun.lockb` → bun). Never mix.
- **Lint/format:** ESLint + Prettier (or Biome if the repo uses it). Run the repo's
  scripts (`npm run lint`, `npm run format`) - don't hand-format.
- **Type check:** `tsc --noEmit` (or the repo's `typecheck` script) must pass before done.
- **Runtime:** target the version in `.nvmrc`/`engines`. Use built-in `node:` prefixed
  imports for stdlib.

## Testing

- Use the repo's runner (Vitest preferred for new projects; Jest is common; `node:test`
  for zero-dep). Co-locate as `*.test.ts` or under `__tests__/`.
- Test behavior through the public API, not private internals. Avoid over-mocking; mock
  only at real boundaries (network, fs, clock).
- Use fake timers for time-based logic; never `sleep` in tests.

## Structure & Style

- Small, single-purpose modules. Named exports over default exports.
- Errors: throw `Error` (or a typed subclass) with actionable messages; never throw
  strings. Handle rejected promises. Don't swallow errors.
- Validate external input at the boundary (e.g. `zod`) and derive types from the schema.
- Keep side effects out of module top-level; put them behind functions.

## Common Preferences

- HTTP: native `fetch`. Server: Express/Fastify/Hono per repo. Validation: `zod`.
- ORM/DB: Prisma or Drizzle per repo; always parameterized queries.
- Prefer the platform (Web/Node standard APIs) before reaching for a dependency.
