#!/usr/bin/env bash
# do-it/scripts/loop-guard.sh — the loop's deterministic stop decision.
#
# `/do-it:loop` runs on Claude Code's native loop primitive, which re-feeds the
# work prompt until the model decides to stop. Model judgment is the wrong thing
# to hang a stop condition on, so this script owns it: it reads the project's
# real state off disk and answers one question — keep going, done, or stop.
#
# Usage:
#   loop-guard.sh start [--max N] [--root DIR]   begin a run (resets counters)
#   loop-guard.sh check [--root DIR]             one iteration decision (default)
#   loop-guard.sh status [--root DIR]            same as check, no counter bump
#   loop-guard.sh stop [--root DIR]              end the run, clear state
#
# Exit codes (this is the contract the loop reads):
#   0  → state=working    keep looping
#   10 → state=complete   F0 (when required) + every PRD feature shipped, no open changes
#   20 → state=stop       blocked / stalled / iteration ceiling — hand back to a human
#   2  → usage or environment error
#
# Every run prints `exit_code=` and `stop_class=` beside `reason=` and `next=`, so
# the caller reports the stop without a guess. The caller MUST print the reason and
# the next line to the user, exactly as they are: skills/loop-runner/SKILL.md
# § Stop report holds the template. A stop the user cannot read is a stop the user
# cannot clear.
#
# stop_class values: blocked · rejected · empty · ceiling · stalled · none
#
# State lives in .do-it/loop-state (KEY=VALUE). Every check also appends one line
# to .do-it/loop.log in the same format the Stop hook uses, so scripts/loop-metrics.sh
# reports on native-loop runs and hook-driven runs identically.

set -uo pipefail

CMD="check"
ROOT="."
MAX=""

case "${1:-}" in
  start|check|status|stop) CMD="$1"; shift ;;
esac

while [ $# -gt 0 ]; do
  case "$1" in
    --max)  MAX="${2:-}"; shift 2 ;;
    --root) ROOT="${2:-.}"; shift 2 ;;
    -h|--help) sed -n '3,26p' "$0"; exit 0 ;;
    *) echo "loop-guard: unknown argument '$1'" >&2; exit 2 ;;
  esac
done

DOIT="$ROOT/.do-it"
STATE_FILE="$DOIT/loop-state"
LOG="$DOIT/loop.log"
CHANGES="$DOIT/changes"
PRD="$DOIT/specs/prd.md"

if [ ! -d "$DOIT" ]; then
  # Print the whole quartet. A caller that always prints reason= and next= must
  # never find one of them missing.
  echo "state=stop"
  echo "exit_code=20"
  echo "stop_class=empty"
  echo "reason=no .do-it/ directory. This project has no Do-it state."
  echo "next=/do-it:prd for a new project, or /do-it:map for existing code"
  exit 20
fi

# ── state file helpers ──────────────────────────────────────────────────────
sget() { [ -f "$STATE_FILE" ] && grep -E "^$1=" "$STATE_FILE" 2>/dev/null | tail -1 | cut -d= -f2- || true; }
sput() {
  local k="$1" v="$2" tmp
  tmp="$STATE_FILE.tmp.$$"
  { [ -f "$STATE_FILE" ] && grep -vE "^$k=" "$STATE_FILE" 2>/dev/null; echo "$k=$v"; } > "$tmp" 2>/dev/null
  mv -f "$tmp" "$STATE_FILE" 2>/dev/null
}

if [ "$CMD" = "stop" ]; then
  rm -f "$STATE_FILE"
  echo "state=stopped"
  echo "exit_code=0"
  echo "stop_class=none"
  echo "reason=the loop state is clear. A human ended the run."
  echo "next=/do-it:status, or /do-it:loop to start again"
  exit 0
fi

# `start` resets the counters and reports the opening position without consuming
# an iteration — the first `check` is iteration 1.
READONLY_RUN=0
[ "$CMD" = "status" ] && READONLY_RUN=1

if [ "$CMD" = "start" ]; then
  rm -f "$STATE_FILE"
  : > "$STATE_FILE"
  sput iteration 0
  sput max_iterations "${MAX:-20}"
  sput stall_count 0
  sput last_state_hash ""
  sput started_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  READONLY_RUN=1
fi

[ -f "$STATE_FILE" ] || { : > "$STATE_FILE"; sput iteration 0; sput max_iterations "${MAX:-20}"; sput stall_count 0; sput last_state_hash ""; }

