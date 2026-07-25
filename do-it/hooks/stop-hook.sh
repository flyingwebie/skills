#!/bin/bash

# Do-it — Ralph loop Stop hook (in-session)
# Adapted from anthropics/claude-code ralph-wiggum plugin (stop-hook.sh).
#
# The whole Ralph loop lives INSIDE the Claude Code session. This hook
# intercepts the session's Stop event: while a loop is active it blocks the
# exit and feeds the SAME iteration contract back to the model.
#
# Active only while the state file exists:
#   .claude/do-it-ralph.local.md   (materialized by /do-it:ralph)
#
# Clean exits (state file removed, loop ends):
#   <promise>COMPLETE</promise>  — every spec satisfied, no open changes
#   <promise>PAUSE</promise>     — a UI-first gate / checkpoint was reached
#   max_iterations ceiling
#   no-progress circuit breaker (repo state unchanged no_progress_limit times)
#
# Error-handling model: NO `set -e`. Every parse is explicitly guarded so a
# failing jq/grep routes to PAUSE_KEEP (state file kept, resume with
# /do-it:ralph) instead of killing the script mid-flight. Deleting the state
# file happens only on a genuine end.

set -uo pipefail

HOOK_INPUT=$(cat)

RALPH_STATE_FILE=".claude/do-it-ralph.local.md"
LOOP_LOG=".do-it/loop.log"

if [[ ! -f "$RALPH_STATE_FILE" ]]; then
  exit 0
fi

# One pipe-delimited metrics line per hook firing — the raw feed for
# /do-it:retrospect and /do-it:status (scripts/loop-metrics.sh).
LOG_METRIC() { # $1 = outcome (continue|complete|pause|pause_keep|max|stall|corrupt)
  if [[ -d ".do-it" ]]; then
    if [[ ! -f "$LOOP_LOG" ]]; then
      echo "# do-it loop log — ts | iter | outcome | head | stall" > "$LOOP_LOG"
    fi
    echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) | iter ${ITERATION:-?}/${MAX_ITERATIONS:-?} | $1 | ${CURRENT_HASH:-—} | stall ${STALL_COUNT:-0}" >> "$LOOP_LOG"
  fi
}

# Fail-SAFE on transient transcript/parse problems: do NOT delete the state
# file. Allow this stop but keep the loop "armed" for /do-it:ralph.
PAUSE_KEEP() { # $1 = reason
  LOG_METRIC "pause_keep"
  echo "⏸  Do-it loop paused — $1 The state file is kept; resume with /do-it:ralph." >&2
  exit 0
}

# ---- parse YAML frontmatter (guarded) ----
FRONTMATTER=$(sed -n '/^---$/,/^---$/{ /^---$/d; p; }' "$RALPH_STATE_FILE" 2>/dev/null) || FRONTMATTER=""
fm() { echo "$FRONTMATTER" | grep "^$1:" | head -1 | sed "s/^$1: *//" | sed 's/^"\(.*\)"$/\1/'; }

ITERATION=$(fm iteration)
MAX_ITERATIONS=$(fm max_iterations)
COMPLETION_PROMISE=$(fm completion_promise)
PAUSE_PROMISE=$(fm pause_promise)
# Breaker fields — absent in state files from ≤0.8.0; default them.
NO_PROGRESS_LIMIT=$(fm no_progress_limit)
LAST_STATE_HASH=$(fm last_state_hash)
STALL_COUNT=$(fm stall_count)
[[ "$NO_PROGRESS_LIMIT" =~ ^[0-9]+$ ]] || NO_PROGRESS_LIMIT=3
[[ "$STALL_COUNT" =~ ^[0-9]+$ ]] || STALL_COUNT=0

# ---- validate numeric fields (genuine corruption → remove) ----
if [[ ! "$ITERATION" =~ ^[0-9]+$ ]] || [[ ! "$MAX_ITERATIONS" =~ ^[0-9]+$ ]]; then
  LOG_METRIC "corrupt"
  echo "⚠️  Do-it loop: state file corrupted (iteration='$ITERATION', max_iterations='$MAX_ITERATIONS')." >&2
  echo "   Removing $RALPH_STATE_FILE. Run /do-it:ralph again to start fresh." >&2
  rm -f "$RALPH_STATE_FILE"
  exit 0
fi

