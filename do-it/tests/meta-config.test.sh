#!/usr/bin/env bash
# Do-it meta-config CLI tests. Run from any working directory with:
#   bash do-it/tests/meta-config.test.sh

set -uo pipefail

PLUGIN_ROOT="$(cd "$(dirname "$0")/.." 2>/dev/null && pwd -P)"
SCRIPT="$PLUGIN_ROOT/scripts/meta-config.sh"
BRANCH_SCRIPT="$PLUGIN_ROOT/scripts/branch-name.sh"
TMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/do-it-meta-tests.XXXXXX")
LAST_OUT="$TMP_ROOT/last.out"
LAST_ERR="$TMP_ROOT/last.err"
LAST_RC=0
TESTS=0
FAILURES=0
ROOT=''
META=''

cleanup() {
  rm -rf "$TMP_ROOT"
}
trap cleanup EXIT HUP INT TERM

fail_test() {
  printf 'not ok - %s\n' "$1"
  FAILURES=$((FAILURES + 1))
}

pass_test() {
  printf 'ok - %s\n' "$1"
}

run_capture() {
  if "$@" >"$LAST_OUT" 2>"$LAST_ERR"; then
    LAST_RC=0
  else
    LAST_RC=$?
  fi
}

expect_rc() {
  local expected=$1
  local label=$2
  shift 2
  TESTS=$((TESTS + 1))
  run_capture "$@"
  if [ "$LAST_RC" -ne "$expected" ]; then
    fail_test "$label (expected rc $expected, got $LAST_RC)"
  else
    pass_test "$label"
  fi
}

assert_eq() {
  local expected=$1
  local actual=$2
  local label=$3
  TESTS=$((TESTS + 1))
  if [ "$actual" != "$expected" ]; then
    fail_test "$label (expected '$expected', got '$actual')"
  else
    pass_test "$label"
  fi
}

assert_file() {
  local path=$1
  local label=$2
  TESTS=$((TESTS + 1))
  if [ -f "$path" ]; then pass_test "$label"; else fail_test "$label"; fi
}

assert_no_file() {
  local path=$1
  local label=$2
  TESTS=$((TESTS + 1))
  if [ ! -e "$path" ]; then pass_test "$label"; else fail_test "$label"; fi
}

fresh_root() {
  ROOT="$TMP_ROOT/$1"
  rm -rf "$ROOT"
  mkdir -p "$ROOT/.do-it/specs"
  META="$ROOT/.do-it/specs/_meta.json"
}

write_json() {
  printf '%s\n' "$1" >"$META"
}

json_value() {
  jq -c "$1" "$META"
}

backup_count() {
  if [ -d "$ROOT/.do-it/migration-backup" ]; then
    find "$ROOT/.do-it/migration-backup" -type f -name 'meta-*.json' -print | wc -l | tr -d ' '
  else
    printf '0\n'
  fi
}

