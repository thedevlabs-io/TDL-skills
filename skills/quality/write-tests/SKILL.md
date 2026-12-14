---
name: write-tests
description: Add or improve tests for existing code. Use when coverage is low, before refactoring untested code, when a bug slips through, or when asked to "add tests" for a function or module.
---

# Write Tests (for existing code)

`/tdd` is test-*first* for new work (write the failing test, then the code). Use **this**
skill instead when the code **already exists** and you're backfilling coverage - a
different job with its own pitfalls.

## 1. Find the real gaps
Run coverage to see what's untested, but target **uncovered branches and behaviors**, not a
line-count number. List the code's responsibilities and edge cases; those are your tests.

Run the repo's coverage command (e.g. `npm test -- --coverage`, `pytest --cov -q`) and
read the branch report, not just the percentage.

## 2. Test behavior, not implementation
Assert on observable outputs and side effects through the public interface. A good test
**can fail** - if it would pass no matter what the code does, it's worthless. Don't assert
on private internals that a refactor would legitimately change.

## 3. Pick the right level
- **Unit** for pure logic and branching.
- **Integration** for real boundaries (DB, HTTP, filesystem) - don't mock what you can run
  cheaply.
- Reserve **e2e** for critical user journeys.

## 4. Cover the cases that matter
For each unit: happy path, boundary values, error/exception paths, and one realistic edge
case. Prefer a few sharp tests over many shallow ones.

## 5. Reject the common anti-patterns
See [anti-patterns.md](anti-patterns.md). The big ones: tests with no assertions, mocking
the thing under test, snapshotting everything, and time/order-dependent flakiness.

## 6. Verify
All new tests pass; the suite output is pristine. Deliberately break the code under test
once to confirm a test actually fails, then restore it.
