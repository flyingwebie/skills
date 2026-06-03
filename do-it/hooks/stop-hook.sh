#!/bin/bash

# Do-it — Ralph loop Stop hook (in-session)
# Adapted from anthropics/claude-code ralph-wiggum plugin (stop-hook.sh).
#
# The whole Ralph loop now lives INSIDE the Claude Code session. There is no
# external bash runner and no `claude --print`. This hook intercepts the
# session's Stop event: while a loop is active it blocks the exit and feeds the
# SAME iteration contract back to the model, creating the self-referential loop.
#
# Active only while the state file exists:
#   .claude/do-it-ralph.local.md   (materialized by /do-it:ralph)
#
# Two clean exits (state file removed, loop ends):
#   <promise>COMPLETE</promise>  — every spec satisfied, no open changes
#   <promise>PAUSE</promise>     — a UI-first gate / checkpoint was reached; a
#                                  human should run /do-it:review, then resume
# Plus the hard ceiling: max_iterations.

set -euo pipefail

# Read hook input from stdin (advanced Stop hook API)
HOOK_INPUT=$(cat)

RALPH_STATE_FILE=".claude/do-it-ralph.local.md"

if [[ ! -f "$RALPH_STATE_FILE" ]]; then
  # No active loop — allow normal exit.
  exit 0
fi

# Guard against hook recursion: if Claude Code reports the stop was already
# triggered by this hook, don't re-enter.
STOP_HOOK_ACTIVE=$(echo "$HOOK_INPUT" | jq -r '.stop_hook_active // false' 2>/dev/null || echo "false")

# ---- parse YAML frontmatter ----
FRONTMATTER=$(sed -n '/^---$/,/^---$/{ /^---$/d; p; }' "$RALPH_STATE_FILE")
ITERATION=$(echo "$FRONTMATTER" | grep '^iteration:' | sed 's/iteration: *//')
MAX_ITERATIONS=$(echo "$FRONTMATTER" | grep '^max_iterations:' | sed 's/max_iterations: *//')
COMPLETION_PROMISE=$(echo "$FRONTMATTER" | grep '^completion_promise:' | sed 's/completion_promise: *//' | sed 's/^"\(.*\)"$/\1/')
PAUSE_PROMISE=$(echo "$FRONTMATTER" | grep '^pause_promise:' | sed 's/pause_promise: *//' | sed 's/^"\(.*\)"$/\1/')

# ---- validate numeric fields ----
if [[ ! "$ITERATION" =~ ^[0-9]+$ ]]; then
  echo "⚠️  Do-it loop: state file corrupted ('iteration' is not a number: '$ITERATION')." >&2
  echo "   Removing $RALPH_STATE_FILE. Run /do-it:ralph again to start fresh." >&2
  rm "$RALPH_STATE_FILE"
  exit 0
fi

if [[ ! "$MAX_ITERATIONS" =~ ^[0-9]+$ ]]; then
  echo "⚠️  Do-it loop: state file corrupted ('max_iterations' is not a number: '$MAX_ITERATIONS')." >&2
  echo "   Removing $RALPH_STATE_FILE. Run /do-it:ralph again to start fresh." >&2
  rm "$RALPH_STATE_FILE"
  exit 0
fi

# ---- max-iterations ceiling ----
if [[ $MAX_ITERATIONS -gt 0 ]] && [[ $ITERATION -ge $MAX_ITERATIONS ]]; then
  echo "🛑 Do-it loop: max iterations ($MAX_ITERATIONS) reached. Inspect .do-it/progress.md, then /do-it:review or /do-it:ralph to continue."
  rm "$RALPH_STATE_FILE"
  exit 0
fi

# ---- read last assistant message from the transcript ----
TRANSCRIPT_PATH=$(echo "$HOOK_INPUT" | jq -r '.transcript_path')

# Fail-SAFE on transient transcript/parse problems: do NOT delete the state file.
# Allow this stop, but keep the loop "armed" so the user can resume with
# /do-it:ralph instead of the loop silently dying. (Deleting only happens on a
# genuine end: COMPLETE / PAUSE / max-iterations / unrecoverable corruption.)
PAUSE_KEEP() { # $1 = reason
  echo "⏸  Do-it loop paused — $1 The state file is kept; resume with /do-it:ralph." >&2
  exit 0
}

if [[ ! -f "$TRANSCRIPT_PATH" ]]; then
  PAUSE_KEEP "transcript not found ($TRANSCRIPT_PATH)."
fi

