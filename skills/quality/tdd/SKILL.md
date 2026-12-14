---
name: tdd
description: Write a failing test first, then the smallest fix or feature that makes it pass, with a strict limit on test count. Use when the user asks for TDD, a failing test first, or a regression test.
---

# TDD

Prove the behavior with as few tests as possible. One good test that fails first is the goal. Extra tests are not.

## Test budget

- **Bug fix:** one test that reproduces the bug.
- **Feature:** one test for each behavior the user asked for. Start with the main path.
- Do not write tests for edge cases, error paths or sibling cases that the user did not ask for. List them in the report instead, and let the user choose.
- Do not test what the compiler, the type system or the framework already checks.

## Steps

1. **State the behavior.** Write one sentence: the input, the expected result, and, for a bug, the current result.
2. **Find the existing test.** Use the test file, helpers and style that the code already uses. Do not add a new test framework, a new fixture file or a new helper for one test.
3. **Write the test.** Assert the behavior the user sees, not the internal steps. Use real code. Mock only external services that cannot run locally.
4. **Run it and see it fail.** Confirm that it fails for the reason in step 1. If it passes, or fails for another reason, fix the test before you touch the code.
5. **Make it pass.** Write the smallest code change that passes the test. Do not refactor code outside the change.
6. **Run it again.** Run the new test and the other tests in the same file.

## When to skip the test

Skip the new test if it needs one of these:

- a large new setup, such as a database, a browser or a service that the repository does not already run in tests
- mocks for most of the code under test
- timing or global state that makes it flaky
- production-only data

Then verify with the closest cheap check, such as a script or a command that reproduces the bug, and say so in the report. No test is better than a bad test.

## Rules

- Never change a test to match wrong code.
- Never weaken an existing assertion unless the expected behavior changed. If it changed, say why.

## Report

Keep it to these lines:

- **Failed before:** the test name and the failure message.
- **Passes after:** the test command and the result.
- **Not tested:** the cases you left out, if any.
