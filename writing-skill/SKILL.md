---
name: writing-skill
description: >-
  Writing-style guide for any human-readable text sent or published to peers:
  design docs, proposals, JIRA descriptions/comments, PR titles/bodies, PR review
  comments, GitHub reviewer replies, and similar technical prose. Use when drafting,
  editing, or reviewing such text, or when asked to remove AI-sounding style, tighten
  prose, or make writing sound natural. Required by skills that produce peer-facing text.
---

<!--
Copyright (c) 2026 Nutanix Inc. All rights reserved.
Author: era-dev@nutanix.com
-->

# Writing skill

Edit for precision, natural authorial voice, and economy, following the useful
principles of William Zinsser's *On Writing Well*.

The patterns below are prompts for editorial judgment, not bans or proof of AI
authorship. Remove a pattern when it is repetitive, vague, overstated, or
distracts from the argument. Retain a useful contrast, parallelism, technical
term, or punctuation when it serves the text. Do not flatten the author's
distinctive prose, and do not replace precise technical language with simpler
but inaccurate words.

## Mandatory use for peer-facing text

Before drafting or rewriting any text that will be **sent or published** for peers to
read (JIRA, GitHub PR/review comments, PR descriptions, design docs, proposals), you
**must** read this skill and apply the editing procedure below. Skills that produce such
text (for example `jira-hygiene`, `pr-review`, `era-pr-description`, `autopilot`,
`split-to-prs`) **must** load this file first and run the procedure on their output.

This skill complements audience/format guides such as
`~/agents/era-airavata-coding-agent/standards/writing-voice.md` and
`jira-writing.md` — those say *who* and *what shape*; this skill edits *how it reads*.

## Patterns to correct

1. **Counted symmetry.**
   e.g. "One spectral filter, two notations"; "Two ICs Answer Two Questions."
   Sounds like a presentation title engineered for memorability.

2. **The recurring "buys" metaphor.**
   e.g. "What the linear component buys"; "How much GLS buys."
   One conversational device applied to unrelated results.

3. **Corrective antithesis.**
   e.g. "The answer is about a joint spectrum, not the condition number of one matrix."
   The distinction may matter, but the structure recurs excessively.

4. **An imaginary misconception followed by a reveal.**
   e.g. "Ridge regression is often introduced as a numerical repair for collinearity. That description is incomplete."
   Manufactures drama around an ordinary explanation.

5. **Defending against an objection nobody raised.**
   e.g. "That is not an omission"; "The difference is not a contradiction."
   Give the reason directly.

6. **Grand compression claims.**
   e.g. "The argument in one sentence"; "The book's argument fits in one sentence."
   The repeated promise of a single explanation feels promotional.

7. **Management-slide slogans.**
   e.g. "Structure beats tuning." "The penalty matters." "The criteria disagree."
   Adds rehearsed punchiness to findings.

8. **Manufactured numbers of lessons.**
   e.g. "Four facts stand out"; "adds two lessons"; "adds three things to a head."
   Summaries repeatedly arrive in conveniently counted packages.

9. **Over-polished mirror sentences.**
   e.g. "Attention retrieves from the context, and the MLP retrieves from the training corpus."
   The symmetry makes the claim cleaner and more categorical than its qualifications warrant.

10. **Anthropomorphizing objects.**
    e.g. Ridge "decides"; an eigendirection "prefers infinite shrinkage."
    Agency verbs give components personalities instead of describing behavior.

11. **Forced economic metaphors.**
    e.g. "information purchased by smoothness"; "the zero atom prices hidden signal."
    A mannered way of describing a rate or risk decomposition.

12. **Staging the exposition as a succession of questions.**
    e.g. "A nonlinear model raises an additional question: which geometry should the data select?" Later: "Here the question changes..."
    The prose keeps introducing its own agenda.

13. **Tutorial headings that explain the explanation.**
    e.g. "What the bound says." "Why it holds." "What the three conditions say."
    The reader feels continually shepherded.

14. **Announcing importance.**
    e.g. "This distinction matters even when two forecasts have similar IC."
    Let the following calculation establish the importance.

15. **Tour-guide transitions.**
    e.g. "Back to finance." "Forecast weights become portfolio weights."
    Scripted segues give a lecture-video voice.

16. **Excessive promises about adjacent chapters.**
    e.g. "The next chapter measures..."; "The next chapter identifies conditions..."
    These accumulate alongside chapter-opening roadmaps and closing takeaways.

17. **Consultancy vocabulary.**
    e.g. "An Operational Playbook"; "Freeze the geometry"; "Spectrum-First Benign-Overfitting Audit."
    Straightforward procedures acquire managerial branding.

18. **Moralized precision.**
    e.g. "Honest constants"; "honest validation"; "Use calibrated language."
    "Honest" adds approval without naming the property intended.

19. **Theatrical scope disclaimers.**
    e.g. "Not a classification of every conceivable infinite-width construction."
    The limitation is legitimate; "every conceivable" inflates the rebuttal.

20. **Repeating a caveat after already making it.**
    e.g. "It does not bound the error of estimating the coefficients..." followed shortly by "It does not bound coefficient-estimation error."
    Concrete redundancy.

21. **Recap inflation through boxes.**
    e.g. Advice to compare local linear regression with smoothing splines and report tuning parameters is immediately repeated in a "Two Baselines" box.
    The box repackages the preceding paragraph.

22. **Results converted into general admonitions.**
    e.g. "The short-window return examples add another discipline..."; "Fourth, more computation is not always better."
    A schoolmasterly moral after a specific calculation.

23. **Inflated significance and promotional language.**
    Replace claims that a result is transformative, groundbreaking, pivotal, or a testament to its importance with the actual contribution and evidence.

24. **Vague attribution and unsupported authority.**
    Replace "experts agree" or "studies have shown" with a specific, verified source and the claim it supports, or qualify/remove the assertion.

25. **Formulaic filler and pseudo-analysis.**
    Remove generic openings, boilerplate conclusions, empty phrases such as "in today's rapidly evolving landscape," and stock "challenges and future prospects" paragraphs that state no concrete problem or result.

26. **Decorative present participles and empty connections.**
    Endings such as "highlighting the importance of..." or "underscoring its potential..." often restate a claim. Explain the causal or technical connection instead.

27. **Mechanical uniformity.**
    Avoid repeated paragraph templates, sentence rhythms, transitions, and overlong or ornate word choices when they diminish clarity. Use technical vocabulary where warranted. Do not treat a word list or an em dash as an authorship test.

## Editing procedure

1. Read the draft once for content; do not edit yet.
2. Flag passages matching the patterns above.
3. For each, decide: does it serve the argument? If yes, keep it. If not, cut it or state the underlying fact directly.
4. Check that no technical meaning, qualification, or number was lost.
5. Re-read for rhythm and variety; fix repeated templates.

## Sources

Editorial cues draw on
[Wikipedia: Signs of AI writing](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing),
research on [changing word frequencies](https://aclanthology.org/2025.findings-acl.657/),
and [scientific writing style](https://aclanthology.org/2026.lrec-1.142/).
The studies describe population-level patterns in particular datasets; they
cannot establish authorship of an individual passage.
