# shell

## What it does
Executes the text after `/shell` as a literal shell command, then reports exit status and key output. Adds a confirmation gate for destructive or risky commands (recursive delete, force pushes, sudo, disk tools, remote-script pipes, infra deletion, publishes).

## When to invoke
- You want the agent to just run a specific command with zero rewriting or exploration.

## Auto-invocation cases
Not auto-invoked — call by name (`/shell ...`).

## How to invoke
- `/shell git status`
- `/shell pytest -x tests/unit`
- `/shell rm -rf build/` -> the agent will ask you to reply `yes` first.

## Inputs / outputs
- Input: command text after `/shell`.
- Output: the command's execution plus a short report (command, exit status, key output). No follow-up fixes are run.

## Limitations
- Can't drive interactive programs (vim, top, REPLs).
- The destructive-pattern list is heuristic; it may miss exotic commands or over-prompt on safe ones.
- Doesn't retry or repair failures by itself.