# Legacy upgrade, aliases, false/zero/empty values, unknown fields, and dry run.
fresh_root legacy
write_json '{"project_type":"software","branch_name":"main","project_name":"legacy","branch_prefix":"legacy/","max_parallel":0,"wiki_cadence":"off","frontend_first":false,"platforms":[],"preserved_false":false,"preserved_zero":0,"preserved_empty_array":[],"preserved_empty_string":"","unknown":{"nested":false}}'
cp "$META" "$ROOT/before.json"
expect_rc 0 'legacy dry run reports drift' "$SCRIPT" migrate --root "$ROOT"
assert_eq 0 "$(backup_count)" 'dry run creates no backup'
if cmp -s "$META" "$ROOT/before.json"; then pass_test 'dry run leaves config unchanged'; else fail_test 'dry run leaves config unchanged'; fi
TESTS=$((TESTS + 1))
expect_rc 0 'legacy apply succeeds' "$SCRIPT" migrate --root "$ROOT" --apply
assert_file "$ROOT/.do-it/migration-backup/$(find "$ROOT/.do-it/migration-backup" -type f -name 'meta-*.json' -exec basename {} \; | head -1)" 'legacy backup exists'
assert_eq '"legacy/{change_id}"' "$(json_value '.branch_template')" 'branch_prefix normalized'
assert_eq '0' "$(json_value '.subagent_concurrency')" 'max_parallel zero preserved'
assert_eq 'false' "$(json_value '.knowledge_maintenance')" 'wiki off maps knowledge false'
assert_eq 'false' "$(json_value '.preserved_false')" 'false value preserved'
assert_eq '0' "$(json_value '.preserved_zero')" 'zero value preserved'
assert_eq '[]' "$(json_value '.preserved_empty_array')" 'empty array preserved'
assert_eq '""' "$(json_value '.preserved_empty_string')" 'empty string preserved'
assert_eq 'false' "$(json_value '.unknown.nested')" 'unknown field preserved'
assert_eq '"0.7.0"' "$(json_value '.spec_version')" 'current spec version added'
assert_eq 'false' "$(jq -r 'has("branch_prefix")' "$META")" 'branch_prefix removed on apply'
assert_eq 'false' "$(jq -r 'has("max_parallel")' "$META")" 'max_parallel removed on apply'
assert_eq '"off"' "$(json_value '.wiki_cadence')" 'explicit legacy wiki cadence preserved'

# Canonical values win over aliases, including false/zero and empty strings.
fresh_root conflict
write_json '{"project_type":"software","branch_name":"main","project_name":"conflict","branch_template":"canonical/{change_id}","branch_prefix":"legacy/","subagent_concurrency":0,"max_parallel":4,"knowledge_maintenance":false,"wiki_cadence":"per-task","production_branch":"","custom":"value"}'
expect_rc 0 'canonical conflict apply succeeds' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq '"canonical/{change_id}"' "$(json_value '.branch_template')" 'canonical branch template wins'
assert_eq '0' "$(json_value '.subagent_concurrency')" 'canonical concurrency zero wins'
assert_eq 'false' "$(json_value '.knowledge_maintenance')" 'existing knowledge false wins'
assert_eq '""' "$(json_value '.production_branch')" 'empty canonical string preserved'
assert_eq '"value"' "$(json_value '.custom')" 'custom field preserved'

# Empty spec versions are invalid and must block apply without a backup.
fresh_root empty-spec
write_json '{"project_type":"software","branch_name":"main","project_name":"empty","spec_version":""}'
cp "$META" "$ROOT/before.json"
expect_rc 5 'empty spec version blocks apply' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq 0 "$(backup_count)" 'empty spec version creates no backup'
if cmp -s "$META" "$ROOT/before.json"; then pass_test 'empty spec version remains unchanged'; else fail_test 'empty spec version remains unchanged'; fi

fresh_root invalid-spec
write_json '{"project_type":"software","branch_name":"main","project_name":"invalid","spec_version":"0.6"}'
cp "$META" "$ROOT/before.json"
expect_rc 5 'non-semver spec version blocks apply' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq 0 "$(backup_count)" 'non-semver spec version creates no backup'
if cmp -s "$META" "$ROOT/before.json"; then pass_test 'non-semver spec version remains unchanged'; else fail_test 'non-semver spec version remains unchanged'; fi

# Older versions upgrade; future versions refuse downgrade/write.
fresh_root old-spec
write_json '{"project_type":"software","branch_name":"main","project_name":"old","spec_version":"0.5.0"}'
expect_rc 0 'old spec version upgrades' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq '"0.7.0"' "$(json_value '.spec_version')" 'old spec version becomes current'

fresh_root future-spec
write_json '{"project_type":"software","branch_name":"main","project_name":"future","spec_version":"0.8.0"}'
cp "$META" "$ROOT/before.json"
expect_rc 8 'future spec version blocks apply' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq 0 "$(backup_count)" 'future spec version creates no backup'
if cmp -s "$META" "$ROOT/before.json"; then pass_test 'future spec version remains unchanged'; else fail_test 'future spec version remains unchanged'; fi

