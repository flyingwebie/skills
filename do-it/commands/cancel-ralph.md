---
description: Cancel any active Do-it autonomous loop — the native /do-it:loop run or the legacy Ralph Stop-hook loop.
allowed-tools: ["Bash(test -f .claude/do-it-ralph.local.md:*)", "Bash(rm .claude/do-it-ralph.local.md:*)", "Bash(test -f .do-it/loop-state:*)", "Bash(*/scripts/loop-guard.sh stop*)", "Bash(test -f .do-it/preview.json:*)", "Bash(kill:*)", "Bash(rm .do-it/preview.json:*)", "Read"]
---

# /cancel-ralph — stop the autonomous loop

It cancels whichever autonomous driver runs now. Each driver leaves a state file, and this command removes it.

`/do-it:loop stop` does the same job for a native-loop run. This command exists so that one cancel works for
either driver.

## Process

1. Check both drivers:

   ```bash
   test -f .claude/do-it-ralph.local.md && echo "RALPH_ACTIVE" || echo "RALPH_NONE"
   test -f .do-it/loop-state && echo "LOOP_ACTIVE" || echo "LOOP_NONE"
   ```

2. **Neither is active:** report "No active Do-it loop." Stop here.

3. **`LOOP_ACTIVE`** (the native `/do-it:loop`):
   - Read `.do-it/loop-state` and note the `iteration=` value.
   - Clear the state and end the running loop:

     ```bash
     ${CLAUDE_PLUGIN_ROOT}/scripts/loop-guard.sh stop --root .
     ```

   - When a dynamic loop is still scheduled in this session, stop it too (`ScheduleWakeup` with `stop: true`).

4. **`RALPH_ACTIVE`** (the legacy Stop hook):
   - Read `.claude/do-it-ralph.local.md` and note the `iteration:` value.
   - Remove it:

     ```bash
     rm .claude/do-it-ralph.local.md
     ```

   - The loop ends the moment the state file goes. At the next stop event the hook finds no state file, and it
     lets the session exit.

5. **Tear down the warm preview**, whichever driver ran. The run is over, so the dev server and the simulator
   that `references/first-paint.md` started must not outlive it:

   ```bash
   test -f .do-it/preview.json && echo "PREVIEW_ACTIVE" || echo "PREVIEW_NONE"
   ```

   When it is active, read its `pid`. `kill` that process when it is still alive, then `rm .do-it/preview.json`.
   A pid that already died is not an error — remove the file. On mobile, also stop the simulator server. The
   argent skills give the steps.

6. Print the stop report. Use the same shape as every other Do-it stop:

   ```
   Cancelled {LOOP|RALPH} at iteration {N}. Preview {stopped|none}.

   reason=a human cancelled the run.
   next=/do-it:status to see where things stand, or /do-it:loop to start again
   ```

A cancel never discards work. Every finished task already has its commit. `.do-it/progress.md` and
`.do-it/loop-memo.md` hold the position, so `/do-it:loop` starts again exactly where it stopped.
