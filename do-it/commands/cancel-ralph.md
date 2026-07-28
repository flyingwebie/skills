---
description: Cancel any active Do-it autonomous loop — the native /do-it:loop run or the legacy Ralph Stop-hook loop.
allowed-tools: ["Bash(test -f .claude/do-it-ralph.local.md:*)", "Bash(rm .claude/do-it-ralph.local.md:*)", "Bash(test -f .do-it/loop-state:*)", "Bash(*/scripts/loop-guard.sh stop*)", "Read"]
---

# /cancel-ralph — Stop the autonomous loop

Cancels whichever autonomous driver is running. Both leave a state file; this removes it.

`/do-it:loop stop` does the same thing for a native-loop run — this command exists so one cancel works whichever driver you started.

## Process

1. Check both drivers:

   ```bash
   test -f .claude/do-it-ralph.local.md && echo "RALPH_ACTIVE" || echo "RALPH_NONE"
   test -f .do-it/loop-state && echo "LOOP_ACTIVE" || echo "LOOP_NONE"
   ```

2. **Both none:** report "No active Do-it loop." Done.

3. **`LOOP_ACTIVE`** (native `/do-it:loop`):
   - Read `.do-it/loop-state` and note the `iteration=` value.
   - Clear it, and end the running loop:

     ```bash
     ${CLAUDE_PLUGIN_ROOT}/scripts/loop-guard.sh stop --root .
     ```

   - If a dynamic loop is still scheduled in this session, stop it too (`ScheduleWakeup` with `stop: true`).

4. **`RALPH_ACTIVE`** (legacy Stop hook):
   - Read `.claude/do-it-ralph.local.md` and note the `iteration:` value.
   - Remove it:

     ```bash
     rm .claude/do-it-ralph.local.md
     ```

   - The loop ends the moment the state file is gone — the next time the session tries to stop, the hook finds no state file and lets it exit normally.

5. Report: "Cancelled {LOOP|RALPH} (was at iteration N). Run `/do-it:status` to see where things stand."

Cancelling never discards work. Every completed task is already committed, and `.do-it/progress.md` + `.do-it/loop-memo.md` hold the position — `/do-it:loop` picks up exactly where it stopped.