# Knowledge migration for all cadence states.
fresh_root knowledge-off
write_json '{"project_type":"software","branch_name":"main","project_name":"k-off","wiki_cadence":"off"}'
expect_rc 0 'knowledge off apply' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq false "$(json_value '.knowledge_maintenance')" 'off maps to false'
fresh_root knowledge-task
write_json '{"project_type":"software","branch_name":"main","project_name":"k-task","wiki_cadence":"per-task"}'
expect_rc 0 'knowledge per-task apply' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq true "$(json_value '.knowledge_maintenance')" 'per-task maps to true'
fresh_root knowledge-none
write_json '{"project_type":"software","branch_name":"main","project_name":"k-none"}'
expect_rc 0 'knowledge absent cadence apply' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq false "$(json_value '.knowledge_maintenance')" 'absent cadence maps to false'
assert_eq false "$(jq -r 'has("wiki_cadence")' "$META")" 'absent wiki cadence stays absent'

# Resolve keeps canonical false/zero/empty values and supports aliases/defaults.
fresh_root resolve
write_json '{"project_type":"software","branch_name":"main","project_name":"resolve","branch_prefix":"alias/","max_parallel":0,"wiki_cadence":"per-feature","no_progress_limit":0,"branch_per_change":false,"production_branch":"","spec_version":"0.7.0"}'
expect_rc 0 'resolve branch alias' "$SCRIPT" resolve branch_template --root "$ROOT"
assert_eq 'alias/{change_id}' "$(<"$LAST_OUT")" 'resolve branch_template alias'
expect_rc 0 'resolve concurrency alias' "$SCRIPT" resolve subagent_concurrency --root "$ROOT"
assert_eq 0 "$(<"$LAST_OUT")" 'resolve max_parallel zero'
expect_rc 0 'resolve knowledge cadence' "$SCRIPT" resolve knowledge_maintenance --root "$ROOT"
assert_eq true "$(<"$LAST_OUT")" 'resolve knowledge cadence'
expect_rc 0 'resolve no-progress zero' "$SCRIPT" resolve no_progress_limit --root "$ROOT"
assert_eq 0 "$(<"$LAST_OUT")" 'resolve no_progress_limit zero'
expect_rc 0 'resolve branch false' "$SCRIPT" resolve branch_per_change --root "$ROOT"
assert_eq false "$(<"$LAST_OUT")" 'resolve branch_per_change false'
expect_rc 0 'resolve empty production branch' "$SCRIPT" resolve production_branch --root "$ROOT"
assert_eq '' "$(<"$LAST_OUT")" 'resolve empty production branch'
expect_rc 0 'resolve current spec version' "$SCRIPT" resolve spec_version --root "$ROOT"
assert_eq '0.7.0' "$(<"$LAST_OUT")" 'resolve spec_version current'
expect_rc 0 'resolve project type' "$SCRIPT" resolve project_type --root "$ROOT"
assert_eq 'software' "$(<"$LAST_OUT")" 'resolve project_type canonical'
resolved_branch=$(cd "$ROOT" && "$BRANCH_SCRIPT" 2026-08-07-F3-config-migration)
assert_eq 'alias/2026-08-07-F3-config-migration' "$resolved_branch" 'branch-name uses shared alias resolver'

