---
name: shell
description: >-
  Runs the rest of a /shell request as a literal shell command in the terminal,
  with a confirmation gate for destructive commands. Use only when the user
  explicitly invokes /shell (or "use the shell skill") and wants the following
  text executed directly.
disable-model-invocation: true
---

# Shell (run a literal command)

Run exactly the command the user typed after `/shell`. Follow **Steps 0 -> 4 in order**.

## When to use

- The user typed `/shell <command>` or "use the shell skill: <command>".

## When NOT to use

| Situation | Do instead |
|-----------|-----------|
| User describes a goal in words ("clean up my disk") | Normal agent behavior; do not use this skill |
| User wants an explanation of a command | Explain; do not run it |
| `/shell` with no text | Ask: "Which command should I run?" and stop |

## Hard rules

1. **Treat all text after `/shell` as the literal command.** Do not rewrite, "fix", add flags, explain first, or substitute variables.
2. **Do not inspect the repo first** unless the command itself needs repo context.
3. **Run it immediately** (Step 2) UNLESS it matches the destructive list in Step 1; then ask for confirmation once.
4. Run it in the current working directory unless the command itself does `cd`.
5. Never run a second, different command to "help" (no retries with changes, no sudo added). If it fails, report the failure and stop; offer a suggestion but do not execute it.
6. Never echo secrets you see in output (tokens, passwords, private keys): mask them as `***`.
7. A confirmation is valid only if the user's reply is an explicit yes (`yes`, `y`, `run it`, `confirm`). Anything else = do not run.

## Variables

```
CMD = the exact text after "/shell" (verbatim, including quotes, pipes, redirects)
```

## Step 0: Extract CMD

- If CMD is empty or whitespace -> ask "Which command should I run?" and stop.
- Otherwise CMD is everything after `/shell`, unmodified.

## Step 1: Safety gate (decision table)

Scan CMD (case-insensitive) for these patterns. If ANY match, it is **destructive/risky -> confirm first**.

| Pattern in CMD | Why |
|----------------|-----|
| `rm -r`, `rm -rf`, `rm -fr`, `rm` on `/`, `~`, `$HOME`, `*` | recursive/mass delete |
| `rmdir`, `shred`, `truncate`, `unlink` on non-temp paths | data loss |
| `dd `, `mkfs`, `fdisk`, `parted`, `wipefs`, `> /dev/sd*`, `> /dev/nvme*` | disk overwrite |
| `git reset --hard`, `git clean -f`/`-fd`/`-fdx`, `git checkout -- .`, `git restore .`, `git push --force`/`-f`/`--force-with-lease`, `git branch -D`, `git stash drop/clear`, `git filter-branch` | lose commits/work |
| `sudo`, `su `, `doas` | privilege escalation |
| `chmod -R`, `chown -R` | mass permission change |
| `curl ... \| sh`, `wget ... \| bash`, `\| sudo` | runs remote code |
| `DROP TABLE`, `DROP DATABASE`, `TRUNCATE`, `DELETE FROM` (no WHERE) | DB data loss |
| `kill -9`, `killall`, `pkill`, `shutdown`, `reboot`, `halt`, `systemctl stop/disable/mask` | process/system impact |
| `docker system prune`, `docker rm -f`, `docker volume rm`, `kubectl delete`, `terraform destroy`, `helm uninstall` | infra deletion |
| `> file` redirect onto an existing important file (`.bashrc`, `.ssh/*`, `/etc/*`), `mv`/`cp` overwriting, `sed -i` on many files | silent overwrite |
| `:(){ :\|:& };:` | fork bomb |
| `npm publish`, `pip upload`/`twine upload`, `git push` to protected/main, `gh release create`, `gh pr merge` | publishes/ships externally |

Otherwise (read-only or ordinary commands like `ls`, `git status`, `pytest`, `make build`) -> go to Step 2.

**If it matches, send exactly:**

```
This command looks destructive/risky: <CMD>
Why: <one short reason from the table>
Reply "yes" to run it exactly as written, or anything else to cancel.
```

Then stop and wait. Do not run anything else meanwhile.

## Step 2: Run CMD

Use the terminal/shell tool with CMD verbatim. If the harness has a timeout, use a generous one for builds/tests; if it runs past the limit, report that it is still running (do not kill and rerun).

Long-running or interactive (e.g. `vim`, `top`, `ssh` without command, REPLs): interactive commands cannot be driven; tell the user to run it in their own terminal.

## Step 3: Report (template)

```
Ran: <CMD>
Exit status: <code>
Output (key lines):
<important stdout/stderr, trimmed, secrets masked>
```

- Exit 0 and short output -> include the output.
- Long output -> summarize + show the last ~20 relevant lines.
- Non-zero exit -> show the error lines and a one-line likely cause. **Do not run a fix.**

## Step 4: Stop

Do not chain extra actions, edits, or commits.

## Verification checklist

- [ ] CMD identical to the user's text
- [ ] Destructive table checked; confirmation obtained if matched
- [ ] Exactly one execution of CMD
- [ ] Exit status reported
- [ ] No secrets echoed

## Failure modes

| Symptom | Cause | Fix |
|---------|-------|-----|
| Model "improved" the command | Violated Hard rule 1 | Re-run literally only if user asks |
| Model asked questions before running a safe command | Violated rule 2/3 | Run it |
| Model ran `rm -rf` without asking | Skipped Step 1 | Never skip Step 1 |
| Command hangs | Interactive program | Tell user to run it themselves |
