#!/usr/bin/env bash
# do-it/scripts/verify-report.sh — refute a build subagent's report.
#
# A build subagent writes its own report card. The loop thread then checks a box,
# commits the change to the record, and stacks the next seven tasks on top of it.
# Between those two events there is currently nothing but trust. This script is
# the verifier on that edge: it re-derives from git and from the credential
# scanner what the report merely asserts.
#
# Zero LLM tokens, zero subagents. Every assertion is git or shell, so it behaves
# identically whether the band was dispatched with the Task tool or a Workflow.
#
# Usage:
#   verify-report.sh --cwd DIR --base SHA --commit SHA [options]
#
#   --cwd DIR          working tree the task built in (the change's worktree, or the repo root)
#   --base SHA         HEAD of that tree captured IMMEDIATELY BEFORE this task was dispatched.
#                      Per task, never per band — a change's branch gains one commit per task,
#                      so a band-wide base refutes every task after the first.
#   --commit SHA       the sha the report claimed
#   --iron-law MODE    strict (default) | off — `off` for generic projects and for `ui-types`,
#                      whose recipe permits the typecheck itself as the test
#   --no-security      skip the credential scan (mirrors _meta.json security_scan: false)
#   --rerun-gates      also re-run typecheck/lint/test in --cwd (from _meta.json verify_reports)
#   --typecheck CMD    used only with --rerun-gates; empty or omitted = skipped
#   --lint CMD         "
#   --test CMD         "
#
# Exit: 0 = confirmed, 1 = refuted (reasons on stderr), 2 = usage error.
#
# What this does NOT prove: a test file in the diff is evidence of test-alongside,
# not proof of test-first. The Iron Law's ordering is not recoverable from a single
# squashed commit. This catches the commit with no test in it at all.

set -uo pipefail

CWD=""
BASE=""
COMMIT=""
IRON_LAW="strict"
RUN_SECURITY=1
RERUN_GATES=0
TYPECHECK_CMD=""
LINT_CMD=""
TEST_CMD=""

PLUGIN_ROOT="$(cd "$(dirname "$0")/.." 2>/dev/null && pwd -P)"

usage() { sed -n '13,31p' "$0"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --cwd)        CWD="${2:-}";        shift 2 ;;
    --base)       BASE="${2:-}";       shift 2 ;;
    --commit)     COMMIT="${2:-}";     shift 2 ;;
    --iron-law)   IRON_LAW="${2:-}";   shift 2 ;;
    --typecheck)  TYPECHECK_CMD="${2:-}"; shift 2 ;;
    --lint)       LINT_CMD="${2:-}";   shift 2 ;;
    --test)       TEST_CMD="${2:-}";   shift 2 ;;
    --no-security) RUN_SECURITY=0;     shift ;;
    --rerun-gates) RERUN_GATES=1;      shift ;;
    -h|--help)    usage; exit 0 ;;
    *) echo "verify-report: unknown argument '$1'" >&2; usage >&2; exit 2 ;;
  esac
done

[ -n "$CWD" ]    || { echo "verify-report: --cwd is required" >&2; exit 2; }
[ -n "$BASE" ]   || { echo "verify-report: --base is required" >&2; exit 2; }
[ -n "$COMMIT" ] || { echo "verify-report: --commit is required" >&2; exit 2; }
[ -d "$CWD" ]    || { echo "verify-report: --cwd is not a directory: $CWD" >&2; exit 2; }
case "$IRON_LAW" in strict|off) ;; *) echo "verify-report: --iron-law expects strict or off" >&2; exit 2 ;; esac

if ! git -C "$CWD" rev-parse --git-dir >/dev/null 2>&1; then
  echo "verify-report: --cwd is not a git repository: $CWD" >&2
  exit 2
fi

REFUTED=0
refute() { printf 'REFUTED: %s\n' "$1" >&2; REFUTED=1; }

