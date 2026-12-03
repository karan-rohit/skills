# writing-skill

Editorial style guide for **any human-readable text sent or published to peers**:
design docs, proposals, JIRA descriptions/comments, PR titles/bodies, review comments,
and GitHub reviewer replies. Cuts AI-sounding patterns and keeps prose precise and natural
(Zinsser-inspired judgment, not a ban list).

## Use it when

- You draft or edit a design doc, proposal, or technical write-up.
- Another skill produces peer-facing text (`jira-hygiene`, `pr-review`,
  `era-pr-description`, `autopilot`, `split-to-prs`, or the ERA coding agent).
- You ask to de-AI, tighten, or humanize prose.

May auto-load from description triggers. Peer-facing skills **must** read
`SKILL.md` and apply its editing procedure before showing or publishing text.

## Behaviour

- Treats the listed patterns as editorial prompts, not authorship tests.
- Keeps useful contrast, technical terms, and the author's voice.
- Runs a short edit pass: read for content → flag patterns → keep or cut →
  verify no meaning lost → re-read for rhythm.

## Related

- Audience and format: `~/agents/era-airavata-coding-agent/standards/writing-voice.md`,
  `jira-writing.md`, `pr-description.md`
- PR comment shape: `~/skills/pr-review/comment-voice.md` (structure) + this skill (prose)

## Needs

Nothing external — load `SKILL.md` and apply it to the draft.
