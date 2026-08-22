#!/usr/bin/env bash
# Do-it ste-check tests. Run from any working directory with:
#   bash do-it/tests/ste-check.test.sh

set -uo pipefail

PLUGIN_ROOT="$(cd "$(dirname "$0")/.." 2>/dev/null && pwd -P)"
SCRIPT="$PLUGIN_ROOT/scripts/ste-check.sh"
WORDS="$PLUGIN_ROOT/references/ste-words.md"
TMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/do-it-ste-tests.XXXXXX")
LAST_OUT="$TMP_ROOT/last.out"
LAST_ERR="$TMP_ROOT/last.err"
LAST_RC=0
TESTS=0
FAILURES=0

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
    sed 's/^/      /' "$LAST_OUT" | head -6
    sed 's/^/      /' "$LAST_ERR" | head -3
  else
    pass_test "$label"
  fi
}

expect_out() {
  local needle=$1 label=$2
  TESTS=$((TESTS + 1))
  if grep -qF "$needle" "$LAST_OUT"; then pass_test "$label"; else fail_test "$label (output lacked '$needle')"; fi
}

expect_not_out() {
  local needle=$1 label=$2
  TESTS=$((TESTS + 1))
  if grep -qF "$needle" "$LAST_OUT"; then fail_test "$label (output had '$needle')"; else pass_test "$label"; fi
}

write() { printf '%s\n' "$2" > "$TMP_ROOT/$1"; }

# ── environment ─────────────────────────────────────────────────────────────
expect_rc 2 'no path is a usage error' "$SCRIPT"
expect_rc 2 'a missing file is an environment error' "$SCRIPT" "$TMP_ROOT/nope.md"
expect_rc 2 'a missing word list is an environment error' "$SCRIPT" --words "$TMP_ROOT/nope.md" "$WORDS"
expect_rc 2 'a non-integer cap is a usage error' "$SCRIPT" --max-words x "$WORDS"
expect_rc 0 'help exits clean' "$SCRIPT" --help

# ── clean input ─────────────────────────────────────────────────────────────
write clean.md 'Run the gate. The guard stops the loop when a human must decide.'
expect_rc 0 'a clean file passes' "$SCRIPT" "$TMP_ROOT/clean.md"
expect_out 'clean' 'a clean run says so'

# ── class: word ─────────────────────────────────────────────────────────────
write word.md 'Ensure the band is small.'
expect_rc 1 'a non-approved word is a finding' "$SCRIPT" "$TMP_ROOT/word.md"
expect_out 'word' 'the finding names its class'

write phrase.md 'Read the memo prior to the band.'
expect_rc 1 'a two-word phrase is a finding' "$SCRIPT" "$TMP_ROOT/phrase.md"
expect_out 'prior to' 'the phrase is named'

# ── class: length ───────────────────────────────────────────────────────────
write long.md 'The guard reads the project state off the disk and then it answers one question about the work and the state of the loop today.'
expect_rc 1 'a sentence over the cap is a finding' "$SCRIPT" "$TMP_ROOT/long.md"
expect_out 'length' 'the finding names its class'
expect_rc 0 'a raised cap clears it' "$SCRIPT" --max-words 40 "$TMP_ROOT/long.md"

# ── class: passive ──────────────────────────────────────────────────────────
write passive.md 'The band is dispatched by the loop thread.'
expect_rc 1 'a passive verb is a finding' "$SCRIPT" "$TMP_ROOT/passive.md"
expect_out 'passive' 'the finding names its class'
expect_rc 0 'no-passive turns the class off' "$SCRIPT" --no-passive "$TMP_ROOT/passive.md"

write adjective.md 'The gate is green and the tree is red.'
expect_rc 0 'a predicate adjective is not passive' "$SCRIPT" "$TMP_ROOT/adjective.md"

# ── class: gerund ───────────────────────────────────────────────────────────
write gerund.md 'Dispatching the band costs one message.'
expect_rc 1 'an -ing verb opening a sentence is a finding' "$SCRIPT" "$TMP_ROOT/gerund.md"
expect_out 'gerund' 'the finding names its class'