# Invalid JSON and non-object input never create a backup or change the source.
fresh_root invalid-json
printf '%s\n' '{not-json' >"$META"
cp "$META" "$ROOT/before.json"
expect_rc 4 'invalid JSON is rejected' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq 0 "$(backup_count)" 'invalid JSON creates no backup'
if cmp -s "$META" "$ROOT/before.json"; then pass_test 'invalid JSON remains unchanged'; else fail_test 'invalid JSON remains unchanged'; fi
fresh_root non-object
write_json '[]'
cp "$META" "$ROOT/before.json"
expect_rc 4 'non-object JSON is rejected' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq 0 "$(backup_count)" 'non-object creates no backup'
if cmp -s "$META" "$ROOT/before.json"; then pass_test 'non-object remains unchanged'; else fail_test 'non-object remains unchanged'; fi

# Required identity fields block apply before backup.
fresh_root missing-required
write_json '{"project_type":"software"}'
expect_rc 7 'missing project_name blocks apply' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq 0 "$(backup_count)" 'blocked apply creates no backup'

fresh_root software-missing-branch
write_json '{"project_type":"software","project_name":"no-branch"}'
cp "$META" "$ROOT/before.json"
expect_rc 7 'software missing branch_name blocks apply' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq 0 "$(backup_count)" 'software missing branch_name creates no backup'
if cmp -s "$META" "$ROOT/before.json"; then pass_test 'software missing branch_name remains unchanged'; else fail_test 'software missing branch_name remains unchanged'; fi

fresh_root generic-no-branch
write_json '{"project_type":"generic","project_name":"generic"}'
expect_rc 0 'generic without branch_name migrates' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq false "$(jq -r 'has("branch_name")' "$META")" 'generic branch_name remains absent'

# Core validation catches enums, types, paths, frontend platform and worktree rules.
fresh_root invalid-fields
write_json '{"project_type":"bad","project_name":"bad","frontend_first":true,"platforms":[],"subagent_concurrency":-1,"mock_data_dir":"../outside","use_worktrees":true,"branch_per_change":false}'
expect_rc 5 'invalid core fields are rejected' "$SCRIPT" validate --root "$ROOT"
assert_eq 0 "$(backup_count)" 'validate creates no backup'

# Schema 0.7.0 keys: verify_reports (boolean) and model_tiers (layer -> {model, effort}).
fresh_root tiers-bad-model
write_json '{"project_type":"software","branch_name":"main","project_name":"t","spec_version":"0.7.0","model_tiers":{"ui-types":{"model":"gpt"}}}'
expect_rc 5 'model_tiers rejects an unknown model' "$SCRIPT" validate --root "$ROOT"

fresh_root tiers-bad-effort
write_json '{"project_type":"software","branch_name":"main","project_name":"t","spec_version":"0.7.0","model_tiers":{"ui-types":{"effort":"turbo"}}}'
expect_rc 5 'model_tiers rejects an unknown effort' "$SCRIPT" validate --root "$ROOT"

fresh_root tiers-scalar
write_json '{"project_type":"software","branch_name":"main","project_name":"t","spec_version":"0.7.0","model_tiers":{"ui-types":"haiku"}}'
expect_rc 5 'model_tiers rejects a scalar layer value' "$SCRIPT" validate --root "$ROOT"

fresh_root verify-reports-type
write_json '{"project_type":"software","branch_name":"main","project_name":"t","spec_version":"0.7.0","verify_reports":"yes"}'
expect_rc 5 'verify_reports rejects a non-boolean' "$SCRIPT" validate --root "$ROOT"

fresh_root refute-cap
write_json '{"project_type":"software","branch_name":"main","project_name":"t","spec_version":"0.7.0","refute_cap":-1}'
expect_rc 5 'refute_cap rejects a negative value' "$SCRIPT" validate --root "$ROOT"
write_json '{"project_type":"software","branch_name":"main","project_name":"t","spec_version":"0.7.0","refute_cap":0}'
expect_rc 0 'resolve refute_cap zero' "$SCRIPT" resolve refute_cap --root "$ROOT"
assert_eq 0 "$(<"$LAST_OUT")" 'refute_cap zero disables refutation without defaulting'
write_json '{"project_type":"software","branch_name":"main","project_name":"t","spec_version":"0.7.0"}'
expect_rc 0 'resolve absent refute_cap' "$SCRIPT" resolve refute_cap --root "$ROOT"
assert_eq 6 "$(<"$LAST_OUT")" 'absent refute_cap defaults to 6'

