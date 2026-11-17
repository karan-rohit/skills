---
name: loop
description: >-
  Run a prompt or skill repeatedly on an interval or self-paced schedule
  (`/loop 5m check deploy`, `/loop run tests every 10 minutes`). Picks the
  mechanism by available tools: Cursor cloud subscription timer, Cursor local
  monitored shell wakes, or (VS Code / any other harness without wake support) a
  bounded in-turn polling loop or an external cron/CLI schedule. Invoke only
  when the user explicitly asks to repeat/poll/monitor something on a timer.
disable-model-invocation: true
---

# Loop (recurring prompt)

Syntax: `/loop [interval] <prompt>`. Follow **Steps 1 -> 6 in order**.

## Hard rules

1. Run the prompt ONCE immediately, before arming anything.
2. Arm exactly ONE mechanism per loop. Check for an existing loop with the same purpose first. No duplicates.
3. Use a unique `PURPOSE` slug per loop (e.g. `check-deploy`) so sentinels/timers never collide.
4. No unbounded blind loops in harnesses that cannot wake you. Every polling loop needs an interval AND a max duration/iteration cap (default cap: 1 hour or 60 iterations; ask if the user wants longer).
5. Keep loop commands quiet. Print only the sentinel/line you need.
6. Always confirm after arming: interval, "prompt already ran once", when the first tick arrives, how to stop.
7. On stop: kill the tracked PID / unsubscribe, consume pending notifications, do NOT arm another wake, say it stopped and why.
8. Never loop destructive actions (deploys, deletes, pushes) without explicit user confirmation of the exact prompt.

## Step 1 - Parse

| Input form | Interval | Prompt |
|------------|----------|--------|
| `5m /foo` | 5m | `/foo` |
| `30s check status` | 30s | `check status` |
| `check deploy every 5m` | 5m | `check deploy` |
| `run tests every 10 minutes` | 10m | `run tests` |
| no interval | DYNAMIC (you choose delay; may change) | whole text |
| cron phrase ("weekdays at 9am") | CRON | prompt without the phrase |
| empty | - | reply exactly: `Usage: /loop [interval] <prompt>` and STOP |

Normalize units: `30s`, `5m`, `2h`, `1d`. Compute `SECONDS`. Minimum 10 s; if the user asks less, use 10 s and say so.

Variables: `INTERVAL`, `SECONDS`, `PROMPT`, `PURPOSE` (slug of the prompt, <= 30 chars, lowercase-hyphen), `MODE` (FIXED | DYNAMIC | CRON).

## Step 2 - Choose the mechanism (first match wins)

| # | Condition | Mechanism |
|---|-----------|-----------|
| 1 | Tool `cursor-subscriptions-subscribe_timer` exists (Cursor Cloud Agent) | **M1 Subscription timer** |
| 2 | You can run a background shell AND receive notifications when its output matches a pattern (Cursor local: Shell tool with `notify_on_output`) | **M2 Monitored shell** |
| 3 | Neither (VS Code Copilot/Cline/other, plain CLI) | **M3 Fallback** |

## Step 3 - Run the prompt once now

Execute `PROMPT` and report its result briefly. (If `PROMPT` is a skill like `/foo`, run that skill.)

## Step 4 - Arm the loop

### M1 - Subscription timer (Cursor cloud)

Never use a local `sleep` loop in cloud.
1. Call `cursor-subscriptions-subscribe_timer` with: `name` = `loop-<PURPOSE>`, `prompt` = `PROMPT`, and EXACTLY ONE of `delaySeconds` = `SECONDS` or `cron` = expression.
2. IMPORTANT: if a live timer with the same `name` exists, the server returns `created:false` and IGNORES your new config. To change anything: `cursor-subscriptions-unsubscribe` first, then subscribe again.
3. Each tick arrives as a normal follow-up prompt. Nothing client-side to arm.
4. Dynamic mode: subscribe with a first delay. To change pace later: unsubscribe, then resubscribe with the same name and new `delaySeconds`.
5. Stop: `cursor-subscriptions-list_subscriptions` -> find `loop-<PURPOSE>` -> `cursor-subscriptions-unsubscribe`. If several match, ask the user which.

### M2 - Monitored shell output (Cursor local)

