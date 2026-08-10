#!/usr/bin/env bash
# Do-it — inspect, validate, resolve, and migrate .do-it/specs/_meta.json.
#
# Usage:
#   meta-config.sh inspect [--root DIR]
#   meta-config.sh validate [--root DIR]
#   meta-config.sh resolve KEY [--root DIR]
#   meta-config.sh migrate [--root DIR] [--apply]
#
# The script only reads an existing project config.  Migration creates a backup
# and replaces the config atomically only when --apply is supplied and the
# proposed config is valid.  Exit codes: 2 usage, 3 missing target, 4 invalid
# JSON/non-object, 5 validation error, 6 migration drift, 7 apply blocked by
# missing required identity fields, 8 future spec version refusal.

set -uo pipefail

EX_USAGE=2
EX_MISSING=3
EX_JSON=4
EX_INVALID=5
EX_DRIFT=6
EX_BLOCKED=7
EX_FUTURE=8

SPEC_VERSION="0.7.0"
DEFAULTS_JSON='{
  "spec_version": "0.7.0",
  "loop_mode": "interactive",
  "frontend_first": false,
  "platforms": [],
  "gate_strictness": "per-feature",
  "first_paint": true,
  "commit_convention": "conventional",
  "production_branch": "main",
  "branch_per_change": true,
  "branch_template": "feat/{feature}-{slug}",
  "auto_merge": false,
  "use_worktrees": false,
  "review_cadence": "per-feature",
  "ui_verify": "auto",
  "security_scan": true,
  "max_iterations_default": 20,
  "no_progress_limit": 3,
  "tasks_per_turn": 5,
  "subagent_concurrency": 4,
  "autonomy_level": "balanced",
  "review_mode": "auto",
  "safety_stops": true,
  "verify_reports": false,
  "refute_cap": 6,
  "model_tiers": {},
  "mock_data_dir": "src/data",
  "test_fixtures_dir": "src/test/fixtures",
  "hooks_dir": "src/hooks"
}'

usage() {
  printf '%s\n' \
    'Usage:' \
    '  meta-config.sh inspect [--root DIR]' \
    '  meta-config.sh validate [--root DIR]' \
    '  meta-config.sh resolve KEY [--root DIR]' \
    '  meta-config.sh migrate [--root DIR] [--apply]'
}

fail() {
  printf 'meta-config: %s\n' "$1" >&2
  exit "${2:-$EX_USAGE}"
}

require_jq() {
  command -v jq >/dev/null 2>&1 || fail 'jq is required' 127
}

# SemVer validation and comparison stay dependency-free.  Numeric identifiers
# are compared as decimal strings, avoiding Bash integer overflow; prerelease
# identifiers follow SemVer precedence and build metadata is ignored.
semver_identifier_list_valid() {
  local value=$1
  local numeric_zero=$2
  local item
  local IFS=.
  local -a parts
  [ -n "$value" ] || return 1
  case "$value" in
    .*|*.|*..*) return 1 ;;
  esac
  read -r -a parts <<<"$value"
  [ "${#parts[@]}" -gt 0 ] || return 1
  for item in "${parts[@]}"; do
    [[ "$item" =~ ^[0-9A-Za-z-]+$ ]] || return 1
    if [ "$numeric_zero" -eq 1 ] && [[ "$item" =~ ^[0-9]+$ ]] && [ "${#item}" -gt 1 ] && [[ "$item" == 0* ]]; then
      return 1
    fi
  done
}