# Explicit empty/false values survive migration — the file preserves them, it does not re-default them.
fresh_root tiers-roundtrip
write_json '{"project_type":"software","branch_name":"main","project_name":"t","verify_reports":false,"model_tiers":{}}'
expect_rc 0 'explicit 0.7.0 empties migrate' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq '{}' "$(json_value '.model_tiers')" 'explicit empty model_tiers preserved'
assert_eq 'false' "$(json_value '.verify_reports')" 'explicit false verify_reports preserved'
expect_rc 0 'resolve model_tiers' "$SCRIPT" resolve model_tiers --root "$ROOT"
assert_eq '{}' "$(<"$LAST_OUT")" 'resolve model_tiers empty object'
expect_rc 0 'resolve verify_reports' "$SCRIPT" resolve verify_reports --root "$ROOT"
assert_eq 'false' "$(<"$LAST_OUT")" 'resolve verify_reports false'

fresh_root tiers-valid
write_json '{"project_type":"software","branch_name":"main","project_name":"t","spec_version":"0.7.0","model_tiers":{"ui-types":{"model":"haiku","effort":"low"},"data-schema":{"model":"opus","effort":"high"}}}'
expect_rc 6 'populated model_tiers validates' "$SCRIPT" validate --root "$ROOT"
expect_rc 0 'populated model_tiers resolves' "$SCRIPT" resolve model_tiers --root "$ROOT"
assert_eq '{"ui-types":{"model":"haiku","effort":"low"},"data-schema":{"model":"opus","effort":"high"}}' "$(<"$LAST_OUT")" 'resolve model_tiers passthrough'

# Absent keys resolve to their documented defaults without being written.
fresh_root tiers-absent
write_json '{"project_type":"software","branch_name":"main","project_name":"t","spec_version":"0.7.0"}'
expect_rc 0 'resolve absent verify_reports' "$SCRIPT" resolve verify_reports --root "$ROOT"
assert_eq 'false' "$(<"$LAST_OUT")" 'absent verify_reports defaults false'
expect_rc 0 'resolve absent model_tiers' "$SCRIPT" resolve model_tiers --root "$ROOT"
assert_eq '{}' "$(<"$LAST_OUT")" 'absent model_tiers defaults empty'

# Inspect is readable, has proposed JSON/diff, and uses --root from elsewhere.
fresh_root inspect
write_json '{"project_type":"software","branch_name":"main","project_name":"inspect"}'
old_pwd=$PWD
cd /tmp || exit 1
run_capture "$SCRIPT" inspect --root "$ROOT"
cd "$old_pwd" || exit 1
assert_eq 6 "$LAST_RC" 'inspect reports drift'
if grep -q 'proposed JSON' "$LAST_OUT" && grep -q 'changes:' "$LAST_OUT"; then pass_test 'inspect includes proposal and changes'; else fail_test 'inspect includes proposal and changes'; fi
TESTS=$((TESTS + 1))

# Apply is idempotent: second apply does not make another backup.
first_count=$(backup_count)
expect_rc 0 'inspect fixture apply' "$SCRIPT" migrate --root "$ROOT" --apply
second_count=$(backup_count)
assert_eq $((first_count + 1)) "$second_count" 'first apply creates one backup'
expect_rc 0 'second apply is a no-op' "$SCRIPT" migrate --root "$ROOT" --apply
assert_eq "$second_count" "$(backup_count)" 'second apply creates no backup'
assert_no_file "$ROOT/.do-it/specs/.meta.json.tmp" 'temporary config is not left behind'

printf '\n%d tests, %d failures\n' "$TESTS" "$FAILURES"
[ "$FAILURES" -eq 0 ]
