---
name: sharpen
description: Rewrite a task prompt so that it asks for deeper work, not more work, with better sources, methods and proof for the same result. Returns the new prompt and does not run it. Use when the user says "sharpen this", "make this prompt better" or "how would an expert do this task", or wants a prompt checked before handing it to an agent.
---

# Sharpen

The task is the prompt that came with the request, such as the text after `/sharpen`. If there is none, the task is the user's last request before this one.

Make the task deeper, not bigger. Deeper means better sources, better methods or stronger proof for the same result. Bigger means more features, files or scope. Reject every change that makes the task bigger.

## 1. Look before you answer

Read the code, the data and the tools that the task touches. Your answers in step 2 must name things that exist in this project or that the user can get. Do not give generic advice.

## 2. Answer four questions

Give one to three short lines for each question.

1. **What would an expert in this field do here that the task does not ask for?**
2. **What primary source would the expert start from?** Name it instead of the summary, the report or the digested input that the task uses. Examples are raw logs, the production data, the source code of a dependency and the original spec.
3. **Which methods and tools would the expert use?** Name the specific tool or command.
4. **What proves the result is right, other than the user's or Claude's opinion?** Examples are a test, a benchmark, a diff against a baseline and a check by a third party.

## 3. Rewrite the prompt

Write the new prompt in a code block, so that the user can copy it. The prompt must:

- ask for the result from step 2 and the proof from question 4
- tell the agent to build a quick prototype for each choice that an experiment can settle, and to recommend an option based on what it observed
- list the product and preference choices that no experiment can settle, and leave them for the user

## 4. Stop

Do not start the task. The user decides whether to run the new prompt.
