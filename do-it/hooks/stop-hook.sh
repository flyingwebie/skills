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
# Every one of those paths prints a STOP_REPORT: a headline, then a `reason=`
# line and a `next=` line, in the same shape scripts/loop-guard.sh gives the
# native driver. A stop the user cannot read is a stop the user cannot clear.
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
# Every path that ends the loop prints this. The user must always read WHY the
# loop stopped and WHAT clears it — the same contract scripts/loop-guard.sh gives
# the native driver, in the same reason=/next= shape.
# $1 = headline  $2 = reason  $3 = next  $4 = stream (1 = stdout, 2 = stderr)
STOP_REPORT() {
  if [[ "${4:-1}" == "2" ]]; then
    { echo "$1"; echo ""; echo "reason=$2"; echo "next=$3"; } >&2
  else
    echo "$1"; echo ""; echo "reason=$2"; echo "next=$3"
  fi
}

LOG_METRIC() { # $1 = outcome (continue|complete|pause|pause_keep|max|stall|corrupt)
  if [[ -d ".do-it" ]]; then
    if [[ ! -f "$LOOP_LOG" ]]; then
      echo "# do-it loop log — ts | iter | outcome | head | stall" > "$LOOP_LOG"
    fi
    echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) | iter ${ITERATION:-?}/${MAX_ITERATIONS:-?} | $1 | ${CURRENT_HASH:-—} | stall ${STALL_COUNT:-0}" >> "$LOOP_LOG"
  fi
}

# Fail-SAFE on transient transcript/parse problems: do NOT delete the state
# file — but DISARM the loop, so the next unrelated turn isn't hijacked by a
# re-fed contract. /do-it:ralph clears `paused` to resume.
PAUSE_KEEP() { # $1 = reason
  LOG_METRIC "pause_keep"
  if ! grep -q '^paused:' "$RALPH_STATE_FILE" 2>/dev/null; then
    TMP_P="${RALPH_STATE_FILE}.tmp.p.$$"
    awk 'NR==1 && /^---$/ {print; print "paused: true"; next} {print}' "$RALPH_STATE_FILE" > "$TMP_P" 2>/dev/null \
      && mv "$TMP_P" "$RALPH_STATE_FILE"
  else
    sed 's/^paused: .*/paused: true/' "$RALPH_STATE_FILE" > "${RALPH_STATE_FILE}.tmp.p.$$" 2>/dev/null \
      && mv "${RALPH_STATE_FILE}.tmp.p.$$" "$RALPH_STATE_FILE"
  fi
  STOP_REPORT "⏸  The Do-it loop stopped. The hook disarmed it." \
    "$1" \
    "/do-it:ralph to resume — the state file is kept, and it stays disarmed until then" 2
  exit 0
}

# ---- parse YAML frontmatter (guarded) ----
# Only the block between the FIRST two `---` lines. A plain sed range would
# restart on every later `---` in the contract body and fold body text in.
FRONTMATTER=$(awk 'NR==1 && /^---$/ {inside=1; next} inside && /^---$/ {exit} inside' "$RALPH_STATE_FILE" 2>/dev/null) || FRONTMATTER=""
fm() { echo "$FRONTMATTER" | grep "^$1:" | head -1 | sed "s/^$1: *//" | sed 's/^"\(.*\)"$/\1/'; }

ITERATION=$(fm iteration)
MAX_ITERATIONS=$(fm max_iterations)
COMPLETION_PROMISE=$(fm completion_promise)
PAUSE_PROMISE=$(fm pause_promise)
# Breaker fields — absent in state files from ≤0.8.0; default them.
NO_PROGRESS_LIMIT=$(fm no_progress_limit)
LAST_STATE_HASH=$(fm last_state_hash)
STALL_COUNT=$(fm stall_count)
PAUSED=$(fm paused)
[[ "$NO_PROGRESS_LIMIT" =~ ^[0-9]+$ ]] || NO_PROGRESS_LIMIT=3
[[ "$STALL_COUNT" =~ ^[0-9]+$ ]] || STALL_COUNT=0