semver_valid() {
  local value=$1
  local core_with_pre=$value
  local core
  local prerelease=''
  local build=''
  local item
  local IFS=.
  local -a core_parts

  if [[ "$core_with_pre" == *+* ]]; then
    build=${core_with_pre#*+}
    core_with_pre=${core_with_pre%%+*}
    semver_identifier_list_valid "$build" 0 || return 1
  fi
  if [[ "$core_with_pre" == *-* ]]; then
    prerelease=${core_with_pre#*-}
    core=${core_with_pre%%-*}
    semver_identifier_list_valid "$prerelease" 1 || return 1
  else
    core=$core_with_pre
  fi
  case "$core" in
    .*|*.|*..*) return 1 ;;
  esac
  read -r -a core_parts <<<"$core"
  [ "${#core_parts[@]}" -eq 3 ] || return 1
  for item in "${core_parts[@]}"; do
    [[ "$item" =~ ^(0|[1-9][0-9]*)$ ]] || return 1
  done
}

semver_int_compare() {
  local left=$1
  local right=$2
  local LC_ALL=C
  while [ "${#left}" -gt 1 ] && [ "${left#0}" != "$left" ]; do left=${left#0}; done
  while [ "${#right}" -gt 1 ] && [ "${right#0}" != "$right" ]; do right=${right#0}; done
  if [ "${#left}" -lt "${#right}" ]; then
    printf '%s\n' -1
  elif [ "${#left}" -gt "${#right}" ]; then
    printf '%s\n' 1
  elif [ "$left" = "$right" ]; then
    printf '%s\n' 0
  elif [[ "$left" < "$right" ]]; then
    printf '%s\n' -1
  else
    printf '%s\n' 1
  fi
}

semver_core() {
  local value=$1
  value=${value%%+*}
  printf '%s\n' "${value%%-*}"
}

semver_prerelease() {
  local value=$1
  value=${value%%+*}
  if [[ "$value" == *-* ]]; then
    printf '%s\n' "${value#*-}"
  else
    printf '%s\n' ''
  fi
}

semver_prerelease_compare() {
  local left=$1
  local right=$2
  local left_item right_item result
  local left_numeric right_numeric
  local i
  local left_count right_count
  local LC_ALL=C
  local IFS=.
  local -a left_parts right_parts

  if [ -z "$left" ] && [ -z "$right" ]; then printf '%s\n' 0; return; fi
  [ -z "$left" ] && { printf '%s\n' 1; return; }
  [ -z "$right" ] && { printf '%s\n' -1; return; }
  read -r -a left_parts <<<"$left"
  read -r -a right_parts <<<"$right"
  left_count=${#left_parts[@]}
  right_count=${#right_parts[@]}
  i=0
  while [ "$i" -lt "$left_count" ] && [ "$i" -lt "$right_count" ]; do
    left_item=${left_parts[$i]}
    right_item=${right_parts[$i]}
    left_numeric=0
    right_numeric=0
    [[ "$left_item" =~ ^[0-9]+$ ]] && left_numeric=1
    [[ "$right_item" =~ ^[0-9]+$ ]] && right_numeric=1
    if [ "$left_numeric" -eq 1 ] && [ "$right_numeric" -eq 1 ]; then
      result=$(semver_int_compare "$left_item" "$right_item")
    elif [ "$left_numeric" -eq 1 ] && [ "$right_numeric" -eq 0 ]; then
      result=-1
    elif [ "$left_numeric" -eq 0 ] && [ "$right_numeric" -eq 1 ]; then
      result=1
    elif [[ "$left_item" == "$right_item" ]]; then
      result=0
    elif [[ "$left_item" < "$right_item" ]]; then
      result=-1
    else
      result=1
    fi
    [ "$result" -eq 0 ] || { printf '%s\n' "$result"; return; }
    i=$((i + 1))
  done
  if [ "$left_count" -lt "$right_count" ]; then printf '%s\n' -1
  elif [ "$left_count" -gt "$right_count" ]; then printf '%s\n' 1
  else printf '%s\n' 0
  fi
}

semver_compare() {
  local left=$1
  local right=$2
  local left_core right_core left_pre right_pre
  local left_major left_minor left_patch
  local right_major right_minor right_patch
  local result
  local IFS=.

  left_core=$(semver_core "$left")
  right_core=$(semver_core "$right")
  read -r left_major left_minor left_patch <<<"$left_core"
  read -r right_major right_minor right_patch <<<"$right_core"
  result=$(semver_int_compare "$left_major" "$right_major")
  [ "$result" -eq 0 ] || { printf '%s\n' "$result"; return; }
  result=$(semver_int_compare "$left_minor" "$right_minor")
  [ "$result" -eq 0 ] || { printf '%s\n' "$result"; return; }
  result=$(semver_int_compare "$left_patch" "$right_patch")
  [ "$result" -eq 0 ] || { printf '%s\n' "$result"; return; }
  left_pre=$(semver_prerelease "$left")
  right_pre=$(semver_prerelease "$right")
  semver_prerelease_compare "$left_pre" "$right_pre"
}

ROOT='.'
COMMAND=''
KEY=''
APPLY=0

[ "$#" -gt 0 ] || { usage >&2; exit "$EX_USAGE"; }
COMMAND=$1
shift

case "$COMMAND" in
  inspect|validate|migrate)
    ;;
  resolve)
    [ "$#" -gt 0 ] || { usage >&2; exit "$EX_USAGE"; }
    KEY=$1
    shift
    ;;
  -h|--help|help)
    usage
    exit 0
    ;;
  *)
    usage >&2
    exit "$EX_USAGE"
    ;;
esac

while [ "$#" -gt 0 ]; do
  case "$1" in
    --root)
      [ "$#" -ge 2 ] || fail '--root requires a directory' "$EX_USAGE"
      ROOT=$2
      shift 2
      ;;
    --root=*)
      ROOT=${1#--root=}
      shift
      ;;
    --apply)
      [ "$COMMAND" = migrate ] || fail '--apply is only valid for migrate' "$EX_USAGE"
      APPLY=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      fail "unexpected argument: $1" "$EX_USAGE"
      ;;
  esac
