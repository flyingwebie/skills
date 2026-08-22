#!/usr/bin/env bash
# doc-budget.sh — enforce the artifact caps and the voice in references/voice.md.
# Deterministic, zero LLM tokens. Run it instead of asking a model "is this too long?".
#
# Usage:
#   doc-budget.sh [--root DIR] [--fix-hint] [--no-ste]
#
# Exit: 0 = every artifact within cap and in voice, 1 = one or more findings.
# Output: one line for each finding.
#
# Two gates run here:
#   cap    the line caps of references/voice.md § Caps
#   voice  scripts/ste-check.sh over the prose files (docs/**, AGENTS.md)
#
# A RECORD line is data, not English, so the voice gate does not read
# .do-it/progress.md or .do-it/loop-memo.md.

set -uo pipefail

ROOT="."
FIX_HINT=0
STE=1
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"

while [ $# -gt 0 ]; do
  case "$1" in
    --root)     ROOT="${2:-.}"; shift 2 ;;
    --fix-hint) FIX_HINT=1; shift ;;
    --no-ste)   STE=0; shift ;;
    -h|--help)  sed -n '2,20p' "$0"; exit 0 ;;
    *)          echo "doc-budget: unknown arg $1" >&2; exit 2 ;;
  esac
done

cd "$ROOT" 2>/dev/null || { echo "doc-budget: no such dir: $ROOT" >&2; exit 2; }

FINDINGS=0

# lines_of FILE -> line count, 0 if absent
lines_of() { [ -f "$1" ] && wc -l < "$1" | tr -d ' ' || echo 0; }

check_cap() { # path cap hint
  local f="$1" cap="$2" hint="$3" n
  [ -f "$f" ] || return 0
  n=$(lines_of "$f")
  if [ "$n" -gt "$cap" ]; then
    printf '%s  %s/%s lines  — %s\n' "$f" "$n" "$cap" "$hint"
    FINDINGS=$((FINDINGS + 1))
  fi
}

# ── rolling / capped files ────────────────────────────────────────────────
check_cap ".do-it/loop-memo.md" 25  "prune oldest bullets; promote durable lessons to AGENTS.md"
check_cap "AGENTS.md"           60  "drop entries that no longer apply; admission threshold is cost>1 attempt OR >=2 future tasks"

for f in docs/entities/*.md; do
  [ -e "$f" ] || break
  case "$(basename "$f")" in README.md) continue ;; esac
  check_cap "$f" 120 "split into a concept page or cut restated code"
done

for f in docs/concepts/*.md; do
  [ -e "$f" ] || break
  case "$(basename "$f")" in README.md) continue ;; esac
  check_cap "$f" 150 "split the concept, or move detail to an entity page"
done

# ── progress.md: one line per task entry ──────────────────────────────────
# A task entry starts "- <date> <change>/<task>". Blocks are allowed only under
# a "### " heading (gate / review / iteration / archive / decision events).
if [ -f ".do-it/progress.md" ]; then
  OVER=$(awk '
    /^### /            { inblock = 1; next }
    /^- .*\/T[0-9]+/   { inblock = 0; entry = NR; next }
    inblock            { next }
    # a non-blank, non-heading line directly under a task entry = a multi-line task entry
    entry && NF && !/^- / && !/^#/ { print NR ": " $0; entry = 0 }
    !NF                { entry = 0 }
  ' .do-it/progress.md | head -5)
  if [ -n "$OVER" ]; then
    printf '.do-it/progress.md  multi-line task entries  — one line per task; blocks only under ### gate/review/iteration/archive\n'
    [ "$FIX_HINT" -eq 1 ] && printf '%s\n' "$OVER" | sed 's/^/    /'
    FINDINGS=$((FINDINGS + 1))
  fi
fi

# ── voice: ASD-STE100 over the prose files ────────────────────────────────
# The cap gate asks "is it too long?". This gate asks "is it the house voice?".
# Both are findings, and both count the same as a lint error.
if [ "$STE" -eq 1 ] && [ -x "$SELF_DIR/ste-check.sh" ]; then
  PROSE=""
  [ -f "AGENTS.md" ] && PROSE="AGENTS.md"
  for f in docs/*.md docs/entities/*.md docs/concepts/*.md docs/synthesis/*.md; do
    [ -e "$f" ] || continue
    PROSE="$PROSE $f"
  done
  if [ -n "$PROSE" ]; then
    # shellcheck disable=SC2086
    STE_OUT=$("$SELF_DIR/ste-check.sh" $PROSE 2>/dev/null)
    STE_RC=$?
    if [ "$STE_RC" -eq 1 ]; then
      printf '%s\n' "$STE_OUT" | grep -v '^ste-check:' | sed 's/$/  — references\/voice.md/'
      N=$(printf '%s\n' "$STE_OUT" | grep -c '^[^ ].*:[0-9]*  ')
      FINDINGS=$((FINDINGS + N))
    fi
  fi
fi

if [ "$FINDINGS" -eq 0 ]; then
  echo "doc-budget: clean — caps and voice"
  exit 0
fi

echo "doc-budget: $FINDINGS findings"
exit 1