ITER=$(sget iteration);        ITER=${ITER:-0}
MAXI=$(sget max_iterations);   MAXI=${MAXI:-20}
STALL=$(sget stall_count);     STALL=${STALL:-0}
LASTH=$(sget last_state_hash)
[ -n "$MAX" ] && MAXI="$MAX"

NO_PROGRESS_LIMIT=3
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
if [ -x "$SCRIPT_DIR/meta-config.sh" ]; then
  V=$("$SCRIPT_DIR/meta-config.sh" resolve no_progress_limit --root "$ROOT" 2>/dev/null)
  [ -n "$V" ] && NO_PROGRESS_LIMIT="$V"
fi

# ── work state: open changes, unchecked tasks, gate, verdict ────────────────
OPEN_CHANGES=0
UNCHECKED=0
CURRENT_CHANGE="-"
GATE="n/a"

if [ -d "$CHANGES" ]; then
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    case "$d" in *"/archive"*) continue ;; esac
    OPEN_CHANGES=$((OPEN_CHANGES + 1))
    [ "$CURRENT_CHANGE" = "-" ] && CURRENT_CHANGE="$(basename "$d")"
    if [ -f "$d/tasks.md" ]; then
      N=$(grep -cE '^[-*]? *\[ \]' "$d/tasks.md" 2>/dev/null || echo 0)
      UNCHECKED=$((UNCHECKED + N))
    fi
  done <<EOF
$(find "$CHANGES" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | LC_ALL=C sort)
EOF
fi

if [ "$CURRENT_CHANGE" != "-" ] && [ -f "$CHANGES/$CURRENT_CHANGE/tasks.md" ]; then
  if grep -q 'UI-first review gate' "$CHANGES/$CURRENT_CHANGE/tasks.md" 2>/dev/null; then
    if grep -q '<!-- gate-passed:' "$CHANGES/$CURRENT_CHANGE/tasks.md" 2>/dev/null; then GATE="passed"; else GATE="pending"; fi
  fi
fi

# UI projects must archive F0-foundation before PRD features can complete.
FOUNDATION_REQUIRED=0
FOUNDATION_PENDING=0
if [ -x "$SCRIPT_DIR/meta-config.sh" ]; then
  PTYPE=$("$SCRIPT_DIR/meta-config.sh" resolve project_type --root "$ROOT" 2>/dev/null)
  PLATFORMS=$("$SCRIPT_DIR/meta-config.sh" resolve platforms --root "$ROOT" 2>/dev/null)
  if [ "$PTYPE" = "software" ] && { { [ -n "$PLATFORMS" ] && [ "$PLATFORMS" != "[]" ]; } || [ -f "$DOIT/design/foundation.json" ]; }; then
    FOUNDATION_REQUIRED=1
    FOUNDATION_PENDING=1
    if [ -d "$CHANGES/archive" ] && find "$CHANGES/archive" -mindepth 1 -maxdepth 1 -type d -name '*F0-foundation*' -print -quit 2>/dev/null | grep -q .; then
      FOUNDATION_PENDING=0
    fi
  fi
fi

# PRD features with no change folder anywhere (open or archived) = not started.
FEATURES_TOTAL=0
FEATURES_PENDING=0
PENDING_IDS=""
if [ -f "$PRD" ]; then
  while IFS= read -r fid; do
    [ -n "$fid" ] || continue
    FEATURES_TOTAL=$((FEATURES_TOTAL + 1))
    if ! find "$CHANGES" -maxdepth 2 -type d -name "*${fid}-*" 2>/dev/null | grep -q .; then
      FEATURES_PENDING=$((FEATURES_PENDING + 1))
      PENDING_IDS="$PENDING_IDS $fid"
    fi
  done <<EOF
$(grep -oE '^#{2,4} +(F[0-9]+)\b' "$PRD" 2>/dev/null | grep -oE 'F[0-9]+' | LC_ALL=C sort -u)
EOF
fi