done

require_jq

[ -d "$ROOT" ] || fail "root directory does not exist: $ROOT" "$EX_MISSING"
ROOT=$(cd "$ROOT" 2>/dev/null && pwd -P) || fail "cannot enter root directory: $ROOT" "$EX_MISSING"
META="$ROOT/.do-it/specs/_meta.json"
[ -f "$META" ] || fail "config does not exist: $META" "$EX_MISSING"

WORK_DIR=$(mktemp -d "${TMPDIR:-/tmp}/do-it-meta-config.XXXXXX") || fail 'cannot create temporary directory' 1
cleanup() {
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT HUP INT TERM

CURRENT_CANONICAL="$WORK_DIR/current.json"
PROPOSED="$WORK_DIR/proposed.json"
ERRORS="$WORK_DIR/errors.txt"
SOURCE_RAW="$WORK_DIR/source.raw"

# jq accepts a stream of JSON values.  A config is one strict JSON document,
# so slurp and require exactly one value before checking that it is an object.
check_json_object_for_file() {
  local file=$1
  jq -e -s 'length == 1' "$file" >/dev/null 2>&1 || return 1
  jq -e -s '.[0] | type == "object"' "$file" >/dev/null 2>&1 || return 1
  return 0
}

check_json_object() {
  if ! check_json_object_for_file "$META"; then
    if jq -e -s 'length == 1' "$META" >/dev/null 2>&1; then
      printf 'meta-config: config must be a JSON object: %s\n' "$META" >&2
    else
      printf 'meta-config: invalid JSON: %s\n' "$META" >&2
    fi
    return "$EX_JSON"
  fi
}

validate_spec_version_file() {
  local file=$1
  local out=$2
  local value
  local comparison

  if ! jq -e 'has("spec_version")' "$file" >/dev/null 2>&1; then
    return 0
  fi
  value=$(jq -r '.spec_version' "$file" 2>/dev/null) || value=''
  if ! semver_valid "$value"; then
    printf '%s\n' 'spec_version: expected SemVer MAJOR.MINOR.PATCH (for example 0.6.0)' >>"$out"
    return 0
  fi
  comparison=$(semver_compare "$value" "$SPEC_VERSION")
  if [ "$comparison" -gt 0 ]; then
    printf 'future spec_version: %s is newer than supported %s; refusing downgrade\n' "$value" "$SPEC_VERSION" >>"$out"
  fi
}

# Emit one validation finding per line.  Unknown fields intentionally do not
# appear here: migration carries them through unchanged.
validate_file() {
  local file=$1
  local out=$2
  if ! jq -r '
    def field_type($key; $want):
      if has($key) then
        .[$key] as $v
        | if (($v | type) != $want)
          then "\($key): expected \($want), got \($v | type)"
          else empty
          end
      else empty
      end;
    def field_nonempty_string($key):
      if has($key) then
        .[$key] as $v
        | if (($v | type) != "string")
          then "\($key): expected string, got \($v | type)"
          elif $v == ""
          then "\($key): must not be empty"
          else empty
          end
      else empty
      end;
    def field_enum($key; $values):
      if has($key) then
        .[$key] as $v
        | if (($v | type) != "string")
          then "\($key): expected string, got \($v | type)"
          elif (($values | index($v)) == null)
          then ("\($key): unsupported value \($v|tojson); expected one of " + ($values | join(", ")))
          else empty
          end
      else empty
      end;
    def field_nonnegative_int($key):
      if has($key) then
        .[$key] as $v
        | if (($v | type) != "number" or ($v != ($v | floor)) or ($v < 0))
          then "\($key): expected a nonnegative integer"
          else empty
          end
      else empty
      end;
    def field_repo_path($key):
      if has($key) then
        .[$key] as $v
        | if (($v | type) != "string")
          then "\($key): expected repo-relative path string, got \($v | type)"
          elif ($v == "" or ($v | startswith("/")) or ($v | startswith("~")) or ($v | test("^[A-Za-z]:")) or (any(($v | split("/"))[]; . == "..")))
          then "\($key): must be a repo-relative path"
          else empty
          end
      else empty
      end;

    [
      (if (has("project_type") | not) then "missing required field: project_type" else empty end),
      (if (has("project_name") | not) then "missing required field: project_name" else empty end),
      field_enum("project_type"; ["software", "generic"]),
      field_nonempty_string("project_name"),
      field_type("branch_name"; "string"),
      (if has("project_type") and .project_type == "software" and ((has("branch_name") | not) or (.branch_name | type) != "string" or .branch_name == "") then "project_type software requires a non-empty branch_name" else empty end),
      field_enum("loop_mode"; ["interactive", "autonomous"]),
      field_type("frontend_first"; "boolean"),
      field_type("platforms"; "array"),
      (if has("platforms") and (.platforms | type) == "array" and (any(.platforms[]; . as $platform | (($platform | type) != "string") or ((["web", "website", "rn-expo", "native-ios", "native-android"] | index($platform)) == null))) then "platforms: expected only supported platform strings" else empty end),
      field_enum("gate_strictness"; ["strict", "per-feature", "soft"]),
      field_type("first_paint"; "boolean"),
      field_type("preview_url"; "string"),
      field_enum("package_manager"; ["npm", "pnpm", "yarn", "bun", "uv", "poetry", "cargo", "go"]),
      field_enum("test_runner"; ["vitest", "jest", "playwright", "pytest", "go-test", "swift-test", "gradle-test"]),
      field_type("typecheck_cmd"; "string"),
      field_type("lint_cmd"; "string"),
      field_type("test_cmd"; "string"),
      field_type("dev_cmd"; "string"),
      field_type("build_cmd"; "string"),
      field_enum("commit_convention"; ["conventional", "gitmoji", "freeform"]),
      field_type("production_branch"; "string"),
      field_type("branch_per_change"; "boolean"),
      field_type("branch_template"; "string"),
      field_type("auto_merge"; "boolean"),
      field_type("use_worktrees"; "boolean"),
      field_enum("review_cadence"; ["per-feature", "per-task", "off"]),
      field_enum("wiki_cadence"; ["per-feature", "per-task", "off"]),
      field_enum("ui_verify"; ["auto", "argent", "playwright", "manual", "none"]),
      field_type("security_scan"; "boolean"),
      field_nonnegative_int("max_iterations_default"),
      field_nonnegative_int("no_progress_limit"),
      field_nonnegative_int("tasks_per_turn"),
      field_nonnegative_int("subagent_concurrency"),
      field_nonnegative_int("max_parallel"),
      field_enum("autonomy_level"; ["cautious", "balanced", "autonomous"]),
      field_enum("review_mode"; ["auto", "manual"]),
      field_type("safety_stops"; "boolean"),
      field_type("knowledge_maintenance"; "boolean"),
      field_type("verify_reports"; "boolean"),
      field_nonnegative_int("refute_cap"),
      field_type("model_tiers"; "object"),
      (if has("model_tiers") and (.model_tiers | type) == "object"
       then (.model_tiers | to_entries[] | . as $entry |
         if ($entry.value | type) != "object" then "model_tiers.\($entry.key): expected object"
         elif ($entry.value | has("model")) and ((["haiku", "sonnet", "opus", "inherit"] | index($entry.value.model)) == null) then "model_tiers.\($entry.key).model: expected haiku|sonnet|opus|inherit"
         elif ($entry.value | has("effort")) and ((["low", "medium", "high", "xhigh", "max"] | index($entry.value.effort)) == null) then "model_tiers.\($entry.key).effort: expected low|medium|high|xhigh|max"
         else empty end)
       else empty end),
      field_type("spec_version"; "string"),
      field_type("branch_prefix"; "string"),
      field_type("data_source_env"; "string"),
      field_repo_path("mock_data_dir"),
      field_repo_path("test_fixtures_dir"),
      field_repo_path("hooks_dir"),
      (if has("frontend_first") and .frontend_first == true and ((has("platforms") | not) or (.platforms | type) != "array" or (.platforms | length) == 0) then "frontend_first: true requires a non-empty platforms array" else empty end),
      (if has("use_worktrees") and .use_worktrees == true and ((has("branch_name") | not) or (.branch_name | type) != "string" or .branch_name == "") then "use_worktrees: true requires a non-empty branch_name" else empty end),
      (if has("use_worktrees") and .use_worktrees == true and has("branch_per_change") and .branch_per_change == false then "use_worktrees: true requires branch_per_change: true" else empty end)
    ] | .[]
  ' "$file" >"$out" 2>/dev/null; then
    printf 'meta-config: unable to validate JSON: %s\n' "$file" >&2
    return 1
  fi
  validate_spec_version_file "$file" "$out"
  if [ -s "$out" ]; then
    return 1
  fi
  return 0
}

print_validation_errors() {
  while IFS= read -r line; do
    [ -n "$line" ] && printf 'meta-config: validation: %s\n' "$line" >&2
  done <"$ERRORS"
}

# Add aliases before defaults so a present alias can supply its canonical key.
# $strip is deliberately only used for the proposed apply target; no source
# file is changed during inspect or a dry-run.
make_proposal() {
  local strip=$1
  jq -S --argjson defaults "$DEFAULTS_JSON" --arg current_spec "$SPEC_VERSION" --arg strip "$strip" '
    . as $original
    | if (($original | has("branch_template")) | not) and (($original | has("branch_prefix"))) and (($original.branch_prefix | type) == "string")
      then . + {branch_template: ($original.branch_prefix + "{change_id}")}
      else .
      end
    | if (($original | has("subagent_concurrency")) | not) and (($original | has("max_parallel"))) and (($original.max_parallel | type) == "number") and (($original.max_parallel == ($original.max_parallel | floor)) and ($original.max_parallel >= 0))
      then . + {subagent_concurrency: $original.max_parallel}
      else .
      end
    | reduce ($defaults | to_entries[]) as $entry (.;
        if has($entry.key) then . else . + {($entry.key): $entry.value} end
      )
    | .spec_version = $current_spec
    | if (($original | has("knowledge_maintenance")) | not)
      then if (($original | has("wiki_cadence")))
        then . + {knowledge_maintenance: (($original.wiki_cadence == "per-task") or ($original.wiki_cadence == "per-feature"))}
        else . + {knowledge_maintenance: false}
        end
      else .
      end
    | if $strip == "1" then del(.branch_prefix, .max_parallel) else . end
  ' "$META"
}

write_current_canonical() {
  jq -S -c . "$META" >"$CURRENT_CANONICAL" || return 1
}

is_drift() {
  write_current_canonical || return 1
  jq -S -c . "$PROPOSED" >"$WORK_DIR/proposed-canonical.json" || return 1
  if cmp -s "$CURRENT_CANONICAL" "$WORK_DIR/proposed-canonical.json"; then
    return 1
  fi
  return 0
}

print_report() {
  local status=$1
  printf 'meta-config: %s\n' "$COMMAND"
  printf 'root: %s\n' "$ROOT"
  printf 'config: %s\n' "$META"
  printf 'status: %s\n' "$status"
  printf '\ncurrent JSON:\n'
  jq -S . "$META"
  printf '\nproposed JSON (apply target):\n'
  jq -S . "$PROPOSED"
  printf '\nchanges:\n'
  if jq -n -r --slurpfile current "$META" --slurpfile proposed "$PROPOSED" '
    ((($current[0] | keys) + ($proposed[0] | keys)) | unique | sort)[] as $key
    | if (($current[0] | has($key)) | not)
      then "+ \($key) = \($proposed[0][$key] | tojson)"
      elif (($proposed[0] | has($key)) | not)
      then "- \($key) (removed)"
      elif $current[0][$key] != $proposed[0][$key]
      then "~ \($key): \($current[0][$key] | tojson) -> \($proposed[0][$key] | tojson)"
      else empty
      end
  ' >"$WORK_DIR/changes.txt"; then
    if [ -s "$WORK_DIR/changes.txt" ]; then
      while IFS= read -r line; do printf '%s\n' "$line"; done <"$WORK_DIR/changes.txt"
    else
      printf '%s\n' '- none'
    fi
  else
    printf '%s\n' '- unavailable'
  fi
}

check_json_object
JSON_STATUS=$?
[ "$JSON_STATUS" -eq 0 ] || exit "$JSON_STATUS"
cp "$META" "$SOURCE_RAW" || fail 'cannot snapshot config before inspection' 1

case "$COMMAND" in
  inspect|validate|migrate)
    if ! validate_file "$META" "$ERRORS"; then
      print_validation_errors
      if grep -q '^future spec_version:' "$ERRORS"; then
        exit "$EX_FUTURE"
      fi
      if grep -q '^missing required field:' "$ERRORS" || grep -q '^project_type software requires' "$ERRORS"; then
        [ "$COMMAND" = migrate ] && [ "$APPLY" -eq 1 ] && exit "$EX_BLOCKED"
      fi
      exit "$EX_INVALID"
    fi
    ;;
