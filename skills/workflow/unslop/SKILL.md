---
name: unslop
description: Edit prose for human readers. Remove the patterns that mark text as machine-written and make it clear and specific. Use when writing or editing docs, READMEs, PR descriptions, release notes, emails, blog posts or essays. Do not use for code, code comments, commit messages, config files or short chat replies.
---

# Unslop

An AI tell is a pattern that readers have learned to link with machine-written text. Each tell costs trust. The reader spots it, decides the text is generic, and starts to skim.

The goal is not to hide that a model wrote the text. The goal is clear writing. Almost every tell is also a real writing flaw, so fixing the flaw removes the tell.

## Process

1. Read the text once as the reader would. Mark each sentence that tells the reader nothing new.
2. Scan for the patterns below.
3. Rewrite. Keep the meaning and the intended tone.
4. Read it again and ask "Which sentence would a reader skip?" Fix it or cut it.

## Hard rule: do not invent

Never add facts, numbers, quotes, sources or experiences that are not in the input and that you cannot verify. If a vague sentence has no real specific behind it, cut it. A made-up detail does more damage than any tell.

## Patterns

Each entry gives the tell, what it conveys to the reader, and the fix.

### Content

1. **Puffery.** "pivotal moment", "testament to", "evolving landscape", "indelible mark". Conveys: the writer has no specific fact, so it inflates importance instead. Fix: state what happened.
2. **Vague attribution.** "Experts believe", "Studies show", "Critics argue". Conveys: a claim with no source, which readers have learned to distrust. Fix: name the source, or delete the claim.
3. **Trailing -ing clauses.** "..., highlighting its importance", "..., ensuring reliability". Conveys: analysis attached to a fact with nothing to support it. Fix: delete the clause, or make it its own sentence with evidence.
4. **Promotional words.** "vibrant", "seamless", "robust", "groundbreaking", "powerful". Conveys: marketing copy, so the reader discounts everything around it. Fix: a neutral description or a number.
5. **Generic conclusions.** "The future looks bright." "Overall, X is a valuable tool." "The rest follows." Conveys: the writer ran out of content but kept going. Fix: end on the last real point or a concrete next step.
6. **Interchangeable sentences.** A sentence that could appear unchanged in another project's docs says nothing about this one. Conveys: filler. Fix: cut it.

### Language

7. **AI vocabulary.** delve, tapestry, underscore, showcase, garner, interplay, intricate, foster, crucial, additionally, leverage, utilize. Conveys: these words appear far more often in model output than in human writing. A cluster of them is the fastest signal a reader picks up. Fix: check each one and prefer the plain word ("use", "show", "important", "also"). One instance in the right context is fine. The cluster is the tell.
8. **Fancy ways to say "is".** "serves as", "stands as", "boasts". Conveys: the writer avoids plain verbs. Fix: "is" or "has".
9. **"Not just X, but Y" and "It's not X, it's Y".** Conveys: a contrast against a claim nobody made. Fix: state Y.
10. **Forced groups of three.** Conveys: the rhythm came before the content, and the third item is often filler. Fix: use the natural count.
11. **Synonym cycling.** "the tool", "the platform", "the solution" for one thing. Conveys: the writer avoids repetition, and the reader wonders whether these are different things. Fix: pick one term and repeat it.
12. **Abstract metaphor nouns.** "landscape", "ecosystem", "north star", "flywheel", "substrate", "wedge". Conveys: it sounds technical but names nothing. Fix: the concrete word. Keep real technical terms such as "attack vector" or "API surface" where they are the standard name.

### Style

13. **Em dash habit.** Several em dashes per page. Conveys: one of the most recognized model habits. Fix: most become a period or a comma. Keep one where nothing else works.
14. **Colon as a drumroll.** "Here's the thing: ..." Conveys: a build-up before an ordinary point. Fix: say the point. Colons before lists and examples are fine.
15. **Label bullets that repeat the line.** "**Performance:** Performance improved by..." Conveys: a template that someone filled in, not an argument. Fix: prose, or a plain list.
16. **Decorative formatting.** Bold on every term, headings over two-sentence sections, emoji on bullets, Title Case headings. Conveys: structure used as decoration. Fix: sentence-case headings, bold only for what the reader must not miss, no decorative emoji.

### Chat residue

17. **Chatbot phrases.** "Great question!", "Certainly!", "I hope this helps!", "Let me know if...". Conveys: a chat reply pasted into a document. Fix: delete.
18. **Self-referential disclaimers.** "As of my knowledge cutoff", "While details are limited". Conveys: a model that talks about itself. Fix: find the fact, or remove the sentence.

### Filler and clarity

19. **Filler phrases.** "In order to" becomes "to". "Due to the fact that" becomes "because". "It is important to note that" gets deleted. Conveys: padding.
20. **Stacked hedges.** "could potentially be argued that it might". Conveys: a writer who will not commit. Fix: one hedge at most, and only where the uncertainty is real.
21. **Feelings instead of mechanisms.** "SQL you can read", "types that follow your schema". Conveys: a vibe, not a fact. Fix: name the mechanism or the number, for example "`.toSQL()` returns the exact string sent to the database".
22. **Passive voice that hides the actor.** "Queries are validated." Fix: "The compiler validates queries." Passive is fine when the actor is unknown or does not matter.
23. **Adverb props.** "significantly improves", "runs quickly". Fix: the measured change, or a stronger verb.
24. **Dense sentences.** If the reader must read a sentence twice to parse it, split it.
25. **Figurative language.** Metaphors, aphorisms, figurative verbs ("the bug bites", "the API sings") and code with feelings or intent ("the function wants", "the cache knows"). Conveys: style chosen over meaning, and the reader must translate it back to a fact. Fix: the literal phrase. Code that does an action is fine: "the compiler validates queries".
26. **Clipped sentences.** Missing articles or verbs, arrows instead of words, abbreviations the reader may not know. "Config → cache, faster load." Conveys: notes pasted in as prose. Fix: write whole sentences, spell out arrows, and define each abbreviation on its first use.
27. **Signposts.** "The key insight", "At its core", "Here is where it gets interesting", "This is the tricky part", "TL;DR". Conveys: the writer announces importance instead of showing it. Fix: delete the label and say the point.
28. **Mirror sentences.** "Speed without safety, or safety without speed." Conveys: a slogan built for rhythm, not information. Fix: state the actual trade-off.

## Voice, for essays and posts only

In opinion pieces, blog posts and personal emails, flat and neutral text is also a tell. Removing patterns is not enough there.

- Take a position when the author has one. Do not balance pros and cons by default.
- Vary sentence length.
- Use "I" if the author writes in the first person.

Do not apply this section to docs, READMEs or PR descriptions.
