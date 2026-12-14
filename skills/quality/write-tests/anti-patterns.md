# Testing anti-patterns to reject

## Tests that can't fail
- **No assertions** - calls the code and asserts nothing (or only that it "didn't throw").
- **Tautologies** - asserting a mock returns what you told it to return.
- **Asserting on mocks instead of behavior** - verifying a mock was called, when you could
  assert on the real output.

## Over-mocking
- **Mocking the unit under test** or its core collaborators, so the test proves nothing
  about real behavior.
- Mocking things that are cheap to run for real (pure functions, in-memory stores).
- Brittle mocks coupled to implementation detail that break on every refactor.
- **Incomplete mocks** - mocking only the fields your test touches. Downstream code that
  reads an omitted field fails silently; mirror the real response shape completely.
- **Mocking without understanding** - mocking a method whose side effect the test depends
  on. Run against the real implementation first, then mock minimally at the slow/external
  boundary.

## Test scaffolding leaking into production
- **Test-only methods on production classes** (`destroy()`, `reset()`, setters used by no
  caller but tests) - move them to test utilities/factories.

## Testing the wrong thing
- **Implementation-coupled tests** - asserting on private state/method call order rather
  than observable outcomes.
- **Snapshot-everything** - giant snapshots nobody reads; they get blindly re-approved and
  catch nothing.

## Flakiness
- **Time-dependent** - real `sleep`, `Date.now()`/wall-clock without fake timers.
- **Order-dependent** - tests that pass only in a certain order or share mutable state.
- **Network/externally dependent** - hitting real external services in unit/integration
  runs.

## Coverage theater
- Chasing a coverage % by testing trivial getters while real branches stay uncovered.
- One test asserting many unrelated things, so a failure doesn't localize the cause.
