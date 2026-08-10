#!/usr/bin/env bash
# Do-it verify-report tests. Run from any working directory with:
#   bash do-it/tests/verify-report.test.sh

set -uo pipefail

PLUGIN_ROOT="$(cd "$(dirname "$0")/.." 2>/dev/null && pwd -P)"
SCRIPT="$PLUGIN_ROOT/scripts/verify-report.sh"
TMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/do-it-verify-tests.XXXXXX")
LAST_OUT="$TMP_ROOT/last.out"
LAST_ERR="$TMP_ROOT/last.err"
LAST_RC=0
TESTS=0
FAILURES=0
REPO=''

cleanup() { rm -rf "$TMP_ROOT"; }
trap cleanup EXIT HUP INT TERM

fail_test() { printf 'not ok - %s\n' "$1"; FAILURES=$((FAILURES + 1)); }
pass_test() { printf 'ok - %s\n' "$1"; }

run_capture() {
  if "$@" >"$LAST_OUT" 2>"$LAST_ERR"; then LAST_RC=0; else LAST_RC=$?; fi
}

expect_rc() {
  local expected=$1 label=$2
  shift 2
  TESTS=$((TESTS + 1))
  run_capture "$@"
  if [ "$LAST_RC" -ne "$expected" ]; then
    fail_test "$label (expected rc $expected, got $LAST_RC)"
    sed 's/^/      /' "$LAST_ERR" | head -5
  else
    pass_test "$label"
  fi
}

expect_stderr() {
  local needle=$1 label=$2
  TESTS=$((TESTS + 1))
  if grep -qF "$needle" "$LAST_ERR"; then pass_test "$label"; else fail_test "$label (stderr lacked '$needle')"; fi
}

fresh_repo() {
  REPO="$TMP_ROOT/$1"
  rm -rf "$REPO"
  mkdir -p "$REPO"
  git -C "$REPO" init -q
  git -C "$REPO" config user.email do-it@example.test
  git -C "$REPO" config user.name 'Do-it Tests'
  git -C "$REPO" config commit.gpgsign false
  printf 'seed\n' >"$REPO/README.md"
  git -C "$REPO" add -A
  git -C "$REPO" commit -qm 'seed'
}