# Disarmed by a previous PAUSE_KEEP — stay out of the way until /do-it:ralph resumes.
if [[ "$PAUSED" == "true" ]]; then
  exit 0
fi

# ---- validate numeric fields (genuine corruption → remove) ----
if [[ ! "$ITERATION" =~ ^[0-9]+$ ]] || [[ ! "$MAX_ITERATIONS" =~ ^[0-9]+$ ]]; then
  LOG_METRIC "corrupt"
  STOP_REPORT "⚠️  The Do-it loop stopped. The state file is not readable." \
    "the state file is corrupt (iteration='$ITERATION', max_iterations='$MAX_ITERATIONS'). The hook removes $RALPH_STATE_FILE." \
    "/do-it:ralph to start again" 2
  rm -f "$RALPH_STATE_FILE"
  exit 0
fi

# ---- max-iterations ceiling ----
if [[ $MAX_ITERATIONS -gt 0 ]] && [[ $ITERATION -ge $MAX_ITERATIONS ]]; then
  LOG_METRIC "max"
  STOP_REPORT "🛑 The Do-it loop stopped at its ceiling." \
    "the loop reached the iteration ceiling ($ITERATION/$MAX_ITERATIONS)." \
    "read .do-it/progress.md, then /do-it:review or /do-it:ralph to continue"
  rm -f "$RALPH_STATE_FILE"
  exit 0
fi

# ---- no-progress circuit breaker ----
# Hash the repo state; unchanged hash across firings means the loop is spinning
# without producing anything. The hash must be CONTENT-sensitive: `git status
# --porcelain` alone prints the same line for an already-modified file no matter
# how much it changes, so a long task editing uncommitted files would look
# stalled. `git diff HEAD` covers tracked content; the untracked listing covers
# new/growing files. Non-git projects fall back to .do-it work-state mtimes
# (changes/ + specs/ only — loop.log and the memo are hook/loop bookkeeping and
# must not count as "progress").
# Loop bookkeeping must NOT count as progress — the hook writes loop.log on every
# firing and the model rewrites the memo every cycle, which would otherwise make
# the hash change forever and the breaker never trip.
BOOKKEEPING_RE='\.do-it/loop\.log|\.do-it/loop-memo\.md|\.claude/do-it-ralph\.local\.md'
BOOKKEEPING_EXCLUDES=(
  ':(exclude).do-it/loop.log'
  ':(exclude).do-it/loop-memo.md'
  ':(exclude).claude/do-it-ralph.local.md'
)

# Portable content hasher (shasum on macOS, sha1sum on most Linux, md5 as last resort).
if command -v shasum >/dev/null 2>&1;   then HASH_CMD=(shasum)
elif command -v sha1sum >/dev/null 2>&1; then HASH_CMD=(sha1sum)
elif command -v md5sum >/dev/null 2>&1;  then HASH_CMD=(md5sum)
elif command -v md5 >/dev/null 2>&1;     then HASH_CMD=(md5)
else
  HASH_CMD=()
  echo "⚠️  Do-it loop: no shasum/sha1sum/md5 found — the no-progress breaker is disabled." >&2
fi

# `.do-it/` work state, hashed by CONTENT. Folded in unconditionally (not just as
# a non-git fallback): `git status --porcelain` collapses an untracked directory
# to a single `?? .do-it/` line, which hides bootstrap and every pre-commit task
# cycle from the breaker.
# NOTE: never pipe a possibly-empty file list into xargs here — with no input,
# xargs still runs the hasher, which then reads the hook's own stdin. `find
# -exec … +` simply doesn't run when nothing matches.
doit_state_hash() {
  find .do-it/changes .do-it/specs -type f 2>/dev/null \
    ! -name 'loop.log' ! -name 'loop-memo.md' \
    -exec "${HASH_CMD[@]}" {} + 2>/dev/null | LC_ALL=C sort
}

