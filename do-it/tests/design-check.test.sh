#!/usr/bin/env bash
# Do-it design-check tests. Run from any working directory with:
#   bash do-it/tests/design-check.test.sh

set -uo pipefail

PLUGIN_ROOT="$(cd "$(dirname "$0")/.." 2>/dev/null && pwd -P)"
SCRIPT="$PLUGIN_ROOT/scripts/design-check.sh"
TMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/do-it-design-tests.XXXXXX")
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
  if grep -qF "$needle" "$LAST_OUT"; then fail_test "$label (output contained '$needle')"; else pass_test "$label"; fi
}

command -v jq >/dev/null 2>&1 || { echo '1..0 # SKIP jq is required'; exit 0; }

# ── the known-good fixture ──────────────────────────────────────────────────
GOOD="$TMP_ROOT/good.json"
cat >"$GOOD" <<'EOF'
{
  "color": {
    "brand": {"50":"#eef2ff","100":"#e0e7ff","200":"#c7d2fe","300":"#a5b4fc","400":"#6366f1","500":"#4f46e5","600":"#4338ca","700":"#3730a3","800":"#312e81","900":"#1e1b4b"},
    "neutral": {"0":"#ffffff","1000":"#000000"},
    "semantic": {"success":{"fg":"#14532d","bg":"#dcfce7"},"warning":{"fg":"#713f12","bg":"#fef9c3"},"danger":{"fg":"#7f1d1d","bg":"#fee2e2"},"info":{"fg":"#1e3a8a","bg":"#dbeafe"}},
    "surface": {"background":"#ffffff","card":"#ffffff","subtle":"#f8fafc"},
    "text": {"primary":"#0f172a","secondary":"#334155","muted":"#64748b","inverse":"#ffffff"},
    "border": {"default":"#e2e8f0","muted":"#f1f5f9","focus":"#4f46e5"}
  },
  "typography": {
    "family": {"sans":"system-ui","mono":"ui-monospace"},
    "weight": {"regular":400,"semibold":600,"bold":700},
    "scale": {
      "display":{"size":"3rem","lineHeight":1.1,"weight":700},
      "h1":{"size":"2.25rem","lineHeight":1.2,"weight":700},
      "h2":{"size":"1.875rem","lineHeight":1.2,"weight":600},
      "h3":{"size":"1.5rem","lineHeight":1.3,"weight":600},
      "h4":{"size":"1.25rem","lineHeight":1.4,"weight":600},
      "body-lg":{"size":"1.125rem","lineHeight":1.5,"weight":400},
      "body":{"size":"1rem","lineHeight":1.5,"weight":400},
      "small":{"size":"0.875rem","lineHeight":1.5,"weight":400},
      "caption":{"size":"0.75rem","lineHeight":1.5,"weight":400}
    }
  },
  "spacing": {"0":"0rem","1":"0.25rem","2":"0.5rem","3":"0.75rem","4":"1rem","6":"1.5rem","8":"2rem","12":"3rem","16":"4rem","24":"6rem"},
  "radius": {"none":"0","sm":"0.25rem","md":"0.5rem","lg":"1rem","full":"9999px"},
  "darkMode": {
    "color": {
      "brand": {"50":"#312e81","100":"#3730a3","200":"#4338ca","300":"#4f46e5","400":"#6366f1","500":"#818cf8","600":"#a5b4fc","700":"#c7d2fe","800":"#e0e7ff","900":"#eef2ff"},
      "neutral": {"0":"#000000","1000":"#ffffff"},
      "semantic": {"success":{"fg":"#bbf7d0","bg":"#14532d"},"warning":{"fg":"#fef08a","bg":"#713f12"},"danger":{"fg":"#fecaca","bg":"#7f1d1d"},"info":{"fg":"#bfdbfe","bg":"#1e3a8a"}},
      "surface": {"background":"#0f172a","card":"#1e293b","subtle":"#020617"},
      "text": {"primary":"#f8fafc","secondary":"#e2e8f0","muted":"#94a3b8","inverse":"#0f172a"},
      "border": {"default":"#334155","muted":"#1e293b","focus":"#a5b4fc"}
    }
  }
}
EOF

