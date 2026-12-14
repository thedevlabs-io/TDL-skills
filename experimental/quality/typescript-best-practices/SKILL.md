---
name: typescript-best-practices
description: Type-safety rules for TypeScript. Use when writing, editing or reviewing .ts or .tsx files.
paths: ["**/*.ts", "**/*.tsx"]
---

# TypeScript best practices

When a rule conflicts with a convention that the repository already uses, follow the repository and say so. Examples for each rule are in `references/patterns.md`.

## Model the data

1. **Discriminated unions.** Model each variant with a `kind` literal. Do not use one object with many optional fields, because it allows states that cannot exist.
2. **Branded types.** Brand IDs and other primitives that are easy to mix up: `string & { readonly __brand: "AgentId" }`. Create a brand only through a type guard or a schema that checks the value. Never create one with `as`.
3. **Constructive types, only where needed.** Start with the simplest type, such as `T[]`. Change it to a stronger type, such as `[T, ...T[]]` for a non-empty list, only when the loose type forces a `!`, a cast or a "cannot happen" throw.
4. **Derived types.** Before you declare a new interface, try to derive it with `Pick`, `Omit`, `Parameters`, `ReturnType`, `Awaited` or `typeof`.

## Validate at the boundary

5. **`unknown` for external data.** Type data from the network, files, storage and user input as `unknown`. Never use `any`.
6. **Parse once, where the data enters.** Convert external data into a named domain type at the boundary. Code inside the boundary trusts that type. `Record<string, unknown>` and its equivalents must not pass the boundary.
7. **Schemas before hand-written guards.** If the repository has a runtime schema library, such as Zod, define the schema and infer the type from it with `z.infer`. Write a guard by hand only when no schema library exists.

## Narrow, do not cast

8. **No `as` casts.** A cast tells the compiler to skip its check, so a wrong cast fails only at runtime. Use `as` only on a value that you validated on the previous line.
9. **`satisfies` instead of `as` for literals.** `satisfies` checks the value against the type and keeps the literal types.
10. **Narrowing order.** Prefer the first method that works:
    1. a `switch` on the discriminant
    2. the `in` operator
    3. `typeof` or `instanceof`
    4. a user-defined type guard
11. **Honest type guards.** A guard must check every property that its return type claims. A guard that does not check is worse than `as`, because its name says the value is safe. Name guards `isX` or `hasX`.
12. **Exhaustive switches.** In the `default` branch, assign the value to `never`. Then the compiler shows an error when someone adds a variant. Use the repository's `assertNever` helper if one exists.

## Functions and runtime

13. **Object arguments.** Functions with more than two parameters take one object, so each argument has a name at the call site. Use positional parameters on hot paths, such as per-frame render code, tokenizers and parsers.
14. **Real tests.** Do not mock code that can run in the test. Mock only external services that cannot run locally.
15. **Structured logs.** Use the repository's logger with enough context to find the event from an ID. Do not leave `console.log` in shipped code.