if ! grep -q '"role":"assistant"' "$TRANSCRIPT_PATH"; then
  PAUSE_KEEP "no assistant messages in transcript yet."
fi

LAST_LINE=$(grep '"role":"assistant"' "$TRANSCRIPT_PATH" | tail -1)
if [[ -z "$LAST_LINE" ]]; then
  PAUSE_KEEP "could not read the last assistant message."
fi

LAST_OUTPUT=$(echo "$LAST_LINE" | jq -r '
  .message.content |
  map(select(.type == "text")) |
  map(.text) |
  join("\n")
' 2>&1)

if [[ $? -ne 0 ]]; then
  PAUSE_KEEP "could not parse the assistant message JSON."
fi

if [[ -z "$LAST_OUTPUT" ]]; then
  PAUSE_KEEP "the last assistant message had no text content."
fi

# ---- extract the FIRST <promise>…</promise> content, whitespace-normalized ----
PROMISE_TEXT=$(echo "$LAST_OUTPUT" | perl -0777 -pe 's/.*?<promise>(.*?)<\/promise>.*/$1/s; s/^\s+|\s+$//g; s/\s+/ /g' 2>/dev/null || echo "")

# ---- completion: every spec satisfied ----
if [[ -n "$PROMISE_TEXT" ]] && [[ "$COMPLETION_PROMISE" != "null" ]] && [[ -n "$COMPLETION_PROMISE" ]] \
   && [[ "$PROMISE_TEXT" = "$COMPLETION_PROMISE" ]]; then
  echo "✅ Do-it loop: <promise>$COMPLETION_PROMISE</promise> — every spec satisfied. Run /do-it:review to verify."
  rm "$RALPH_STATE_FILE"
  exit 0
fi

# ---- pause: a gate / checkpoint needs a human ----
if [[ -n "$PROMISE_TEXT" ]] && [[ "$PAUSE_PROMISE" != "null" ]] && [[ -n "$PAUSE_PROMISE" ]] \
   && [[ "$PROMISE_TEXT" = "$PAUSE_PROMISE" ]]; then
  echo "⏸  Do-it loop: <promise>$PAUSE_PROMISE</promise> — paused for a human checkpoint. See the last message and .do-it/progress.md (### Needs grill / ### Decision needed). Then: /do-it:grill (or /do-it:review in manual mode), or answer the question; resume with /do-it:ralph."
  rm "$RALPH_STATE_FILE"
  exit 0
fi

# Safety net: if Claude Code already flagged this stop as hook-driven and we have
# nothing actionable, fall through to a normal exit rather than spin.
if [[ "$STOP_HOOK_ACTIVE" == "true" ]] && [[ -z "$PROMISE_TEXT" ]] && [[ $MAX_ITERATIONS -eq 0 ]]; then
  : # still loop — infinite mode is opt-in via max_iterations 0
fi

# ---- not done: continue the loop with the SAME contract ----
NEXT_ITERATION=$((ITERATION + 1))

# Prompt body = everything after the closing frontmatter ---.
PROMPT_TEXT=$(awk '/^---$/{i++; next} i>=2' "$RALPH_STATE_FILE")

if [[ -z "$PROMPT_TEXT" ]]; then
  echo "⚠️  Do-it loop: state file has no contract body. Stopping loop. Run /do-it:ralph again." >&2
  rm "$RALPH_STATE_FILE"
  exit 0
fi

# Atomically bump the iteration counter (portable across macOS/Linux).
TEMP_FILE="${RALPH_STATE_FILE}.tmp.$$"
sed "s/^iteration: .*/iteration: $NEXT_ITERATION/" "$RALPH_STATE_FILE" > "$TEMP_FILE"
mv "$TEMP_FILE" "$RALPH_STATE_FILE"

if [[ $MAX_ITERATIONS -gt 0 ]]; then
  CEILING="$MAX_ITERATIONS"
else
  CEILING="∞"
fi
SYSTEM_MSG="🔄 Do-it iteration $NEXT_ITERATION/$CEILING | done → <promise>$COMPLETION_PROMISE</promise>  ·  gate → <promise>$PAUSE_PROMISE</promise> (emit ONLY when genuinely true — never to escape the loop)"

# Block the stop and feed the contract back as the next turn's input.
jq -n \
  --arg prompt "$PROMPT_TEXT" \
  --arg msg "$SYSTEM_MSG" \
  '{
    "decision": "block",
    "reason": $prompt,
    "systemMessage": $msg
  }'

exit 0