commit_files() {
  # commit_files <message> <path=content> ...
  local msg=$1
  shift
  local pair path content
  for pair in "$@"; do
    path=${pair%%=*}
    content=${pair#*=}
    mkdir -p "$REPO/$(dirname "$path")"
    printf '%s\n' "$content" >"$REPO/$path"
  done
  git -C "$REPO" add -A
  git -C "$REPO" commit -qm "$msg"
}

head_sha() { git -C "$REPO" rev-parse HEAD; }

if ! command -v git >/dev/null 2>&1; then
  echo '1..0 # SKIP git is required'
  exit 0
fi

# ── usage guards ────────────────────────────────────────────────────────────
fresh_repo usage
BASE=$(head_sha)
expect_rc 2 'missing --commit is a usage error' "$SCRIPT" --cwd "$REPO" --base "$BASE"
expect_rc 2 'missing --base is a usage error' "$SCRIPT" --cwd "$REPO" --commit "$BASE"
expect_rc 2 'unknown --iron-law value is a usage error' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$BASE" --iron-law maybe
expect_rc 2 'non-repo --cwd is a usage error' "$SCRIPT" --cwd "$TMP_ROOT" --base "$BASE" --commit "$BASE"

# ── 1. the claimed sha must exist ───────────────────────────────────────────
fresh_repo missing-sha
BASE=$(head_sha)
expect_rc 1 'a sha that does not exist is refuted' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit 0123456789abcdef0123456789abcdef01234567
expect_stderr 'does not exist' 'missing sha names the problem'

# ── 2. exactly one commit since the task base ───────────────────────────────
fresh_repo two-commits
BASE=$(head_sha)
commit_files 'first' 'src/a.ts=export const a = 1' 'src/a.test.ts=test("a", () => {})'
commit_files 'second' 'src/b.ts=export const b = 2' 'src/b.test.ts=test("b", () => {})'
expect_rc 1 'two commits since base are refuted' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$(head_sha)"
expect_stderr 'expected exactly 1' 'two commits names the one-task-one-commit rule'

fresh_repo zero-commits
BASE=$(head_sha)
expect_rc 1 'a commit at the base is refuted' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$BASE"
expect_stderr 'no new commit' 'zero commits names the problem'

# ── 3. the Iron Law assertion ───────────────────────────────────────────────
fresh_repo no-test
BASE=$(head_sha)
commit_files 'production only' 'src/widget.ts=export const widget = 1'
NOTEST=$(head_sha)
expect_rc 1 'a commit with no test file is refuted under strict' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$NOTEST"
expect_stderr 'Iron Law' 'iron law refutation names the law'
expect_stderr 'not proof of test-first' 'the script does not overclaim what it proved'
expect_rc 0 'the same commit is confirmed under --iron-law off' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$NOTEST" --iron-law off

# Each recognised test-path shape is accepted.
for shape in 'src/a.test.ts' 'src/a.spec.ts' 'src/__tests__/a.ts' 'tests/a.ts' 'spec/a.rb' 'pkg/a_test.go' 'app/test_thing.py'; do
  fresh_repo "shape-$(printf '%s' "$shape" | tr '/.' '--')"
  BASE=$(head_sha)
  commit_files 'with test' 'src/impl.ts=export const impl = 1' "$shape=assert"
  expect_rc 0 "test path shape $shape counts as a test" "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$(head_sha)"
done

# ── 4. the credential scan runs over the same range ─────────────────────────
fresh_repo leaked
BASE=$(head_sha)
commit_files 'leak' 'src/cfg.ts=export const KEY = "AKIAIOSFODNN7EXAMPLE"' 'src/cfg.test.ts=test("cfg", () => {})'
expect_rc 1 'a credential in range is refuted' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$(head_sha)"
expect_stderr 'ROTATED' 'a credential refutation says the key must be rotated'
expect_rc 0 'the same commit passes with --no-security' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$(head_sha)" --no-security

# ── 5. --rerun-gates ────────────────────────────────────────────────────────
fresh_repo rerun
BASE=$(head_sha)
commit_files 'good' 'src/ok.ts=export const ok = 1' 'src/ok.test.ts=test("ok", () => {})'
GOOD=$(head_sha)
expect_rc 0 'gates that pass confirm the report' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$GOOD" --rerun-gates --typecheck 'true' --lint 'true' --test 'true'
expect_rc 1 'a failing re-run refutes the report' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$GOOD" --rerun-gates --test 'false'
expect_stderr 'test re-run failed' 'the failing gate is named'
expect_rc 0 'empty gate commands are skipped, not run' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$GOOD" --rerun-gates --typecheck '' --lint '' --test ''
expect_rc 0 'without --rerun-gates a failing command is never run' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$GOOD" --test 'false'

# ── the happy path reports what it actually checked ─────────────────────────
fresh_repo confirmed
BASE=$(head_sha)
commit_files 'clean task' 'src/feature.ts=export const feature = 1' 'src/feature.test.ts=test("feature", () => {})'
expect_rc 0 'a clean single commit with a test is confirmed' "$SCRIPT" --cwd "$REPO" --base "$BASE" --commit "$(head_sha)"
TESTS=$((TESTS + 1))
if grep -q 'confirmed' "$LAST_OUT" && grep -q 'credentials clean' "$LAST_OUT"; then
  pass_test 'confirmation names what was verified'
else
  fail_test 'confirmation names what was verified'
fi

printf '\n%d tests, %d failures\n' "$TESTS" "$FAILURES"
[ "$FAILURES" -eq 0 ]