# ---- max-iterations ceiling ----
if [[ $MAX_ITERATIONS -gt 0 ]] && [[ $ITERATION -ge $MAX_ITERATIONS ]]; then
  LOG_METRIC "max"
  echo "🛑 Do-it loop: max iterations ($MAX_ITERATIONS) reached. Inspect .do-it/progress.md, then /do-it:review or /do-it:ralph to continue."
  rm -f "$RALPH_STATE_FILE"
  exit 0
fi

# ---- no-progress circuit breaker ----
# Hash the repo state; unchanged hash across firings means the loop is spinning
# without producing anything. Non-git projects fall back to .do-it work-state
# mtimes (changes/ + specs/ only — loop.log and the memo are hook/loop
# bookkeeping and must not count as "progress").
if CURRENT_HASH=$( { git rev-parse HEAD 2>/dev/null; git status --porcelain 2>/dev/null; } | shasum 2>/dev/null | cut -c1-12 ) \
   && [[ -n "$CURRENT_HASH" ]]; then
  :
elif CURRENT_HASH=$( ls -laR .do-it/changes .do-it/specs 2>/dev/null | shasum 2>/dev/null | cut -c1-12 ) && [[ -n "$CURRENT_HASH" ]]; then
  :
else
  CURRENT_HASH="unhashable"
fi

if [[ "$CURRENT_HASH" != "unhashable" ]] && [[ "$CURRENT_HASH" == "$LAST_STATE_HASH" ]]; then
  STALL_COUNT=$((STALL_COUNT + 1))
else
  STALL_COUNT=0
fi

if [[ $NO_PROGRESS_LIMIT -gt 0 ]] && [[ $STALL_COUNT -ge $NO_PROGRESS_LIMIT ]]; then
  LOG_METRIC "stall"
  echo "🛑 Do-it loop: no repo change for $STALL_COUNT consecutive iterations — circuit breaker tripped."
  echo "   Read .do-it/loop-memo.md (Tried & failed) and .do-it/progress.md to see where it got stuck,"
  echo "   then /do-it:grill the blocker or /do-it:ralph to resume."
  rm -f "$RALPH_STATE_FILE"
  exit 0
fi

# ---- read the transcript (guarded) ----
if ! TRANSCRIPT_PATH=$(echo "$HOOK_INPUT" | jq -r '.transcript_path // empty' 2>/dev/null) || [[ -z "$TRANSCRIPT_PATH" ]]; then
  PAUSE_KEEP "could not read transcript_path from the hook input."
fi

if [[ ! -f "$TRANSCRIPT_PATH" ]]; then
  PAUSE_KEEP "transcript not found ($TRANSCRIPT_PATH)."
fi

