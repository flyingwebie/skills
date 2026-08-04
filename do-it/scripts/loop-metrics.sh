#!/bin/bash
# Do-it — deterministic loop metrics.
# Counts come from .do-it/loop.log (written by the Stop hook) and
# .do-it/progress.md (review verdicts). Skills interpret; this script counts.
#
# Usage: loop-metrics.sh [project-root]
# Output (single summary line + breakdown):
#   tasks N | reviews V | pass-rate P% | revise R | reject J | gates G | stalls S | pause_keeps K | iterations I
#
# v0.10: tasks are counted from the one-line task entries in progress.md, not
# from review verdicts — at the default per-feature cadence one verdict covers a
# whole feature, so PASS+REVISE counts features. Pre-0.10 projects (no one-line
# entries) fall back to the old derivation so their history still reads.

set -uo pipefail

ROOT="${1:-.}"
LOG="$ROOT/.do-it/loop.log"
PROGRESS="$ROOT/.do-it/progress.md"

count_log() { # $1 = outcome token
  if [[ -f "$LOG" ]]; then grep -c "| $1 |" "$LOG" 2>/dev/null || true; else echo 0; fi
}

ITERATIONS=$(count_log continue)
STALLS=$(count_log stall)
PAUSE_KEEPS=$(count_log pause_keep)
PAUSES=$(count_log pause)
COMPLETES=$(count_log complete)

PASS=0; REVISE=0; REJECT=0; TASK_LINES=0; GATES=0
if [[ -f "$PROGRESS" ]]; then
  PASS=$(grep -c '^\*\*Verdict:\*\* PASS' "$PROGRESS" 2>/dev/null || true)
  REVISE=$(grep -c '^\*\*Verdict:\*\* REVISE' "$PROGRESS" 2>/dev/null || true)
  REJECT=$(grep -c '^\*\*Verdict:\*\* REJECT' "$PROGRESS" 2>/dev/null || true)
  # One-line task entries. Three date forms are accepted so this keeps parsing
  # across format changes: "[2026-05-29]" (v0.10), "2026-05-29" and "05-29" (v0.11
  # caveman voice). Widening here rather than mandating brackets keeps existing
  # projects' progress.md readable — a silently-zero TASK_LINES falls through to
  # the verdict-derived estimate below, which at per-feature cadence counts
  # FEATURES, not tasks, and every metric downstream reads wrong.
  TASK_LINES=$(grep -cE '^- (\[[0-9]{4}-[0-9]{2}-[0-9]{2}\]|[0-9]{4}-[0-9]{2}-[0-9]{2}|[0-9]{2}-[0-9]{2}) [^ /]+/[A-Za-z0-9]+' "$PROGRESS" 2>/dev/null || true)
  GATES=$(grep -c '^### Gate passed' "$PROGRESS" 2>/dev/null || true)
fi

TOTAL_REVIEWED=$((PASS + REVISE + REJECT))

if [[ $TASK_LINES -gt 0 ]]; then
  TASKS=$TASK_LINES
  TASK_SRC="progress.md task entries"
else
  # pre-0.10 history: one review per task, so PASS+REVISE approximated tasks
  TASKS=$((PASS + REVISE))
  TASK_SRC="derived from verdicts (pre-0.10 format)"
fi

if [[ $TOTAL_REVIEWED -gt 0 ]]; then
  PASS_PCT=$((100 * PASS / TOTAL_REVIEWED))
else
  PASS_PCT=0
fi

echo "tasks $TASKS | reviews $TOTAL_REVIEWED | pass-rate ${PASS_PCT}% | revise $REVISE | reject $REJECT | gates $GATES | stalls $STALLS | pause_keeps $PAUSE_KEEPS | iterations $ITERATIONS"
echo "  tasks:   $TASKS ($TASK_SRC)"
echo "  reviews: $TOTAL_REVIEWED total ($PASS pass / $REVISE revise / $REJECT reject) — one per feature at the default cadence"
echo "  loop:    $ITERATIONS continues, $PAUSES pauses, $COMPLETES completes, $STALLS stall-trips, $PAUSE_KEEPS pause-keeps"
if [[ ! -f "$LOG" ]]; then echo "  note:    no .do-it/loop.log yet (loop metrics start with the first hook firing)"; fi
if [[ ! -f "$PROGRESS" ]]; then echo "  note:    no .do-it/progress.md yet"; fi
