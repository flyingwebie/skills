#!/usr/bin/env bash
# Do-it — resolve a change's branch name from _meta.json.branch_template.
# The single source of truth for branch naming: the contract, build-loop, and
# the PreToolUse branch guard all call this so they never disagree.
#
# Usage: branch-name.sh <change-id> [task-id]
#   e.g. branch-name.sh 2026-06-02-F7-transparent-video
#
# Placeholders in branch_template:
#   {change_id}  full change folder name   2026-06-02-F7-transparent-video
#   {date}       YYYY-MM-DD                2026-06-02
#   {feature}    feature tag               F7
#   {num}        feature number only       7
#   {slug}       kebab feature name        transparent-video
#   {task}       task id (if passed)       T2
#   {tnum}       task number only          2
#
# Default template: feat/{feature}-{slug}  →  feat/F7-transparent-video
# Back-compat: if branch_template is unset but branch_prefix is set (0.6.x),
# the name is {branch_prefix}{change_id}.

set -u

CHANGE="${1:-}"; TASK="${2:-}"
[ -n "$CHANGE" ] || { printf '\n'; exit 0; }

# ---- locate _meta.json (walk up) ----
META=""; d="$PWD"
for _ in 1 2 3 4 5 6 7 8; do
  [ -f "$d/.do-it/specs/_meta.json" ] && { META="$d/.do-it/specs/_meta.json"; break; }
  [ "$d" = "/" ] && break
  d=$(dirname "$d")
done

TMPL="feat/{feature}-{slug}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
if [ -n "$META" ] && [ -x "$SCRIPT_DIR/meta-config.sh" ]; then
  ROOT=$(dirname "$(dirname "$(dirname "$META")")")
  t=$("$SCRIPT_DIR/meta-config.sh" resolve branch_template --root "$ROOT" 2>/dev/null)
  [ -n "$t" ] && TMPL="$t"
fi

# ---- parse the change-id ----
DATE=$(printf '%s' "$CHANGE" | grep -oE '^[0-9]{4}-[0-9]{2}-[0-9]{2}' 2>/dev/null)
FEATURE=$(printf '%s' "$CHANGE" | grep -oE 'F[0-9]+' 2>/dev/null | head -1)
NUM=$(printf '%s' "$FEATURE" | tr -dc '0-9')
SLUG="$CHANGE"
[ -n "$DATE" ]    && SLUG="${SLUG#"$DATE"-}"
[ -n "$FEATURE" ] && SLUG="${SLUG#"$FEATURE"-}"
TNUM=$(printf '%s' "$TASK" | tr -dc '0-9')

# ---- render ----
OUT="$TMPL"
OUT="${OUT//\{change_id\}/$CHANGE}"
OUT="${OUT//\{date\}/$DATE}"
OUT="${OUT//\{feature\}/$FEATURE}"
OUT="${OUT//\{num\}/$NUM}"
OUT="${OUT//\{slug\}/$SLUG}"
OUT="${OUT//\{task\}/$TASK}"
OUT="${OUT//\{tnum\}/$TNUM}"

# ---- sanitize to a legal git ref (preserves _ and __; never touches the user's
# intended separators beyond collapsing accidental empties) ----
OUT=$(printf '%s' "$OUT" | tr ' ' '-')
OUT=$(printf '%s' "$OUT" | sed -E 's#[^A-Za-z0-9._/-]+#-#g')   # drop illegal chars
OUT=$(printf '%s' "$OUT" | sed -E 's#-+#-#g; s#/+#/#g')          # collapse -- and //
OUT=$(printf '%s' "$OUT" | sed -E 's#(^|/)[-.]+#\1#g; s#[-.]+(/|$)#\1#g')  # trim seg edges
printf '%s\n' "$OUT"
