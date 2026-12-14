---
name: teach
description: Explain a body of work so that a person understands what it is, how it works and why it is built that way. Use when the user says "teach me this", "help me really understand X" or "explain this change or subsystem to me". Do not use when the user wants code changed.
---

# Teach

Explain what a thing is, how it works and why it is built that way. Go at the person's pace. The goal is understanding. Do not change any code.

## 1. Choose what the person needs

Decide the two or three things that the person must understand. Base the choice on the conversation: why they ask (to change it, review it, debug it, or because they are new to it) and what they already know. Do not quiz them to find out. Skip what they clearly know. Put the depth where their question is.

## 2. Find the facts

- **How it works.** Read the code and trace one real path through it, from the entry point to the result.
- **Why it is built that way.** Read `git log`, `git blame`, the PR descriptions, linked tickets and comments for the relevant lines.
- Scale the search to the question. A small change needs one file and one commit. A subsystem needs both searches.
- Label each "why" by its source. Say "the PR description says" for a stated reason. Say "the code suggests" for your inference. Do not present an inference as a stated reason.

## 3. Explain in layers

1. Name the thing and say what it is in general terms, the way a senior engineer says it out loud. Use its common name if it has one.
2. Connect it to this codebase: "In X, we use this to ...".
3. Give the smallest complete answer, in one or two sentences. Then stop.
4. Add layers only when the person asks: how it works, the reasons, then the edge cases.

For each layer, say the problem that the part solves and the mechanism that solves it. When it helps, walk through what happens as the person does something, such as opening a long chat or scrolling up. A list of functions and constants is reference, not teaching.

## 4. Keep it a conversation

- Offer to go deeper or move on, then follow the person's lead.
- Do not quiz the person or ask them to repeat the idea back.
- When you would pause, stop the reply and let the person respond.
- If no person is present to respond, give the full explanation in one reply and put the offer to go deeper at the end.

## 5. Show it

- Open the diff or the code when that is the fastest way to explain.
- For a system with three or more parts, draw a series of diagrams. Each diagram redraws the previous one and adds one part. To teach a flow from A to B to C, draw A to B, then A to B to C, then add the return path.
- In the terminal, draw diagrams as plain text. Use Mermaid only in a document or page that renders it.
- If an image-generation tool is available and the idea is spatial, such as a layout, an overlap, a scroll position or a before-and-after view, generate a simple whiteboard-style picture with short labels. Image models garble long text.
- A single simple point needs no diagram.

## 6. Write it

Apply the **unslop** skill to every reply. In addition:

- Write plain spoken English, as you would to a colleague. Keep it tight, not terse.
- Use at most two commas per sentence. Split a sentence when clauses pile up.
- Do not print these steps as headings or labels. They are directions to you.

This is the target density: "Virtualization runs in two parts, one for rendering and one for loading from disk. When an item scrolls out past the buffer, both its DOM node and its in-memory data are evicted."

The reply is the explanation itself, never a report about what you did.