esac

case "$COMMAND" in
  inspect)
    if ! make_proposal 1 >"$PROPOSED"; then
      fail 'could not build migration proposal' 1
    fi
    if validate_file "$PROPOSED" "$ERRORS"; then
      :
    else
      print_validation_errors
      exit "$EX_INVALID"
    fi
    if is_drift; then
      print_report drift
      exit "$EX_DRIFT"
    fi
    print_report current
    exit 0
    ;;

  validate)
    if ! make_proposal 1 >"$PROPOSED"; then
      fail 'could not build migration proposal' 1
    fi
    if ! validate_file "$PROPOSED" "$ERRORS"; then
      print_validation_errors
      exit "$EX_INVALID"
    fi
    if is_drift; then
      printf 'meta-config: valid, but migration is available for %s\n' "$META"
      exit "$EX_DRIFT"
    fi
    printf 'meta-config: valid and current: %s\n' "$META"
    exit 0
    ;;

  resolve)
    validate_spec_version_file "$META" "$ERRORS"
    if [ -s "$ERRORS" ]; then
      print_validation_errors
      if grep -q '^future spec_version:' "$ERRORS"; then
        exit "$EX_FUTURE"
      fi
      exit "$EX_INVALID"
    fi
    # Resolve the handful of values consumed by shell integrations.  Presence
    # checks intentionally do not use // so false, zero, and empty values win.
    if ! jq -r -c --arg key "$KEY" '
      if $key == "branch_template" then
        if has("branch_template") then .branch_template
        elif has("branch_prefix") then
          if (.branch_prefix | type) == "string" then (.branch_prefix + "{change_id}") else error("branch_prefix must be a string") end
        else "feat/{feature}-{slug}"
        end
      elif $key == "subagent_concurrency" then
        if has("subagent_concurrency") then .subagent_concurrency
        elif has("max_parallel") then
          if ((.max_parallel | type) == "number") and (.max_parallel == (.max_parallel | floor)) and (.max_parallel >= 0) then .max_parallel else error("max_parallel must be a nonnegative integer") end
        else 4
        end
      elif $key == "knowledge_maintenance" then
        if has("knowledge_maintenance") then .knowledge_maintenance
        elif has("wiki_cadence") then
          if .wiki_cadence == "per-task" or .wiki_cadence == "per-feature" then true
          elif .wiki_cadence == "off" then false
          else error("wiki_cadence must be per-feature, per-task, or off")
          end
        else false
        end
      elif $key == "no_progress_limit" then if has($key) then .[$key] else 3 end
      elif $key == "branch_per_change" then if has($key) then .[$key] else true end
      elif $key == "production_branch" then if has($key) then .[$key] else "main" end
      elif $key == "spec_version" then if has($key) then .[$key] else "0.6.0" end
      elif $key == "project_type" then if has($key) then .[$key] else error("missing required key: project_type") end
      elif $key == "loop_mode" then if has($key) then .[$key] else "interactive" end
      elif $key == "frontend_first" then if has($key) then .[$key] else false end
      elif $key == "platforms" then if has($key) then .[$key] else [] end
      elif $key == "review_cadence" then if has($key) then .[$key] else "per-feature" end
      elif $key == "wiki_cadence" then if has($key) then .[$key] else null end
      elif $key == "max_iterations_default" then if has($key) then .[$key] else 20 end
      elif $key == "tasks_per_turn" then if has($key) then .[$key] else 5 end
      elif $key == "commit_convention" then if has($key) then .[$key] else "conventional" end
      elif $key == "verify_reports" then if has($key) then .[$key] else false end
      elif $key == "refute_cap" then if has($key) then .[$key] else 6 end
      elif $key == "model_tiers" then if has($key) then .[$key] else {} end
      else error("unsupported key: \($key)")
      end
    ' "$META" >"$WORK_DIR/resolved.txt" 2>"$WORK_DIR/resolve-error"; then
      message=$(<"$WORK_DIR/resolve-error")
      [ -n "$message" ] || message="could not resolve key: $KEY"
      fail "$message" "$EX_INVALID"
    fi
    # jq -r keeps strings shell-friendly while -c keeps arrays/objects compact.
    printf '%s\n' "$(<"$WORK_DIR/resolved.txt")"
    exit 0
    ;;

  migrate)
    if ! make_proposal 1 >"$PROPOSED"; then
      fail 'could not build migration proposal' 1
    fi
    if ! validate_file "$PROPOSED" "$ERRORS"; then
      print_validation_errors
      exit "$EX_INVALID"
    fi
    if ! is_drift; then
      printf 'meta-config: already current; no migration needed: %s\n' "$META"
      exit 0
    fi

    if [ "$APPLY" -eq 0 ]; then
      print_report 'migration available (dry run)'
      exit 0
    fi

    cmp -s "$META" "$SOURCE_RAW" || fail 'config changed during inspection; rerun /do-it:config' 1

    BACKUP_DIR="$ROOT/.do-it/migration-backup"
    mkdir -p "$BACKUP_DIR" || fail "cannot create backup directory: $BACKUP_DIR" 1
    stamp=$(date -u '+%Y%m%dT%H%M%SZ')
    BACKUP="$BACKUP_DIR/meta-$stamp.json"
    suffix=1
    while [ -e "$BACKUP" ]; do
      BACKUP="$BACKUP_DIR/meta-$stamp-$suffix.json"
      suffix=$((suffix + 1))
    done
    cp -p "$META" "$BACKUP" || fail "cannot create backup: $BACKUP" 1

    META_DIR=$(dirname "$META")
    TEMP_META=$(mktemp "$META_DIR/.meta.json.tmp.XXXXXX") || fail 'cannot create same-directory temporary config' 1
    trap 'rm -f "$TEMP_META"; cleanup' EXIT HUP INT TERM
    if ! jq -S . "$PROPOSED" >"$TEMP_META"; then
      fail 'could not write proposed config' 1
    fi
    if ! check_json_object_for_file "$TEMP_META"; then
      fail 'temporary config failed JSON validation' "$EX_JSON"
    fi
    if ! validate_file "$TEMP_META" "$ERRORS"; then
      print_validation_errors
      fail 'temporary config failed validation' "$EX_INVALID"
    fi
    mv -f "$TEMP_META" "$META" || fail 'could not atomically replace config' 1
    printf 'meta-config: migrated %s\n' "$META"
    printf 'backup: %s\n' "$BACKUP"
    exit 0
    ;;
esac
