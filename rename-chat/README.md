# rename-chat

## What it does
Renames the current Cursor chat to a short (3-5 word, sentence case) topic title by calling the Cursor app-control tool `cursor-app-control.rename_chat` once, with no confirmation prompt. If the tool isn't available (e.g. in VS Code), it tells you plainly and does nothing else.

## When to invoke
- At any point in a Cursor chat when you want a tidy title for the history list.

## Auto-invocation cases
Not auto-invoked — call by name (`/rename-chat`).

## How to invoke
- `/rename-chat`
- `/rename-chat billing retries` -> title like `Billing retries`

## Inputs / outputs
- Input: optional hint text after the command.
- Output: the chat title is changed, and the agent replies `Renamed chat to: <title>` (or an honest failure / "tool unavailable" message).

## Limitations
- **Cursor-only**; requires the `rename_chat` tool (local Cursor app). No fallback exists in VS Code.
- The hint steers wording; it's not guaranteed to be used verbatim.
- Titles avoid the words "Chat", "Conversation", "Rename chat" and are capped at 200 characters.
