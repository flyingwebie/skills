#!/usr/bin/env bash
# Do-it status line — reads .do-it/ state and renders progress live.
# Configured via the plugin's .claude-plugin/settings.json so it auto-installs.
#
# Output (when in a Do-it project):
#   [Do-it] {project} ▸ {current change} ▸ {done}/{total} ▸ [{model}] {ctx%}
# Output (otherwise):
#   [{model}] {cwd-basename} {ctx%}
#
# Performance: cached per-session via session_id (NOT pid — pid changes each invocation).
# Cache lives in /tmp/do-it-statusline-${SESSION_ID} and refreshes every 5s.

set -u

input=$(cat)

# jq optional — fall through to minimal output if missing.
if ! command -v jq >/dev/null 2>&1; then
  cwd=$(printf '%s' "$input" | grep -o '"workspace":[^}]*"current_dir":"[^"]*"' | sed 's/.*"current_dir":"//;s/"$//')
  printf '[Do-it] %s\n' "${cwd##*/}"
  exit 0
fi

MODEL=$(printf '%s' "$input" | jq -r '.model.display_name // "Claude"')
CWD=$(printf '%s'  "$input" | jq -r '.workspace.current_dir   // .cwd // "."')
PROJ_DIR=$(printf '%s' "$input" | jq -r '.workspace.project_dir // .workspace.current_dir // .cwd // "."')
PCT=$(printf '%s'  "$input" | jq -r '.context_window.used_percentage // 0' 2>/dev/null | cut -d. -f1)
SESSION_ID=$(printf '%s' "$input" | jq -r '.session_id // "nosession"')

# Cache layer (5s freshness) to avoid hammering jq when state hasn't changed.
CACHE="/tmp/do-it-statusline-${SESSION_ID}"
NOW=$(date +%s)
if [[ -f "$CACHE" ]]; then
  AGE=$(( NOW - $(stat -f %m "$CACHE" 2>/dev/null || stat -c %Y "$CACHE" 2>/dev/null || echo 0) ))
  if [[ "$AGE" -lt 5 ]]; then
    cat "$CACHE"
    exit 0
  fi
fi

# Find .do-it/ — walk up from project_dir to handle worktrees / monorepos.
DOIT=""
DIR="$PROJ_DIR"
for _ in 1 2 3 4 5 6; do
  if [[ -d "$DIR/.do-it" ]]; then DOIT="$DIR/.do-it"; break; fi
  [[ "$DIR" == "/" || -z "$DIR" ]] && break
  DIR=$(dirname "$DIR")
done

render() {
  if [[ -z "$DOIT" ]]; then
    printf '[%s] %s %s%%\n' "$MODEL" "${CWD##*/}" "$PCT"
    return
  fi

  # New OpenSpec-style model: count changes under .do-it/changes (excluding archive)
  # vs archived ones. "Current" = the most recent non-archived change.
  PROJ_NAME=$(jq -r '.project_name // empty' "$DOIT/specs/_meta.json" 2>/dev/null)
  [[ -z "$PROJ_NAME" ]] && PROJ_NAME=$(basename "$DIR")

  if [[ -d "$DOIT/changes" ]]; then
    PENDING=$(find "$DOIT/changes" -mindepth 1 -maxdepth 1 -type d ! -name archive 2>/dev/null | wc -l | tr -d ' ')
    ARCHIVED=$(find "$DOIT/changes/archive" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')
    TOTAL=$(( PENDING + ARCHIVED ))
    CURRENT=$(find "$DOIT/changes" -mindepth 1 -maxdepth 1 -type d ! -name archive 2>/dev/null | sort | head -1 | xargs -n1 basename 2>/dev/null)
    [[ -z "$CURRENT" ]] && CURRENT="—"
    printf '[Do-it] %s ▸ %s ▸ %d/%d ▸ [%s] %s%%\n' "$PROJ_NAME" "$CURRENT" "$ARCHIVED" "$TOTAL" "$MODEL" "$PCT"
  elif [[ -f "$DOIT/plan.json" ]]; then
    # Backwards-compat with plan.json from earlier Do-it versions.
    NAME=$(jq -r '.project_name // "untitled"' "$DOIT/plan.json")
    DONE=$(jq -r '[.stories[]? | select(.passes==true)] | length' "$DOIT/plan.json" 2>/dev/null || echo 0)
    TOT=$(jq -r '.stories // [] | length' "$DOIT/plan.json" 2>/dev/null || echo 0)
    CUR=$(jq -r '[.stories[]? | select(.passes!=true)][0].id // "—"' "$DOIT/plan.json" 2>/dev/null)
    printf '[Do-it] %s ▸ %s ▸ %d/%d ▸ [%s] %s%%\n' "$NAME" "$CUR" "$DONE" "$TOT" "$MODEL" "$PCT"
  else
    printf '[Do-it] %s ▸ no plan yet ▸ [%s] %s%%\n' "$PROJ_NAME" "$MODEL" "$PCT"
  fi
}

OUT=$(render)
printf '%s' "$OUT" | tee "$CACHE"
