---
name: reframe
description: Teach the user the expert terms for what they are building, borrow terms from neighboring fields that solved the same problem, then rewrite the user's description with those terms. Changes no code. Use when the user asks what the thing they are building is called, wants the right terms to brief an agent, asks how an expert would describe it, or says "reframe this".
---

# Reframe

The input is the description that came with the request, such as the text after `/reframe`. If there is none, the input is the user's last description of what they are building.

Read the user's files and code first. Start from them, not from a summary.

## 1. Name the problem

If the description fits more than one problem, list two or three candidates. For each, give the term that names it and the sign that tells it apart from the others. Pick the most likely one and say why. The user can correct the choice.

## 2. Teach the terms

Give up to eight terms. Give fewer if fewer terms change what gets built. Rank them by how much each one changes what gets built. For each term, give:

- the term and its meaning, in one plain sentence
- the part of the user's description that it names
- one real project, paper or system that uses the term in this way, with a link
- what the term lets the user ask an agent for

## 3. Borrow from neighboring fields

Pick two or three fields that solved the same kind of problem under other names. For each field, say what carries over, where the analogy breaks, and which terms come back to the user's problem.

## 4. Name the gaps

List up to three things that the user did not mention but must decide or handle. Do not add them to the scope. List them so that the user can choose.

## 5. Rewrite the description

Rewrite the user's description with the new terms, in a code block, so that the user can copy it. Keep the user's scope. Do not start the work.

## Sources

Open each link and confirm that it uses the term in the meaning you give. Remove each citation that you cannot confirm, and keep the term without a link. If web access is not available, say so and give no links. Never invent a project, paper or URL.
