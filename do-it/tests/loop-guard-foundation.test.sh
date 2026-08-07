#!/usr/bin/env bash
# Deterministic F0 foundation stop-condition test.

set -uo pipefail

ROOT=$(mktemp -d "${TMPDIR:-/tmp}/do-it-foundation-guard.XXXXXX")
SCRIPT="$(cd "$(dirname "$0")/.." && pwd -P)/scripts/loop-guard.sh"
cleanup() { rm -rf "$ROOT"; }
trap cleanup EXIT HUP INT TERM

mkdir -p "$ROOT/.do-it/specs" "$ROOT/.do-it/changes/archive/2026-08-07-F1-dashboard"
printf '%s\n' '{"spec_version":"0.6.0","project_type":"software","project_name":"fixture","branch_name":"main","platforms":["web"],"no_progress_limit":0}' > "$ROOT/.do-it/specs/_meta.json"
printf '%s\n' '# PRD' '## F1: Dashboard' > "$ROOT/.do-it/specs/prd.md"

if "$SCRIPT" status --root "$ROOT" > "$ROOT/pending.out"; then
  pending_rc=0
else
  pending_rc=$?
fi
[ "$pending_rc" -eq 0 ] || { printf 'expected working before F0, got %s\n' "$pending_rc" >&2; exit 1; }
grep -q '^foundation_pending=1$' "$ROOT/pending.out"
grep -q '^next=/do-it:build (creates or advances F0-foundation)$' "$ROOT/pending.out"

mkdir -p "$ROOT/.do-it/changes/archive/2026-08-07-F0-foundation"
if "$SCRIPT" status --root "$ROOT" > "$ROOT/complete.out"; then
  complete_rc=0
else
  complete_rc=$?
fi
[ "$complete_rc" -eq 10 ] || { printf 'expected complete after F0, got %s\n' "$complete_rc" >&2; exit 1; }
grep -q '^foundation_pending=0$' "$ROOT/complete.out"
grep -q '^state=complete$' "$ROOT/complete.out"

GENERIC="$ROOT/generic"
mkdir -p "$GENERIC/.do-it/specs" "$GENERIC/.do-it/changes/archive/2026-08-07-F1-report"
printf '%s\n' '{"spec_version":"0.6.0","project_type":"generic","project_name":"report"}' > "$GENERIC/.do-it/specs/_meta.json"
printf '%s\n' '# PRD' '## F1: Report' > "$GENERIC/.do-it/specs/prd.md"
if "$SCRIPT" status --root "$GENERIC" > "$GENERIC/complete.out"; then
  generic_rc=0
else
  generic_rc=$?
fi
[ "$generic_rc" -eq 10 ] || { printf 'expected generic complete without F0, got %s\n' "$generic_rc" >&2; exit 1; }
grep -q '^foundation_required=0$' "$GENERIC/complete.out"

printf 'loop guard foundation test passed\n'
