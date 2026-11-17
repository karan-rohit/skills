# loop

## What
Repeat a prompt (or another skill) on a timer: fixed interval, cron-style (cloud), or self-paced. Picks the mechanism from available tools and degrades gracefully when the harness cannot wake the agent.

## When invoke
Manually: `/loop 5m check deploy status`, `/loop run tests every 10 minutes`. `disable-model-invocation: true`.

## Auto-invoke cases
None automatic. User phrases that should trigger an explicit invoke: "keep checking X every N minutes", "poll CI until green", "monitor this log".

## Examples
- `/loop 5m /pr-review-status` (runs another skill each tick)
- `/loop 30s check if https://staging.example.com/health returns 200`
- `/loop check CI for this PR` (dynamic pacing)

## Limits
- Real recurring wakes only work with: Cursor cloud (subscription timer) or Cursor local (monitored shell notifications).
- VS Code / other harnesses: no wake. The skill offers bounded polling in one turn, a cron/headless-CLI schedule, or manual repeat. It never pretends to be armed.
- Minimum interval 10 s. Default polling cap 60 iterations.
- Never loops destructive actions without confirmation.