# ── 1. the claimed commit exists ────────────────────────────────────────────
# A report naming a sha that is not in the repository is the cheapest and most
# complete falsification available, so it runs first and short-circuits.
if ! git -C "$CWD" cat-file -e "${COMMIT}^{commit}" 2>/dev/null; then
  refute "commit $COMMIT does not exist in $CWD"
  echo "verify-report: 1 refutation" >&2
  exit 1
fi

if ! git -C "$CWD" cat-file -e "${BASE}^{commit}" 2>/dev/null; then
  echo "verify-report: --base $BASE does not exist in $CWD" >&2
  exit 2
fi

# ── 2. exactly one new commit since this task's base ────────────────────────
# One task, one commit is the rule the whole record depends on: progress.md, the
# review diff, and iterate-fix's blast radius all assume it.
COUNT=$(git -C "$CWD" rev-list --count "${BASE}..${COMMIT}" 2>/dev/null || echo "?")
if [ "$COUNT" != "1" ]; then
  if [ "$COUNT" = "0" ]; then
    refute "no new commit between base $BASE and $COMMIT — the claimed commit predates this task"
  else
    refute "$COUNT commits between base $BASE and $COMMIT — expected exactly 1 (one task, one commit)"
  fi
fi

# ── 3. Iron Law: the commit touches a test file ─────────────────────────────
CHANGED=$(git -C "$CWD" show --name-only --pretty=format: "$COMMIT" 2>/dev/null | sed '/^$/d')

if [ "$IRON_LAW" = "strict" ]; then
  if [ -z "$CHANGED" ]; then
    refute "commit $COMMIT changes no files"
  elif ! printf '%s\n' "$CHANGED" | grep -Eq '(^|/)(__tests__|__specs__|tests?|specs?)/|[._-](test|spec)\.[A-Za-z0-9]+$|(^|/)(test|spec)_[^/]+$|_test\.[A-Za-z0-9]+$'; then
    refute "commit $COMMIT contains no test file — Iron Law: no production code without a failing test first"
    printf 'NOTE: a test file in the diff is evidence of test-alongside, not proof of test-first.\n' >&2
  fi
fi

# ── 4. credential scan over the same range ──────────────────────────────────
if [ "$RUN_SECURITY" -eq 1 ]; then
  SCAN="$PLUGIN_ROOT/scripts/security-check.sh"
  if [ -x "$SCAN" ]; then
    SCAN_OUT=$(cd "$CWD" && "$SCAN" --range "${BASE}..${COMMIT}" 2>&1)
    SCAN_RC=$?
    if [ "$SCAN_RC" -ne 0 ]; then
      refute "security-check.sh --range ${BASE}..${COMMIT} exit $SCAN_RC"
      printf '%s\n' "$SCAN_OUT" >&2
      printf 'A committed credential must be ROTATED. Removing it from the diff does not un-leak it.\n' >&2
    fi
  else
    printf 'verify-report: security-check.sh not executable at %s — credential scan skipped\n' "$SCAN" >&2
  fi
fi

# ── 5. optional: re-run the mechanical gates the report claimed were green ──
if [ "$RERUN_GATES" -eq 1 ]; then
  rerun() {
    local label=$1 cmd=$2
    [ -n "$cmd" ] || return 0
    if ! ( cd "$CWD" && eval "$cmd" ) >/dev/null 2>&1; then
      refute "$label re-run failed in $CWD: $cmd"
    fi
  }
  rerun typecheck "$TYPECHECK_CMD"
  rerun lint      "$LINT_CMD"
  rerun test      "$TEST_CMD"
fi

if [ "$REFUTED" -ne 0 ]; then
  echo "verify-report: report refuted — treat exactly as a red gate" >&2
  exit 1
fi

printf 'verify-report: confirmed %s (1 commit since %s%s%s)\n' \
  "$COMMIT" "$BASE" \
  "$([ "$IRON_LAW" = strict ] && printf ', test file present' || printf ', iron-law off')" \
  "$([ "$RUN_SECURITY" -eq 1 ] && printf ', credentials clean' || printf '')"
exit 0