# Collect the text of the last 3 assistant messages emitted AFTER the last
# genuine user prompt (tool results also arrive as type=="user" entries but
# carry tool_result content — those don't reset the window). Scanning several
# messages fixes the "promise emitted, then a short follow-up line" miss;
# bounding at the last user prompt prevents a stale promise from an earlier
# turn from ending the loop.
if ! LAST_OUTPUT=$(tail -n 300 "$TRANSCRIPT_PATH" 2>/dev/null | jq -rs '
  [ .[] | select(type == "object") ] as $lines
  | ([ range(0; $lines | length) | select(
        $lines[.].type == "user"
        and ((($lines[.].message.content | type) == "string")
             or ((($lines[.].message.content | type) == "array")
                 and ([$lines[.].message.content[]? | select(.type == "tool_result")] | length) == 0))
      ) ] | max // -1) as $lastUser
  | [ range(0; $lines | length) | select(. > $lastUser and $lines[.].type == "assistant") ]
  | map($lines[.].message.content
        | if type == "array" then map(select(.type == "text") | .text) | join("\n")
          elif type == "string" then . else "" end)
  | .[-3:] | join("\n")
' 2>/dev/null); then
  PAUSE_KEEP "could not parse the transcript JSON."
fi

if [[ -z "$LAST_OUTPUT" ]]; then
  PAUSE_KEEP "no assistant text found after the last user prompt."
fi

# ---- extract the LAST <promise>…</promise> (newest wins), whitespace-normalized ----
PROMISE_TEXT=$(echo "$LAST_OUTPUT" | perl -0777 -ne '
  my $last;
  while (/<promise>(.*?)<\/promise>/gs) { $last = $1 }
  if (defined $last) { $last =~ s/^\s+|\s+$//g; $last =~ s/\s+/ /g; print $last }
' 2>/dev/null) || PROMISE_TEXT=""

# ---- completion: every spec satisfied ----
if [[ -n "$PROMISE_TEXT" ]] && [[ "$COMPLETION_PROMISE" != "null" ]] && [[ -n "$COMPLETION_PROMISE" ]] \
   && [[ "$PROMISE_TEXT" = "$COMPLETION_PROMISE" ]]; then
  LOG_METRIC "complete"
  echo "✅ Do-it loop: <promise>$COMPLETION_PROMISE</promise> — every spec satisfied. Run /do-it:review to verify."
  rm -f "$RALPH_STATE_FILE"
  exit 0
fi

# ---- pause: a gate / checkpoint needs a human ----
if [[ -n "$PROMISE_TEXT" ]] && [[ "$PAUSE_PROMISE" != "null" ]] && [[ -n "$PAUSE_PROMISE" ]] \
   && [[ "$PROMISE_TEXT" = "$PAUSE_PROMISE" ]]; then
  LOG_METRIC "pause"
  echo "⏸  Do-it loop: <promise>$PAUSE_PROMISE</promise> — paused for a human checkpoint. See the last message and .do-it/progress.md (### Needs grill / ### Decision needed). Then: /do-it:grill (or /do-it:review in manual mode), or answer the question; resume with /do-it:ralph."
  rm -f "$RALPH_STATE_FILE"
  exit 0
fi

# Note on stop_hook_active: we deliberately ignore it. The runaway guards for
# this loop are the max_iterations ceiling and the no-progress breaker above —
# re-entering on a hook-driven stop is exactly the loop working as designed.

# ---- not done: continue the loop with the SAME contract ----
NEXT_ITERATION=$((ITERATION + 1))

PROMPT_TEXT=$(awk '/^---$/{i++; next} i>=2' "$RALPH_STATE_FILE" 2>/dev/null) || PROMPT_TEXT=""

if [[ -z "$PROMPT_TEXT" ]]; then
  LOG_METRIC "corrupt"
  echo "⚠️  Do-it loop: state file has no contract body. Stopping loop. Run /do-it:ralph again." >&2
  rm -f "$RALPH_STATE_FILE"
  exit 0
fi

# Atomically bump the counter and persist breaker state. Append breaker keys
# when a pre-0.9.0 state file lacks them (grep -q guards each).
TEMP_FILE="${RALPH_STATE_FILE}.tmp.$$"
{
  sed "s/^iteration: .*/iteration: $NEXT_ITERATION/" "$RALPH_STATE_FILE" \
  | sed "s/^last_state_hash: .*/last_state_hash: $CURRENT_HASH/" \
  | sed "s/^stall_count: .*/stall_count: $STALL_COUNT/"
} > "$TEMP_FILE"
if ! grep -q '^last_state_hash:' "$TEMP_FILE"; then
  awk -v h="$CURRENT_HASH" -v s="$STALL_COUNT" -v n="$NO_PROGRESS_LIMIT" '
    /^---$/ && ++c == 2 { print "last_state_hash: " h; print "stall_count: " s; print "no_progress_limit: " n }
    { print }
  ' "$TEMP_FILE" > "${TEMP_FILE}.2" && mv "${TEMP_FILE}.2" "$TEMP_FILE"
fi
mv "$TEMP_FILE" "$RALPH_STATE_FILE"

if [[ $MAX_ITERATIONS -gt 0 ]]; then
  CEILING="$MAX_ITERATIONS"
else
  CEILING="∞"
fi
SYSTEM_MSG="🔄 Do-it iteration $NEXT_ITERATION/$CEILING | done → <promise>$COMPLETION_PROMISE</promise>  ·  gate → <promise>$PAUSE_PROMISE</promise> (emit ONLY when genuinely true — never to escape the loop)"
if [[ $STALL_COUNT -gt 0 ]]; then
  SYSTEM_MSG="$SYSTEM_MSG | ⚠ no repo change for $STALL_COUNT iteration(s) — read .do-it/loop-memo.md 'Tried & failed' first; breaker trips at $NO_PROGRESS_LIMIT"
fi

ITERATION=$NEXT_ITERATION
LOG_METRIC "continue"

jq -n \
  --arg prompt "$PROMPT_TEXT" \
  --arg msg "$SYSTEM_MSG" \
  '{
    "decision": "block",
    "reason": $prompt,
    "systemMessage": $msg
  }'

exit 0
