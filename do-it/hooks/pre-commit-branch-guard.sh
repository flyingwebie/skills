#!/bin/bash

# Do-it — PreToolUse branch guard.
# Deterministic enforcement of "one branch per change": refuses a feature
# `git commit` while HEAD is the base branch, so the loop MUST create the
# change's feature branch first. Prose instructions get skipped; this doesn't.
#
# Fail-open by design: any uncertainty → allow. It only ever denies the narrow
# case "feature commit on the base branch of a do-it project with an open change
# and branch_per_change not disabled".

# Fail-open by default: set +e and explicit ALLOW gates below. (No ERR trap —
# benign non-zero returns like a no-match grep must not abort the checks.)
set +e

ALLOW() { exit 0; }  # no output = allow
DENY() { # $1 = reason
  jq -n --arg r "$1" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  exit 0
}

command -v jq >/dev/null 2>&1 || ALLOW
INPUT=$(cat 2>/dev/null) || ALLOW

TOOL=$(printf '%s' "$INPUT" | jq -r '.tool_name // empty' 2>/dev/null)
[ "$TOOL" = "Bash" ] || ALLOW

CMD=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)
# Only care about commits that create history.
printf '%s' "$CMD" | grep -Eq 'git[[:space:]]+([^|&]*[[:space:]])?commit' || ALLOW
# Ignore obvious non-feature commits.
printf '%s' "$CMD" | grep -Eiq 'commit[[:space:]].*--amend' && ALLOW

# Must be inside a git repo.
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || ALLOW

# Must be a Do-it project: find .do-it/specs/_meta.json walking up from cwd.
META=""; ROOT=""
d="$PWD"
for _ in 1 2 3 4 5 6 7 8; do
  if [ -f "$d/.do-it/specs/_meta.json" ]; then META="$d/.do-it/specs/_meta.json"; ROOT="$d"; break; fi
  [ "$d" = "/" ] && break
  d=$(dirname "$d")
done
[ -n "$META" ] || ALLOW
GUARD_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
META_CONFIG="$GUARD_DIR/../scripts/meta-config.sh"

# Respect the opt-out through the shared resolver.
BPC=$("$META_CONFIG" resolve branch_per_change --root "$ROOT" 2>/dev/null)
[ -n "$BPC" ] || ALLOW
[ "$BPC" = "false" ] && ALLOW

# Only guard once feature work has started (an open, non-archive change exists).
CHANGES="$ROOT/.do-it/changes"
OPEN=0
if [ -d "$CHANGES" ]; then
  OPEN=$(find "$CHANGES" -mindepth 1 -maxdepth 1 -type d ! -name archive 2>/dev/null | wc -l | tr -d ' ')
fi
[ "${OPEN:-0}" -gt 0 ] || ALLOW

# Current branch. Detached/unknown → don't interfere.
CUR=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
[ -n "$CUR" ] && [ "$CUR" != "HEAD" ] || ALLOW

# Base branches we refuse to commit feature work onto.
PROD=$("$META_CONFIG" resolve production_branch --root "$ROOT" 2>/dev/null)
BASE=$(jq -r 'if has("branch_name") then .branch_name else "" end' "$META" 2>/dev/null)

# If already on a non-base branch, allow.
case "$CUR" in
  "$PROD"|"$BASE"|main|master) : ;;   # on a base branch → keep checking
  *) ALLOW ;;                          # already on a feature/other branch → fine
esac

# Derive the next change-id (earliest open change folder) and its branch name
# via the shared resolver, so the suggestion matches branch_template exactly.
CHANGE_ID=$(find "$CHANGES" -mindepth 1 -maxdepth 1 -type d ! -name archive 2>/dev/null | sort | head -1 | xargs -n1 basename 2>/dev/null)
[ -n "$CHANGE_ID" ] || CHANGE_ID="<change-id>"
BR=$(cd "$ROOT" && bash "$GUARD_DIR/../scripts/branch-name.sh" "$CHANGE_ID" 2>/dev/null)
[ -n "$BR" ] || BR="feat/$CHANGE_ID"

DENY "do-it: refusing to commit feature work on base branch '$CUR' (branch_per_change is on). Create this change's branch first, then retry the commit:

    git checkout -b ${BR}

A serial build branches off the current HEAD (features stack). A parallel band branches off \$(git merge-base <base> HEAD) instead — bands start together, so they cannot stack. Do not bypass this guard with --no-verify; branch and retry. To turn it off, set \"branch_per_change\": false in .do-it/specs/_meta.json."
