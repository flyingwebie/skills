#!/bin/bash
# Do-it — deterministic loop metrics.
# Counts come from .do-it/loop.log (written by the Stop hook) and
# .do-it/progress.md (review verdicts). Skills interpret; this script counts.
#
# Usage: loop-metrics.sh [project-root]
# Output (single summary line + breakdown):
#   tasks N | pass-first-try P% | revise R | reject J | stalls S | pause_keeps K | iterations I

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

PASS=0; REVISE=0; REJECT=0
if [[ -f "$PROGRESS" ]]; then
  PASS=$(grep -c '^\*\*Verdict:\*\* PASS' "$PROGRESS" 2>/dev/null || true)
  REVISE=$(grep -c '^\*\*Verdict:\*\* REVISE' "$PROGRESS" 2>/dev/null || true)
  REJECT=$(grep -c '^\*\*Verdict:\*\* REJECT' "$PROGRESS" 2>/dev/null || true)
fi

TASKS=$((PASS + REVISE))   # REVISE tasks completed after iterate; REJECTs were re-queued
TOTAL_REVIEWED=$((PASS + REVISE + REJECT))
if [[ $TOTAL_REVIEWED -gt 0 ]]; then
  PASS_PCT=$((100 * PASS / TOTAL_REVIEWED))
else
  PASS_PCT=0
fi

echo "tasks $TASKS | pass-first-try ${PASS_PCT}% | revise $REVISE | reject $REJECT | stalls $STALLS | pause_keeps $PAUSE_KEEPS | iterations $ITERATIONS"
echo "  reviews: $TOTAL_REVIEWED total ($PASS pass / $REVISE revise / $REJECT reject)"
echo "  loop:    $ITERATIONS continues, $PAUSES pauses, $COMPLETES completes, $STALLS stall-trips, $PAUSE_KEEPS pause-keeps"
if [[ ! -f "$LOG" ]]; then echo "  note:    no .do-it/loop.log yet (loop metrics start with the first hook firing)"; fi
if [[ ! -f "$PROGRESS" ]]; then echo "  note:    no .do-it/progress.md yet"; fi