LAST_VERDICT="none"
BLOCKED_REASON=""
PROGRESS="$DOIT/progress.md"
if [ -f "$PROGRESS" ]; then
  V=$(grep -E '^\*\*Verdict:\*\* (PASS|REVISE|REJECT)' "$PROGRESS" 2>/dev/null | tail -1 | sed -E 's/^\*\*Verdict:\*\* //')
  [ -n "$V" ] && LAST_VERDICT="$V"

  # An unresolved human checkpoint blocks the loop.
  #
  # This scan is deliberately WINDOW-INDEPENDENT. It used to read `tail -60`, which
  # made the safety property depend on how verbose the preceding entries were: a long
  # review block appended after a checkpoint pushed that checkpoint out of the window,
  # the guard reported state=working, and the loop raced past a decision a human owed.
  # Whole-file scan + an explicit resolution marker fails SAFE instead (an unmarked
  # checkpoint keeps the loop stopped, which is the recoverable direction).
  #
  # A checkpoint is OPEN iff it appears after the last '### Resolved' marker.
  # Clearing one means appending: '### Resolved — <one line on what was decided>'.
  CP_LINE=$(grep -nE '^### (Decision needed|Needs grill)' "$PROGRESS" 2>/dev/null | tail -1 | cut -d: -f1)
  RS_LINE=$(grep -nE '^### Resolved' "$PROGRESS" 2>/dev/null | tail -1 | cut -d: -f1)
  if [ -n "$CP_LINE" ] && [ "$CP_LINE" -gt "${RS_LINE:-0}" ]; then
    CP_KIND=$(sed -n "${CP_LINE}p" "$PROGRESS" 2>/dev/null)
    case "$CP_KIND" in
      *'Needs grill'*) BLOCKED_REASON="a '### Needs grill' block is open in progress.md (line $CP_LINE) — run /do-it:grill, then append '### Resolved — …'" ;;
      *)               BLOCKED_REASON="a '### Decision needed' block is open in progress.md (line $CP_LINE) — decide, then append '### Resolved — …'" ;;
    esac
  fi
fi

# ── no-progress hash (content-sensitive; loop bookkeeping excluded) ──────────
if   command -v shasum  >/dev/null 2>&1; then HASH_CMD=(shasum)
elif command -v sha1sum >/dev/null 2>&1; then HASH_CMD=(sha1sum)
elif command -v md5sum  >/dev/null 2>&1; then HASH_CMD=(md5sum)
elif command -v md5     >/dev/null 2>&1; then HASH_CMD=(md5)
else HASH_CMD=(); fi

BOOKKEEPING_RE='\.do-it/loop\.log|\.do-it/loop-memo\.md|\.do-it/loop-state'
BOOKKEEPING_EXCLUDES=(':(exclude).do-it/loop.log' ':(exclude).do-it/loop-memo.md' ':(exclude).do-it/loop-state')

doit_state_hash() {
  find "$CHANGES" "$DOIT/specs" -type f 2>/dev/null \
    ! -name 'loop.log' ! -name 'loop-memo.md' ! -name 'loop-state' \
    -exec "${HASH_CMD[@]}" {} + 2>/dev/null | LC_ALL=C sort
}

