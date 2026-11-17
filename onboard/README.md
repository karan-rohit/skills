# onboard

## What
A quick interview: name -> work context -> first goal -> a compact handoff (recommended step, exact prompt, mode to use). Optionally saves name + work context as one personal rule titled `User onboarding preferences` (Cursor `cursor_dialog`). Never performs setup itself.

## When invoke
Manually: `/onboard`. `disable-model-invocation: true`.

## Auto-invoke cases
None automatic. Use when the user is new to a tool/workspace, says "help me get started", or wants a suggested first prompt.

## Examples
- `/onboard`
- "onboard me, I mostly do backend Go services"

## Limits
- Interview only: no file reads, shell, installs, settings, or repo access during the flow.
- Memory save works only with Cursor's `cursor_dialog`; elsewhere it prints a copy-paste rule block and where to put it.
- `AskQuestion` / `SwitchMode` are Cursor features; elsewhere questions are plain-text lettered options and the user switches mode manually.
- Handoff is advice, not execution.
