# Logic prototype

One self-contained HTML file that lets anyone drive a state model by clicking buttons. Use
it when the question is about business rules, state transitions or data shape: the things
that read fine on paper and feel wrong once real cases go through them.

It is one file with nothing to install, so it can go to a client, a designer or a PM as
easily as to an engineer. It speaks their language, not the code's.

If the question is what something should look like, use [UI.md](UI.md).

## Process

1. **State the question.** One paragraph in a visible intro at the top of the page: what
   model, and what you are trying to find out.
2. **Put the logic in a pure module.** One `<script>` block holding a reducer
   (`(state, action) => state`), a state machine with explicit transitions, a few pure
   functions over plain data, or a small class when the logic owns ongoing state. Pick the
   shape that fits the question. It never touches the DOM; the page calls into it. That is
   what lets the validated logic move into the real codebase later.
3. **Build the page.** Plain HTML, CSS and JS inline. No framework, bundler or server. Top
   to bottom:
   - Title and the question from step 1.
   - **Current state** as a readable panel with labelled fields, not raw JSON, re-rendered
     after every click, with the change called out.
   - **Free-play buttons**, one per action, always available, labelled in domain language.
   - **Walkthroughs**, one tab per scenario: a plain description of the situation and what
     to watch for, then its steps as real buttons. Starting a walkthrough resets to a known
     state. Cover the happy path, a tricky edge case, and an attempt at something that
     should be illegal.
   - Clean typography, generous spacing, one accent colour, no animation.
4. **Hand it over.** Open it with `open -a Safari <file>` or send the file. The useful
   moments are "that shouldn't be possible" and "I assumed X would happen": those are bugs
   in the idea. Add actions or scenarios when asked.
5. **Keep the answer.** Move the validated module into the real code, rewritten with tests,
   and record what the prototype settled.

## Avoid

- Tests, a real database, or generality for cases nobody asked about.
- Logic that reaches into the DOM or button handlers. Keep the page a thin shell over a
  pure module.
- Shipping the HTML shell. The module is the part worth keeping.
