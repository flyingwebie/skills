#!/usr/bin/env bash
# Do-it workflow-script tests. Run from any working directory with:
#   bash do-it/tests/workflows.test.sh
#
# A Workflow script is not a plain ES module: its body runs inside an async
# wrapper, so top-level `await` and `return` are legal there and illegal to a
# bare `node --check`. This harness reproduces the real wrapper before parsing,
# then asserts the constraints the Workflow contract actually imposes.

set -uo pipefail

PLUGIN_ROOT="$(cd "$(dirname "$0")/.." 2>/dev/null && pwd -P)"
WF_DIR="$PLUGIN_ROOT/workflows"
TMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/do-it-wf-tests.XXXXXX")
TESTS=0
FAILURES=0

cleanup() { rm -rf "$TMP_ROOT"; }
trap cleanup EXIT HUP INT TERM

fail_test() { printf 'not ok - %s\n' "$1"; FAILURES=$((FAILURES + 1)); }
pass_test() { printf 'ok - %s\n' "$1"; }

check() {
  local label=$1 cond=$2
  TESTS=$((TESTS + 1))
  if [ "$cond" = "0" ]; then pass_test "$label"; else fail_test "$label"; fi
}

[ -d "$WF_DIR" ] || { echo '1..0 # SKIP no workflows/ directory'; exit 0; }
command -v node >/dev/null 2>&1 || { echo '1..0 # SKIP node is required to parse workflow scripts'; exit 0; }

# Reproduce the real execution shape: `export const meta` becomes a plain const,
# and the body is wrapped in an async function so await/return parse as they do
# at runtime. The wrapper is never invoked — this is a syntax check only.
wrap() {
  local src=$1 out=$2
  {
    printf 'const __globals = { agent: 0, parallel: 0, pipeline: 0, log: 0, phase: 0, args: 0, budget: 0, workflow: 0 };\n'
    printf 'async function __wf(agent, parallel, pipeline, log, phase, args, budget, workflow) {\n'
    sed 's/^export const meta/const meta/' "$src"
    printf '\n}\nvoid __wf; void __globals;\n'
  } >"$out"
}

for f in "$WF_DIR"/*.js; do
  [ -e "$f" ] || continue
  name=$(basename "$f")
  wrapped="$TMP_ROOT/${name%.js}.wrapped.js"
  wrap "$f" "$wrapped"

  if node --input-type=module --check <"$wrapped" 2>"$TMP_ROOT/err"; then
    check "$name parses as a workflow script" 0
  else
    check "$name parses as a workflow script" 1
    sed 's/^/      /' "$TMP_ROOT/err" | head -6
  fi

  # meta must be a pure literal — the host reads it without executing the body.
  if grep -qE '^export const meta = \{' "$f"; then
    check "$name declares meta as an exported literal" 0
  else
    check "$name declares meta as an exported literal" 1
  fi
  for key in name description phases; do
    if sed -n '/^export const meta/,/^}/p' "$f" | grep -qE "^ *${key}:"; then
      check "$name meta has $key" 0
    else
      check "$name meta has $key" 1
    fi
  done

  # Every phase() title must have a matching meta.phases entry, and vice versa.
  meta_titles=$(sed -n '/^export const meta/,/^}/p' "$f" \
    | grep -oE "title: '[^']+'" | sed "s/title: '//; s/'$//" | sort -u)
  used_titles=$(grep -oE "phase\('[^']+'\)" "$f" | sed "s/phase('//; s/')$//" | sort -u)
  if [ "$meta_titles" = "$used_titles" ]; then
    check "$name meta.phases matches its phase() calls" 0
  else
    check "$name meta.phases matches its phase() calls" 1
    printf '      meta: %s\n      used: %s\n' "$(echo "$meta_titles" | tr '\n' ' ')" "$(echo "$used_titles" | tr '\n' ' ')"
  fi

  # Banned at runtime: these throw inside a workflow because they break resume.
  # Strip comments first so the prose explaining the ban does not trip it.
  body=$(sed -E 's;//.*$;;' "$f" | sed -E '/^\s*\*/d')
  for banned in 'Date\.now\(' 'Math\.random\(' 'require\(' 'process\.env'; do
    if printf '%s' "$body" | grep -qE "$banned"; then
      check "$name avoids $banned" 1
    else
      check "$name avoids $banned" 0
    fi
  done

  # No filesystem access: the script itself has none. Its agents do.
  if printf '%s' "$body" | grep -qE "from '(node:)?fs'|readFileSync|writeFileSync"; then
    check "$name does not touch the filesystem" 1
  else
    check "$name does not touch the filesystem" 0
  fi
done

# The harness must actually be able to fail.
cat >"$TMP_ROOT/broken.js" <<'EOF'
export const meta = { name: 'x', description: 'y', phases: [] }
const x = ;
EOF
wrap "$TMP_ROOT/broken.js" "$TMP_ROOT/broken.wrapped.js"
TESTS=$((TESTS + 1))
if node --input-type=module --check <"$TMP_ROOT/broken.wrapped.js" >/dev/null 2>&1; then
  fail_test 'the harness rejects a syntactically broken script'
else
  pass_test 'the harness rejects a syntactically broken script'
fi

# Top-level await and return must PASS — they are legal in a workflow body.
cat >"$TMP_ROOT/legal.js" <<'EOF'
export const meta = { name: 'x', description: 'y', phases: [{ title: 'A' }] }
phase('A')
const r = await agent('hi', { phase: 'A' })
return { r }
EOF
wrap "$TMP_ROOT/legal.js" "$TMP_ROOT/legal.wrapped.js"
TESTS=$((TESTS + 1))
if node --input-type=module --check <"$TMP_ROOT/legal.wrapped.js" >/dev/null 2>&1; then
  pass_test 'top-level await and return are accepted'
else
  fail_test 'top-level await and return are accepted'
fi

printf '\n%d tests, %d failures\n' "$TESTS" "$FAILURES"
[ "$FAILURES" -eq 0 ]
