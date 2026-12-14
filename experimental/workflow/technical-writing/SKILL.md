---
name: technical-writing
description: Structure and sentence rules for technical writing, based on Diátaxis, the Google developer style guide, ASD-STE100 and Global English. Use when writing or reviewing docs, RFCs, READMEs, PR descriptions or commit messages.
---

# Technical writing

Write so that a tired engineer understands each sentence on the first read.

This skill covers structure and sentences. The **unslop** skill covers word choice and AI patterns. Apply unslop to every doc and PR description that this skill touches.

If a rule makes a sentence worse, fix the sentence another way or leave it alone.

## 1. Pick one mode per document (Diátaxis)

Do not mix modes in one document. Split the content and link the parts.

- **Tutorial.** The reader learns by doing. Say what the reader will build. Each step produces a visible result, and you say what the reader should see. Keep explanation to one clause and a link.
- **How-to guide.** The reader has a goal. Assume competence and give only actions. Allow forks for different setups. Name the guide by the task.
- **Reference.** The reader looks up a fact. Only describe. Be complete and exact. Mirror the structure of the thing you describe.
- **Explanation.** The reader wants to understand why. Cover one bounded topic: design decisions, history, constraints and alternatives. Opinion is allowed here and in no other mode.

## 2. Talk to the reader (Google developer style)

- Address the reader as "you", in the present tense.
- Write the real symbol, file, flag or command name, not a description of it.
- Use the words a developer says out loud. Define a named pattern on its first use.
- Write instructions as commands. Put the condition before the instruction. Put the common case first.
- Do not write "please", "simply", "easy" or "quickly" in a procedure.
- Do not announce what the next section will say. Do not start two sentences in a row with the same phrase.
- Make link text say where the link goes.
- Make each heading state its point. Use one h1 per page and do not skip heading levels.
- Use numbered lists for sequences and bullets for everything else. Introduce each list with a full sentence. Keep the items parallel.
- Put code in code font. Put UI element names in bold. This is the only bold that is not for emphasis.
- Use serial commas. Do not write "etc.".

## 3. Give one statement at a time (ASD-STE100)

- Write one instruction per sentence and one thought per sentence.
- Split an instruction longer than 20 words. Split any other sentence longer than 25 words.
- Mix sentence lengths. Keep a long sentence if it carries only one thought.
- Put a warning or a condition before the step that it applies to.
- Keep the articles "the" and "a".
- Give each word one meaning. Use one verb for one action.
- Write procedures as commands, never as narration or in the passive.
- Avoid "-ing" forms when a simple verb works.

## 4. Allow only one reading (Global English)

- Put "only" and "not" next to the word that they change.
- Break up long noun strings. Use three nouns in a row at most.
- Make each "it", "they" and "this" point at one obvious noun. Never use "this" or "which" to refer to a whole clause.
- Keep the small structure words, such as "that".
- Repeat the article in a series when it prevents a misread. Make clear which parts "and" or "or" joins.
- Use periods instead of semicolons. Do not use slashes or "(s)". Make the text in parentheses a full grammatical unit.
- Do not use idioms, Latin abbreviations ("e.g.", "i.e.") or metaphors.

## 5. PR descriptions and commit messages

- Apply sections 2 to 4. Section 1 does not apply.
- Write a PR description that a reviewer can read in under one minute. Say what changed and why. Link logs, SHA lists and metric tables. Do not paste them.
- For commit messages, follow the format in the repository's `git log` first.

## 6. Accuracy

- Write real paths.
- Make each count or file-tree claim true at the commit that adds it. Include the command that generates it again.
- Match the indentation of the surrounding code in code snippets.
- Product UI strings are not documentation. Follow the product's copy guidelines for them.
