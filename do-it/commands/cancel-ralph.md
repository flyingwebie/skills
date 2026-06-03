---
description: Cancel the active in-session Do-it Ralph loop.
allowed-tools: ["Bash(test -f .claude/do-it-ralph.local.md:*)", "Bash(rm .claude/do-it-ralph.local.md:*)", "Read"]
---

# /cancel-ralph — Stop the autonomous loop

Removes the loop state file so the Stop hook stops re-feeding the contract.

## Process

1. Check whether the loop is active:

   ```bash
   test -f .claude/do-it-ralph.local.md && echo "EXISTS" || echo "NOT_FOUND"
   ```

2. **If `NOT_FOUND`:** report "No active Do-it Ralph loop." Done.

3. **If `EXISTS`:**
   - Read `.claude/do-it-ralph.local.md` and note the `iteration:` value.
   - Remove it:

     ```bash
     rm .claude/do-it-ralph.local.md
     ```

   - Report: "Cancelled Do-it Ralph loop (was at iteration N). Run `/do-it:status` to see where things stand, or `/do-it:review` to verify the last task."

The loop ends the moment the state file is gone — the next time you stop, the hook finds no state file and lets the session exit normally.
