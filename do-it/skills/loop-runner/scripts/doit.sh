#!/usr/bin/env bash
# Do-it runner — adapted from snarktank/ralph (MIT).
# Re-invokes `claude --print` with .do-it/PROMPT.md until the model emits
# <promise>COMPLETE</promise> or MAX_ITERATIONS is hit.
#
# Usage:
#   bash .do-it/doit.sh                  # default max iterations
#   bash .do-it/doit.sh 30               # override
#
# Fresh context every iteration. The only memory across iterations is:
#   - .do-it/prd.md           (the contract)
#   - .do-it/plan.json        (story status)
#   - .do-it/progress.md      (append-only learnings log)
#   - AGENTS.md               (cumulative tribal knowledge)
#   - git history             (commits per story)

set -e

# ---- config ----
DEFAULT_MAX_ITERATIONS={MAX_ITERATIONS}
SLEEP_BETWEEN=2

# ---- args ----
MAX_ITERATIONS="${1:-$DEFAULT_MAX_ITERATIONS}"
if ! [[ "$MAX_ITERATIONS" =~ ^[0-9]+$ ]]; then
    echo "Error: max iterations must be a positive integer (got: $MAX_ITERATIONS)" >&2
    exit 2
fi
if [[ "$MAX_ITERATIONS" -gt 100 ]]; then
    echo "Error: max iterations capped at 100 for sanity. Got: $MAX_ITERATIONS" >&2
    exit 2
fi

# ---- paths ----
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROMPT_FILE="$SCRIPT_DIR/PROMPT.md"
PROGRESS_FILE="$SCRIPT_DIR/progress.md"
PLAN_FILE="$SCRIPT_DIR/plan.json"
ARCHIVE_DIR="$SCRIPT_DIR/archive"
LAST_BRANCH_FILE="$SCRIPT_DIR/.last-branch"

# ---- preflight ----
if [[ ! -f "$PROMPT_FILE" ]]; then
    echo "Error: $PROMPT_FILE not found. Run /ralph in Claude Code to set up." >&2
    exit 2
fi
if [[ ! -f "$PLAN_FILE" ]]; then
    echo "Error: $PLAN_FILE not found. Run /build at least once to bootstrap the plan." >&2
    exit 2
fi
if ! command -v claude >/dev/null 2>&1; then
    echo "Error: 'claude' CLI not on PATH. Install Claude Code first." >&2
    exit 2
fi

# ---- branch-change archival (optional but cheap) ----
CURRENT_BRANCH=""
if command -v jq >/dev/null 2>&1; then
    CURRENT_BRANCH=$(jq -r '.branch_name // empty' "$PLAN_FILE" 2>/dev/null || true)
fi
if [[ -n "$CURRENT_BRANCH" ]] && [[ -f "$LAST_BRANCH_FILE" ]]; then
    LAST_BRANCH=$(cat "$LAST_BRANCH_FILE")
    if [[ "$LAST_BRANCH" != "$CURRENT_BRANCH" ]]; then
        STAMP=$(date +%Y-%m-%d)
        DEST="$ARCHIVE_DIR/${STAMP}-${LAST_BRANCH//\//_}"
        mkdir -p "$DEST"
        [[ -f "$PLAN_FILE"     ]] && cp "$PLAN_FILE"     "$DEST/" || true
        [[ -f "$PROGRESS_FILE" ]] && cp "$PROGRESS_FILE" "$DEST/" || true
        echo "Archived previous run for branch '$LAST_BRANCH' to $DEST"
    fi
fi
[[ -n "$CURRENT_BRANCH" ]] && echo "$CURRENT_BRANCH" > "$LAST_BRANCH_FILE"

# ---- init progress file if absent ----
if [[ ! -f "$PROGRESS_FILE" ]]; then
    cat > "$PROGRESS_FILE" <<EOF
# Progress Log

Append-only log of every iteration's learnings. Never edit history; only add new blocks.

## Codebase Patterns

(Patterns the model has learned about this codebase. Updated by /build when a generally-reusable pattern is discovered. Read at the start of every iteration.)

---

EOF
fi

# ---- the loop ----
echo "=================================================================="
echo " Do-it"
echo "   max iterations: $MAX_ITERATIONS"
echo "   prompt:         $PROMPT_FILE"
echo "   plan:           $PLAN_FILE"
echo "   progress:       $PROGRESS_FILE"
echo "   stop token:     <promise>COMPLETE</promise>"
echo "=================================================================="
echo

for i in $(seq 1 "$MAX_ITERATIONS"); do
    echo
    echo "=== Iteration $i of $MAX_ITERATIONS — $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="
    echo

    # The core invocation. --print = non-interactive, exits when the assistant
    # finishes responding. --dangerously-skip-permissions = unattended ops.
    # `|| true` so a single failed iteration doesn't kill the loop.
    OUTPUT=$(claude --dangerously-skip-permissions --print < "$PROMPT_FILE" 2>&1 | tee /dev/stderr) || true

    # Stop condition — the only "done" signal we accept.
    if echo "$OUTPUT" | grep -q "<promise>COMPLETE</promise>"; then
        echo
        echo "=================================================================="
        echo " Ralph loop completed — every story passes."
        echo "=================================================================="
        exit 0
    fi

    sleep "$SLEEP_BETWEEN"
done

echo
echo "=================================================================="
echo " Hit max iterations ($MAX_ITERATIONS) without <promise>COMPLETE</promise>."
echo " Inspect .do-it/plan.json and .do-it/progress.md, then re-run."
echo "=================================================================="
exit 1
