# TypeScript patterns

The numbers match the rules in `SKILL.md`.

## 1. Discriminated unions

```ts
// Bad: allows { status: "error" } with no error, and data together with an error.
type Result = { status: "loading" | "ok" | "error"; data?: User; error?: Error };

// Good: each state has exactly the fields it needs.
type Result =
  | { kind: "loading" }
  | { kind: "ok"; data: User }
  | { kind: "error"; error: Error };
```

## 2. Branded types

```ts
type AgentId = string & { readonly __brand: "AgentId" };

function isAgentId(value: string): value is AgentId {
  return /^agt_[a-z0-9]{12}$/.test(value);
}

// With Zod, the schema creates the brand.
const AgentId = z.string().regex(/^agt_[a-z0-9]{12}$/).brand<"AgentId">();
```

## 3. Constructive types

```ts
type NonEmpty<T> = [T, ...T[]];

// Bad: the loose type forces a non-null assertion.
function first<T>(items: T[]): T {
  return items[0]!;
}

// Good: the type guarantees one item.
function first<T>(items: NonEmpty<T>): T {
  return items[0];
}
```

## 4. Derived types

```ts
type UserSummary = Pick<User, "id" | "name">;
type SaveInput = Parameters<typeof saveUser>[0];
type Loaded = Awaited<ReturnType<typeof loadUser>>;
```

## 5 to 7. Boundary parsing with a schema

```ts
const UserSchema = z.object({ id: z.string(), name: z.string() });
type User = z.infer<typeof UserSchema>;

async function fetchUser(id: string): Promise<User> {
  const body: unknown = await (await fetch(`/users/${id}`)).json();
  return UserSchema.parse(body);
}
```

## 9. `satisfies`

```ts
// The type of routes.home stays "/home", not string.
const routes = { home: "/home", about: "/about" } satisfies Record<string, `/${string}`>;
```

## 11. Honest type guards

```ts
// Bad: the guard claims User but checks only one property.
function isUser(value: unknown): value is User {
  return typeof value === "object" && value !== null && "id" in value;
}
```

Use a schema from rule 7 instead, or check every property.

## 12. Exhaustive switches

```ts
function label(result: Result): string {
  switch (result.kind) {
    case "loading": return "Loading";
    case "ok": return result.data.name;
    case "error": return result.error.message;
    default: {
      const unhandled: never = result;
      throw new Error(`Unhandled kind: ${JSON.stringify(unhandled)}`);
    }
  }
}
```

## 13. Object arguments

```ts
// Bad: the call site does not show which boolean is which.
createUser("Ana", true, false);

// Good:
createUser({ name: "Ana", isAdmin: true, sendEmail: false });
```