FIXED/cron-like fixed cadence:

```bash
while true; do
  sleep <SECONDS>
  echo 'AGENT_LOOP_TICK_<PURPOSE> {"prompt":"<PROMPT>"}'
done
```

1. Check existing terminals for a running loop with the same sentinel. If found, do not start another.
2. Start it as a BACKGROUND shell, title `Loop every <INTERVAL>: <PROMPT>`, with `notify_on_output` pattern `^AGENT_LOOP_TICK_<PURPOSE>`.
3. Smoke-check the terminal output once to confirm clean startup (no sentinel yet; first one arrives after the first sleep).
4. Record the PID.
5. On each wake: read the latest sentinel line, run its `prompt`, give a SHORT update of what changed.

DYNAMIC mode:
1. Prompt already ran (Step 3).
2. If the next run is gated on an event (git ref moved, log line, file change, CI finished): arm ONE background watcher that prints `AGENT_LOOP_WAKE_<PURPOSE> {"prompt":"<PROMPT>"}` only when the event fires; `notify_on_output` = `^AGENT_LOOP_WAKE_<PURPOSE>`. Arm once; skip if still running.
3. At the end of each turn arm a one-shot heartbeat:

```bash
sleep <SECONDS>
echo 'AGENT_LOOP_WAKE_<PURPOSE> {"prompt":"<PROMPT>"}'
```

   (With a watcher this is a fallback; make it long. Without a watcher this is the cadence: choose by how soon results are worth re-checking.)
4. On wake: execute the prompt, re-arm the next heartbeat (re-arm watcher only if it exited).
5. Stop: kill watcher PID, await the shell task so its completion notice does not wake you later, arm nothing.

Shell notes: bash by default. PowerShell: `while ($true) { Start-Sleep <SECONDS>; Write-Output 'AGENT_LOOP_TICK_<PURPOSE> ...' }`. Prefer this over OS cron when you need wake notifications.

### M3 - Fallback (no wake mechanism, e.g. VS Code)

State plainly: "This environment cannot wake me on a timer." Then offer the options in this table and do the one the user picks (default: A when the prompt is a shell-checkable condition, else B):

| Opt | When | How |
|-----|------|-----|
| A. Bounded polling in this turn | The check is a shell command (CI status, URL up, file exists) and total wait <= ~30 min | Run a single foreground/background shell with cap, then report. See script below |
| B. External schedule | User wants it to keep running while away, or long durations | Give the user a cron line / systemd timer that runs the agent CLI non-interactively. See below |
| C. Manual repeat | Anything else | Tell the user to re-send `/loop <prompt>` or "run it again" when they want another pass |

A - polling script (fill in `CHECK_CMD`; exits when condition met or cap reached):

```bash
CAP=60; N=0
while [ $N -lt $CAP ]; do
  if CHECK_CMD; then echo "CONDITION_MET after $N checks"; exit 0; fi
  N=$((N+1)); sleep <SECONDS>
done
echo "CAP_REACHED after $CAP checks"; exit 1
```

Use the harness's long-running/background command support if the wait exceeds its foreground timeout. Report the final result once. Do NOT claim the loop is "armed".

B - external schedule examples (give, do not install without consent):

```bash
# every 15 min, Cursor CLI headless
*/15 * * * * cd /path/to/repo && cursor-agent -p "<PROMPT>" >> ~/loop-<PURPOSE>.log 2>&1
# or Claude Code
*/15 * * * * cd /path/to/repo && claude -p "<PROMPT>" >> ~/loop-<PURPOSE>.log 2>&1
```

Edit with `crontab -e`; remove the line to stop. Warn that headless runs may need pre-approved tool permissions.

## Step 5 - Confirm to the user (template)

```
Loop armed (<mechanism>): "<PROMPT>" every <INTERVAL>.
- Ran once just now: <1-line result>.
- First tick: ~<time>.
- Stop: say "stop the loop" (I will <unsubscribe | kill PID n>).
```
M3: replace with "Not armed: this environment cannot schedule wakes. Chosen: <A|B|C>." plus the result.

## Step 6 - Stop

User says stop/cancel -> do the mechanism's Stop action, confirm, arm nothing. If unsure which loop, list candidates and ask.