mutate() {
  # mutate <name> <jq filter> -> prints the path of the mutated fixture
  local name=$1
  local filter=$2
  local out="$TMP_ROOT/$name.json"
  jq "$filter" "$GOOD" >"$out" || { echo "mutate failed: $name" >&2; exit 1; }
  printf '%s\n' "$out"
}

# ── usage and environment ───────────────────────────────────────────────────
expect_rc 2 'no argument is a usage error' "$SCRIPT"
expect_rc 2 'a missing file is an environment error' "$SCRIPT" "$TMP_ROOT/nope.json"
printf 'not json' >"$TMP_ROOT/bad.json"
expect_rc 2 'invalid JSON is an environment error' "$SCRIPT" "$TMP_ROOT/bad.json"

# ── the good fixture is clean ───────────────────────────────────────────────
expect_rc 0 'a compliant token file passes' "$SCRIPT" "$GOOD"
expect_out 'clean' 'a pass says what it checked'

# ── contrast ────────────────────────────────────────────────────────────────
# #777777 on white is 4.48:1 — just under AA. A model reading that hex cannot
# tell it from a passing one. That is the entire point of this gate.
NEAR=$(mutate near '.color.text.primary = "#777777"')
expect_rc 1 'a pair at 4.48:1 fails AA' "$SCRIPT" "$NEAR"
expect_out 'text.primary on surface.background' 'the failing pair is named'
expect_out '4.48:1' 'the computed ratio is reported'

JUST=$(mutate just '.color.text.primary = "#727272"')
expect_rc 0 'a pair just over the threshold passes' "$SCRIPT" "$JUST"

# The near-miss that only a per-surface sweep catches: #747474 clears 4.5:1
# against pure white and fails at 4.47:1 against the off-white subtle surface.
# Checking text against one background instead of every surface misses this.
SUBTLE=$(mutate subtle '.color.text.primary = "#747474"')
expect_rc 1 'a color that passes on white can still fail on the subtle surface' "$SCRIPT" "$SUBTLE"
expect_out 'on surface.subtle' 'the sweep names the surface that failed'

# muted is allowed down to 3:1 and no lower
MUTED_OK=$(mutate muted_ok '.color.text.muted = "#8a8a8a"')
expect_rc 0 'muted at 3.1:1 passes its lower bar' "$SCRIPT" "$MUTED_OK"
MUTED_BAD=$(mutate muted_bad '.color.text.muted = "#aaaaaa"')
expect_rc 1 'muted below 3:1 fails' "$SCRIPT" "$MUTED_BAD"

DARKFAIL=$(mutate darkfail '.darkMode.color.text.primary = "#334155"')
expect_rc 1 'the dark tree is checked too' "$SCRIPT" "$DARKFAIL"
expect_out 'dark contrast' 'a dark-tree failure is labelled dark'

SEM=$(mutate sem '.color.semantic.danger.fg = "#f87171"')
expect_rc 1 'a semantic fg/bg pair below AA fails' "$SCRIPT" "$SEM"

FOCUS=$(mutate focus '.color.border.focus = "#e2e8f0"')
expect_rc 1 'a focus border below 3:1 fails' "$SCRIPT" "$FOCUS"

NOTHEX=$(mutate nothex '.color.text.primary = "rgb(15,23,42)"')
expect_rc 1 'a non-hex color is a finding, never a silent skip' "$SCRIPT" "$NOTHEX"
expect_out 'not a hex color' 'the non-hex value is named'

SHORT=$(mutate short '.color.surface.background = "#fff"')
expect_rc 0 'three-digit hex is expanded, not rejected' "$SCRIPT" "$SHORT"