# ── skip rules ──────────────────────────────────────────────────────────────
printf '%s\n' '```' 'ensure the band is dispatched by the loop' '```' > "$TMP_ROOT/fence.md"
expect_rc 0 'a fenced code block is skipped' "$SCRIPT" "$TMP_ROOT/fence.md"

printf '%s\n' '~~~markdown' '# doc' '```' 'ensure the band is dispatched' '```' '~~~' 'Check the gate.' \
  > "$TMP_ROOT/nested.md"
expect_rc 0 'a ``` inside a ~~~ fence does not close it' "$SCRIPT" "$TMP_ROOT/nested.md"

printf '%s\n' '~~~markdown' '# doc' '~~~' 'Ensure the gate.' > "$TMP_ROOT/reopen.md"
expect_rc 1 'prose after a closed ~~~ fence is checked again' "$SCRIPT" "$TMP_ROOT/reopen.md"

write inline.md 'Run `ensure --now` and then check the gate.'
expect_rc 0 'an inline code span is skipped' "$SCRIPT" "$TMP_ROOT/inline.md"

printf '%s\n' '---' 'description: ensure the band is dispatched' '---' 'Check the gate.' > "$TMP_ROOT/fm.md"
expect_rc 0 'the frontmatter is skipped' "$SCRIPT" "$TMP_ROOT/fm.md"

write ident.md 'Run verify-report.sh and read ui_verify from the config.'
expect_rc 0 'an identifier keeps its non-approved word' "$SCRIPT" "$TMP_ROOT/ident.md"

write url.md 'Read [the standard](https://www.asd-ste100.org/) before you write.'
expect_rc 0 'a URL and a link target are skipped' "$SCRIPT" "$TMP_ROOT/url.md"

printf '%s\n' '| Head | Head |' '| --- | --- |' '| Check the gate. | Run the band. |' > "$TMP_ROOT/table.md"
expect_rc 0 'a table delimiter row is skipped' "$SCRIPT" "$TMP_ROOT/table.md"

printf '%s\n' '| Head | Head |' '| --- | --- |' '| Ensure it. | Run the band. |' > "$TMP_ROOT/tablebad.md"
expect_rc 1 'a table cell is still checked' "$SCRIPT" "$TMP_ROOT/tablebad.md"

printf '%s\n' '<!-- ste:off -->' 'Ensure the band is dispatched.' '<!-- ste:on -->' 'Check the gate.' > "$TMP_ROOT/off.md"
expect_rc 0 'an ste:off region is skipped' "$SCRIPT" "$TMP_ROOT/off.md"

write list.md 'to archive · to build · to commit · to dispatch · to grep · to lint · to merge · to refute · to render'
expect_rc 0 'a middot list is not a sentence' "$SCRIPT" "$TMP_ROOT/list.md"

printf '%s\n' '**Scope:** {feature | task}' '**Change:** {change-id} — {change title}' \
  '**Tasks in scope:** {task ids and titles, in order}' '**Diff:** {a range, or a commit sha}' > "$TMP_ROOT/fields.md"
expect_rc 0 'a run of field lines is not one sentence' "$SCRIPT" "$TMP_ROOT/fields.md"

printf '%s\n' '**Note:** Ensure the band is small.' > "$TMP_ROOT/fieldbad.md"
expect_rc 1 'a field line is still word-checked' "$SCRIPT" "$TMP_ROOT/fieldbad.md"

# ── reporting ───────────────────────────────────────────────────────────────
printf '%s\n' 'Check the gate.' 'Ensure the band.' > "$TMP_ROOT/lineno.md"
expect_rc 1 'a finding is reported' "$SCRIPT" "$TMP_ROOT/lineno.md"
expect_out 'lineno.md:2' 'the finding carries its line number'

expect_rc 1 'quiet still fails' "$SCRIPT" --quiet "$TMP_ROOT/word.md"
expect_not_out 'word     ' 'quiet prints no finding lines'
expect_out 'findings' 'quiet still prints the count'

# ── the plugin itself ───────────────────────────────────────────────────────
expect_rc 0 'the voice reference passes its own gate' "$SCRIPT" "$PLUGIN_ROOT/references/voice.md"
expect_rc 0 'the word list passes its own gate' "$SCRIPT" "$WORDS"

printf '\n%d tests, %d failures\n' "$TESTS" "$FAILURES"
[ "$FAILURES" -eq 0 ]