# Sizes/mtimes of untracked files (content growth the porcelain line can't show).
untracked_state() {
  local list
  list=$(git ls-files -o --exclude-standard 2>/dev/null | grep -Ev "$BOOKKEEPING_RE" | head -500)
  [[ -z "$list" ]] && return 0
  printf '%s\n' "$list" | tr '\n' '\0' | xargs -0 ls -ld 2>/dev/null
}

if [[ ${#HASH_CMD[@]} -eq 0 ]]; then
  CURRENT_HASH="unhashable"
elif CURRENT_HASH=$( {
      # Every branch tip, so commits made inside a worktree (use_worktrees: true)
      # count as progress even though the main tree's HEAD never moves.
      git for-each-ref --format='%(refname) %(objectname)' refs/heads 2>/dev/null
      git worktree list --porcelain 2>/dev/null
      # -uall expands untracked directories to individual files.
      git status --porcelain -uall 2>/dev/null | grep -Ev "$BOOKKEEPING_RE"
      # Tracked content: porcelain prints the same line however much a file changes.
      git diff HEAD -- . "${BOOKKEEPING_EXCLUDES[@]}" 2>/dev/null
      # Untracked content (size/mtime is enough to see a file growing).
      untracked_state
      doit_state_hash
    } | "${HASH_CMD[@]}" 2>/dev/null | cut -c1-12 ) \
   && [[ -n "$CURRENT_HASH" ]] && git rev-parse --git-dir >/dev/null 2>&1; then
  :
elif CURRENT_HASH=$( doit_state_hash | "${HASH_CMD[@]}" 2>/dev/null | cut -c1-12 ) && [[ -n "$CURRENT_HASH" ]]; then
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
  STOP_REPORT "🛑 The Do-it loop stopped. The no-progress breaker tripped." \
    "the repository did not change for $STALL_COUNT iterations. The loop makes no progress." \
    "read .do-it/loop-memo.md (Tried & failed) and .do-it/progress.md, then /do-it:grill the blocker"
  rm -f "$RALPH_STATE_FILE"
  exit 0
fi

# ---- read the last assistant output (Codex-native, Claude-compatible) ----
# Codex gives Stop hooks the stable `last_assistant_message` field. Prefer it
# over parsing the transcript, whose format is explicitly unstable. Claude Code
# does not provide that field, so keep the bounded transcript fallback.
LAST_OUTPUT=$(printf '%s' "$HOOK_INPUT" | jq -r '.last_assistant_message // empty' 2>/dev/null) || LAST_OUTPUT=""

if [[ -z "$LAST_OUTPUT" ]]; then
  if ! TRANSCRIPT_PATH=$(printf '%s' "$HOOK_INPUT" | jq -r '.transcript_path // empty' 2>/dev/null) || [[ -z "$TRANSCRIPT_PATH" ]]; then
    PAUSE_KEEP "could not read the last assistant message or transcript_path from the hook input."
  fi

  if [[ ! -f "$TRANSCRIPT_PATH" ]]; then
    PAUSE_KEEP "transcript not found ($TRANSCRIPT_PATH)."
  fi

  # Collect the text of the last 3 assistant messages emitted AFTER the last
  # genuine user prompt. This path is retained for Claude Code compatibility.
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
fi

if [[ -z "$LAST_OUTPUT" ]]; then
  PAUSE_KEEP "no assistant text found after the last user prompt."
fi

# ---- extract the LAST <promise>…</promise> (newest wins), whitespace-normalized ----
if command -v perl >/dev/null 2>&1; then
  PROMISE_TEXT=$(echo "$LAST_OUTPUT" | perl -0777 -ne '
    my $last;
    while (/<promise>(.*?)<\/promise>/gs) { $last = $1 }
    if (defined $last) { $last =~ s/^\s+|\s+$//g; $last =~ s/\s+/ /g; print $last }
  ' 2>/dev/null) || PROMISE_TEXT=""
else
  # Without perl the stop tokens would never match and the loop would run to the
  # ceiling — degrade to an awk scan rather than failing silently.
  PROMISE_TEXT=$(echo "$LAST_OUTPUT" | tr '\n' ' ' | awk '{
    while (match($0, /<promise>[^<]*<\/promise>/)) {
      t = substr($0, RSTART + 9, RLENGTH - 19); $0 = substr($0, RSTART + RLENGTH)
    }
    gsub(/^[ \t]+|[ \t]+$/, "", t); print t
  }' 2>/dev/null) || PROMISE_TEXT=""
fi

# ---- completion: every spec satisfied ----
if [[ -n "$PROMISE_TEXT" ]] && [[ "$COMPLETION_PROMISE" != "null" ]] && [[ -n "$COMPLETION_PROMISE" ]] \
   && [[ "$PROMISE_TEXT" = "$COMPLETION_PROMISE" ]]; then
  LOG_METRIC "complete"
  STOP_REPORT "✅ The Do-it loop finished. It emitted the $COMPLETION_PROMISE token." \
    "the loop reports every spec satisfied and no open change." \
    "/do-it:review to check it, or /do-it:status for the summary"
  rm -f "$RALPH_STATE_FILE"
  exit 0
fi

# ---- pause: a gate / checkpoint needs a human ----
if [[ -n "$PROMISE_TEXT" ]] && [[ "$PAUSE_PROMISE" != "null" ]] && [[ -n "$PAUSE_PROMISE" ]] \
   && [[ "$PROMISE_TEXT" = "$PAUSE_PROMISE" ]]; then
  LOG_METRIC "pause"
  STOP_REPORT "⏸  The Do-it loop stopped. It emitted the $PAUSE_PROMISE token for a human checkpoint." \
    "a checkpoint needs you. The last message and .do-it/progress.md hold it under '### Needs grill' or '### Decision needed'." \
    "answer it, or /do-it:grill (or /do-it:review in manual mode), then /do-it:ralph to resume"
  rm -f "$RALPH_STATE_FILE"
  exit 0
fi

# Note on stop_hook_active: we deliberately ignore it. The runaway guards for
# this loop are the max_iterations ceiling and the no-progress breaker above —
# re-entering on a hook-driven stop is exactly the loop working as designed.

# ---- not done: continue the loop with the SAME contract ----
NEXT_ITERATION=$((ITERATION + 1))

# Body = everything after the SECOND `---`. Print-then-count so `---` rules
# inside the contract body survive re-feeding.
PROMPT_TEXT=$(awk 'i>=2{print; next} /^---$/{i++}' "$RALPH_STATE_FILE" 2>/dev/null) || PROMPT_TEXT=""

if [[ -z "$PROMPT_TEXT" ]]; then
  LOG_METRIC "corrupt"
  STOP_REPORT "⚠️  The Do-it loop stopped. The state file has no contract body." \
    "the hook read $RALPH_STATE_FILE and found no contract under the frontmatter." \
    "/do-it:ralph to write the contract again" 2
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
# Add any breaker key the state file lacks (pre-0.9 files lack all three; a
# partially-upgraded file might lack just one — check each independently).
for key_pair in "last_state_hash:$CURRENT_HASH" "stall_count:$STALL_COUNT" "no_progress_limit:$NO_PROGRESS_LIMIT"; do
  key="${key_pair%%:*}"; val="${key_pair#*:}"
  if ! grep -q "^${key}:" "$TEMP_FILE"; then
    awk -v line="${key}: ${val}" '
      /^---$/ && ++c == 2 { print line }
      { print }
    ' "$TEMP_FILE" > "${TEMP_FILE}.2" && mv "${TEMP_FILE}.2" "$TEMP_FILE"
  fi
done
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