# ── spacing and radius ──────────────────────────────────────────────────────
OFFGRID=$(mutate offgrid '.spacing["3"] = "10px"')
expect_rc 1 'a 10px spacing value is off the 4px grid' "$SCRIPT" "$OFFGRID"
expect_out 'off the 4px grid' 'the grid violation is named'

REMOK=$(mutate remok '.spacing["3"] = "0.75rem"')
expect_rc 0 'rem values are converted before the grid check' "$SCRIPT" "$REMOK"

PXOK=$(mutate pxok '.spacing["3"] = "12px"')
expect_rc 0 'px values pass the grid check' "$SCRIPT" "$PXOK"

MISSSP=$(mutate misssp 'del(.spacing["6"])')
expect_rc 1 'a missing spacing step is a finding' "$SCRIPT" "$MISSSP"

BADR=$(mutate badr '.radius.xl = "2rem"')
expect_rc 1 'a radius key off the named scale fails' "$SCRIPT" "$BADR"
expect_out 'named scale' 'the radius scale is named'

# ── required keys ───────────────────────────────────────────────────────────
NODARK=$(mutate nodark 'del(.darkMode)')
expect_rc 1 'a missing darkMode color subtree fails' "$SCRIPT" "$NODARK"
expect_out 'darkMode.color subtree is missing' 'the missing dark subtree is named'

# The darkMode requirement is scoped to color. Typography and spacing have no
# dark variant, and asserting one would fail every valid file.
expect_rc 0 'typography and spacing need no dark variant' "$SCRIPT" "$GOOD"
expect_not_out 'darkMode.typography' 'no dark typography is demanded'
expect_not_out 'darkMode.spacing' 'no dark spacing is demanded'

MISSKEY=$(mutate misskey 'del(.color.border.focus)')
expect_rc 1 'a missing required color key fails' "$SCRIPT" "$MISSKEY"
expect_out 'missing key border.focus' 'the missing key is named'

MISSSCALE=$(mutate missscale 'del(.typography.scale["body-lg"])')
expect_rc 1 'a missing type scale step fails' "$SCRIPT" "$MISSSCALE"

# ── budgets ─────────────────────────────────────────────────────────────────
WEIGHTS=$(mutate weights '.typography.weight = {"a":100,"b":300,"c":400,"d":700}')
expect_rc 1 'more than three font weights exceeds the budget' "$SCRIPT" "$WEIGHTS"
expect_out 'font weights loaded' 'the weight budget is named'

FAMS=$(mutate fams '.typography.family = {"sans":"a","serif":"b","display":"c","mono":"d"}')
expect_rc 1 'more than two non-mono families exceeds the budget' "$SCRIPT" "$FAMS"

SHORTBRAND=$(mutate shortbrand '.color.brand = {"500":"#4f46e5","600":"#4338ca"}')
expect_rc 1 'a truncated brand scale is a finding' "$SCRIPT" "$SHORTBRAND"

# ── foundation.json, when given ─────────────────────────────────────────────
FGOOD="$TMP_ROOT/foundation-good.json"
cat >"$FGOOD" <<'EOF'
{"foundation_version":1,
 "shell":{"regions":["navigation","main"],"responsive":"stack under 768"},
 "primitives":[{"name":"Button","variants":["primary","secondary"],"states":["default","focus","disabled"],"a11y":"button"}]}
EOF
expect_rc 0 'a valid foundation passes alongside tokens' "$SCRIPT" "$GOOD" "$FGOOD"

FBAD="$TMP_ROOT/foundation-bad.json"
printf '%s\n' '{"shell":{"regions":[]},"primitives":[]}' >"$FBAD"
expect_rc 1 'an empty foundation is a finding' "$SCRIPT" "$GOOD" "$FBAD"
expect_out 'foundation_version' 'the missing foundation version is named'

printf '\n%d tests, %d failures\n' "$TESTS" "$FAILURES"
[ "$FAILURES" -eq 0 ]