CURRENT_HASH="unhashable"
if [ ${#HASH_CMD[@]} -gt 0 ]; then
  if git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    H=$( {
      git -C "$ROOT" for-each-ref --format='%(refname) %(objectname)' refs/heads 2>/dev/null
      git -C "$ROOT" worktree list --porcelain 2>/dev/null
      git -C "$ROOT" status --porcelain -uall 2>/dev/null | grep -Ev "$BOOKKEEPING_RE"
      git -C "$ROOT" diff HEAD -- . "${BOOKKEEPING_EXCLUDES[@]}" 2>/dev/null
      doit_state_hash
    } | "${HASH_CMD[@]}" 2>/dev/null | cut -c1-12 )
    [ -n "$H" ] && CURRENT_HASH="$H"
  else
    H=$( doit_state_hash | "${HASH_CMD[@]}" 2>/dev/null | cut -c1-12 )
    [ -n "$H" ] && CURRENT_HASH="$H"
  fi
fi

if [ "$READONLY_RUN" -eq 0 ]; then
  if [ "$CURRENT_HASH" != "unhashable" ] && [ "$CURRENT_HASH" = "$LASTH" ]; then
    STALL=$((STALL + 1))
  else
    STALL=0
  fi
  # Count this iteration BEFORE deciding, so the ceiling and the reported
  # `iteration=` refer to the same run. Incrementing afterwards let the loop
  # take one extra pass past `max_iterations`.
  ITER=$((ITER + 1))
fi

# ── decide ──────────────────────────────────────────────────────────────────
# Every branch sets three things: the state, why, and what clears it. A branch
# that sets a REASON without a NEXT leaves the user with a stop and no exit.
STATE="working"
STOP_CLASS="none"
REASON=""
NEXT=""

if [ -n "$BLOCKED_REASON" ]; then
  STATE="stop"; STOP_CLASS="blocked"
  REASON="blocked: $BLOCKED_REASON"; NEXT="resolve it, then /do-it:loop to resume"
elif [ "$LAST_VERDICT" = "REJECT" ]; then
  STATE="stop"; STOP_CLASS="rejected"
  REASON="the last review verdict was REJECT. Never build again on a REJECT."; NEXT="/do-it:grill, then /do-it:loop"
elif [ "$OPEN_CHANGES" -eq 0 ] && [ "$FOUNDATION_PENDING" -eq 0 ] && [ "$FEATURES_PENDING" -eq 0 ] && [ "$FEATURES_TOTAL" -gt 0 ]; then
  STATE="complete"
  REASON="Do-it archived the F0 foundation. No change is open. Every PRD feature has a change folder."; NEXT="/do-it:status, or /do-it:prd to add scope"
elif [ "$OPEN_CHANGES" -eq 0 ] && [ "$FEATURES_TOTAL" -eq 0 ]; then
  STATE="stop"; STOP_CLASS="empty"
  REASON="no change is open and the PRD lists no feature. The loop has no work."; NEXT="/do-it:prd"
elif [ "$MAXI" -gt 0 ] && [ "$ITER" -ge "$MAXI" ]; then
  STATE="stop"; STOP_CLASS="ceiling"
  REASON="the loop reached the iteration ceiling ($ITER/$MAXI)."; NEXT="/do-it:status, then /do-it:loop $((MAXI * 2)) to continue"
elif [ "$NO_PROGRESS_LIMIT" -gt 0 ] && [ "$STALL" -ge "$NO_PROGRESS_LIMIT" ]; then
  STATE="stop"; STOP_CLASS="stalled"
  REASON="the repository did not change for $STALL iterations. The loop makes no progress."; NEXT="read .do-it/loop-memo.md § 'Tried & failed', then /do-it:grill"
else
  STATE="working"
  if [ "$FOUNDATION_PENDING" -eq 1 ]; then
    REASON="Do-it has not archived the UI foundation."; NEXT="/do-it:build (creates or advances F0-foundation)"
  elif [ "$OPEN_CHANGES" -eq 0 ]; then
    REASON="Do-it has not started ${FEATURES_PENDING} PRD feature(s):${PENDING_IDS}"; NEXT="/do-it:build (bootstraps the next change)"
  elif [ "$GATE" = "pending" ] && [ "$UNCHECKED" -gt 0 ]; then
    REASON="$UNCHECKED task(s) are open in $OPEN_CHANGES change(s). $CURRENT_CHANGE waits at the UI-first gate."; NEXT="/do-it:build"
  elif [ "$UNCHECKED" -eq 0 ]; then
    REASON="every task in $CURRENT_CHANGE is checked. The feature review comes before the archive."; NEXT="/do-it:review $CURRENT_CHANGE"
  else
    REASON="$UNCHECKED task(s) are open in $OPEN_CHANGES change(s)."; NEXT="/do-it:build"
  fi
fi

case "$STATE" in
  working)  EXIT_CODE=0 ;;
  complete) EXIT_CODE=10 ;;
  *)        EXIT_CODE=20 ;;
esac

if [ "$READONLY_RUN" -eq 0 ]; then
  sput iteration "$ITER"
  sput max_iterations "$MAXI"
  sput stall_count "$STALL"
  sput last_state_hash "$CURRENT_HASH"
  case "$STATE" in
    working)  OUTCOME="continue" ;;
    complete) OUTCOME="complete" ;;
    *)        if [ "$STALL" -ge "$NO_PROGRESS_LIMIT" ] && [ "$NO_PROGRESS_LIMIT" -gt 0 ]; then OUTCOME="stall"; else OUTCOME="pause"; fi ;;
  esac
  HEAD_SHA=$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo "-")
  printf '%s | %s | %s | %s | %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$ITER" "$OUTCOME" "$HEAD_SHA" "$STALL" >> "$LOG" 2>/dev/null
fi

cat <<EOF
state=$STATE
exit_code=$EXIT_CODE
stop_class=$STOP_CLASS
iteration=$ITER
max_iterations=$MAXI
open_changes=$OPEN_CHANGES
unchecked_tasks=$UNCHECKED
current_change=$CURRENT_CHANGE
gate=$GATE
foundation_required=$FOUNDATION_REQUIRED
foundation_pending=$FOUNDATION_PENDING
features_total=$FEATURES_TOTAL
features_pending=$FEATURES_PENDING
last_verdict=$LAST_VERDICT
stall_count=$STALL
no_progress_limit=$NO_PROGRESS_LIMIT
reason=$REASON
next=$NEXT
EOF

exit "$EXIT_CODE"
