---
name: architect
description: Sketch two designs for a change as types, signatures and module boundaries, let the user pick one, then implement it and keep it in sync with the sketch. Use for /architect, "architect this" or "design this".
---

# Architect

Decide the shape of the code before you write it.

## 1. Trace

Find every module, data store, API and caller that the change touches. List them with `file:line`.

## 2. Sketch two designs

Write each design as code, not prose: the types, the function signatures and the module boundaries. Leave the function bodies empty. In TypeScript, apply the **typescript-best-practices** skill.

The two designs must differ in structure, for example in which module owns the state or where the boundary sits. Two versions of the same structure with other names do not count.

## 3. Compare

Rate each design on these three tests:

- **One owner.** Each piece of state has exactly one module that writes it.
- **One way.** Each task has exactly one way to do it.
- **Least knowledge.** Callers need to know the least about the internals.

Recommend one design and give the reason. Then stop, and let the user choose. The choice belongs to the user.

## 4. Implement against the sketch

- Build the design that the user chose.
- If the code needs a type or signature that the sketch does not have, stop. Update the sketch, tell the user what changed and why, then continue.
- If the same design needs a second workaround, stop patching. Go back to step 2 with what you learned.

## Large or disputed designs

Offer an independent review. Spawn a subagent with no shared context. Give it the trace and the two sketches, not your recommendation. Do this only when the user agrees, because it adds cost.
