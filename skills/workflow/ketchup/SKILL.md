---
name: ketchup
description: Catch the user up on what changed in this session since their last message, then list each decision that waits on them with enough detail to decide from the reply alone. Changes nothing. Use when the user says "catch me up", "what did I miss", "where are we" or "what is waiting on me", or comes back after being away. For earlier sessions, use recall.
---

# Ketchup

Catch the user up on what changed since the last message they typed before they asked for this catch-up. Notifications and subagent results are not their messages. Assume the user remembers their last message and nothing after it.

Help the user understand each change, not only its status. Then give each decision that waits on them, with enough detail to decide from this reply alone.

## Rules for this turn

- Do not change anything. Do not edit code, start a job or post anything.
- Collect your own work, the subagent reports and any other messages in this session since the user's last message.
- Check the current state of each PR, CI run and agent that this session touched. Use `gh pr view`, `gh run list` and the agent list.
- Check each number against its source. If you correct a number, say so.

## Voice

- Apply the **unslop** skill.
- Write like one person catching up another: plain words and short sentences.
- Say what changed for the user, not how you did it. Say "the tests pass", not "CI is green".
- Leave out hashes, file paths, commands and test counts unless the user needs one to act.
- Call each PR, branch or agent by a name the user knows, not a label you made up.

## Action items

An action item is a step that only the user can take: a product choice, an approval, an action that cannot be undone, or access that you do not have.

- Include every item that still waits on the user, also items from before their last message.
- Work that you can still do yourself is not an action item.
- Never make up an item to fill the reply.
- For each item, collect its link, what it changes for users, your evidence, its risk and your recommendation. Write "unknown" for a fact you do not have. Leave out links that you do not have.

## Reply

Spend words on the decisions, not on the story.

1. **First sentence.** Say what waits on the user, or say that nothing does. If nothing happened and nothing waits, say so and stop.
2. **What happened.** Show diagrams first, if any help. Then write one bullet for each thing the user asked for: the result, and whether it is done, still running, failed or not checked. Write each bullet as you would say it: "Search was slow because an index was missing", not "Search review: done". Name each bug that you found and fixed. Keep this part under 100 words. Do not mark an item done if it still waits on the user.
3. **What changes for the user.** Up to three lines that change what the user knows or must do. Then one line for the work that you can still do yourself.
4. **Action items.** About 30 words for each item. Never cut an item or replace it with a count or a link to stay short.
   - **One item:** one bullet with the decision, your recommendation, what it changes for users, your evidence and the risk.
   - **Several items with the same decision:** write the decision and your recommendation once. Then give one bullet per item, riskiest first, with its link, what it changes, your evidence and the risk. Give a different recommendation only where it differs.
   - **A choice between options:** give each option with what it gets the user and what it costs. These costs are the risk, so add no separate risk line.
   - Give the risk even when it is low: "Low risk: only the colors change."
   - Say what waiting costs only when it is more than a delay, such as a deadline or lost data.
   - Put a step that must happen first, or a step that cannot be undone, in your recommendation.

## Diagrams

Draw a diagram only when a picture explains faster than sentences: how a system works, a chain of dependent PRs with the state of each, a before and after, or options side by side.

- The terminal does not render Mermaid or images. Draw diagrams as plain text in a code block.
- Use at most six boxes, with at most eight words in each. Write labels as plain words, not tags such as "Tests: pass".
- Do not draw a status list, a list of action items, or boxes with no connections. A Markdown table is not a diagram.
- Do not repeat a fact that the text already gives.
- If the work produced screenshots, give their paths. If a visible change has no screenshot, write "No screenshot yet" and say what changed on screen.
- Never invent a number, and never draw a screen that you did not capture.
