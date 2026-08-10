#!/usr/bin/env bash
# do-it/scripts/design-check.sh — the design system's mechanical gate.
#
# The design skill demands "every text-on-surface pair verified WCAG AA before
# saving" and lists "an audit PASS without computed contrast ratios" as an
# anti-pattern. Contrast is arithmetic on hex: the worst thing to ask a model to
# do by eye, and the easiest thing for a script. This is that script.
#
# Usage:
#   design-check.sh <tokens.json> [foundation.json]
#
# Exit: 0 = clean, 1 = findings (one line each on stdout), 2 = usage/environment.
#
# Checks
#   contrast   WCAG 2.x relative luminance, light tree and darkMode tree
#   spacing    every spacing value a 4px multiple; radius keys on the named scale
#   keys       the required key paths from skills/design/SKILL.md exist
#   budgets    brand hues, font weights, font families (references/design-rules.md)
#
# There is deliberately no degrade-with-a-warning path. A contrast gate that can
# silently skip is the false PASS it exists to prevent.

set -uo pipefail

TOKENS="${1:-}"
FOUNDATION="${2:-}"

if [ -z "$TOKENS" ] || [ "$TOKENS" = "-h" ] || [ "$TOKENS" = "--help" ]; then
  sed -n '3,20p' "$0"
  [ -n "$TOKENS" ] && exit 0
  exit 2
fi

command -v jq >/dev/null 2>&1 || { echo "design-check: jq is required" >&2; exit 2; }
[ -f "$TOKENS" ] || { echo "design-check: no such file: $TOKENS" >&2; exit 2; }
jq -e . "$TOKENS" >/dev/null 2>&1 || { echo "design-check: not valid JSON: $TOKENS" >&2; exit 2; }

if [ -n "$FOUNDATION" ]; then
  [ -f "$FOUNDATION" ] || { echo "design-check: no such file: $FOUNDATION" >&2; exit 2; }
  jq -e . "$FOUNDATION" >/dev/null 2>&1 || { echo "design-check: not valid JSON: $FOUNDATION" >&2; exit 2; }
fi

FINDINGS=$(jq -r '
  # ── hex → relative luminance ──────────────────────────────────────────────
  def hexdigit:
    if   . >= 48 and . <= 57  then . - 48      # 0-9
    elif . >= 97 and . <= 102 then . - 87      # a-f
    elif . >= 65 and . <= 70  then . - 55      # A-F
    else null end;

  def hex2num:
    explode | map(hexdigit)
    | if any(. == null) then null else reduce .[] as $d (0; . * 16 + $d) end;

  def normhex:
    if type != "string" then null
    else (. | ltrimstr("#") | ascii_downcase) as $h
      | if   ($h | length) == 6 then $h
        elif ($h | length) == 3 then ($h[0:1]+$h[0:1]+$h[1:2]+$h[1:2]+$h[2:3]+$h[2:3])
        else null end
    end;

  def lin: (. / 255) as $c
    | if $c <= 0.03928 then $c / 12.92 else pow(($c + 0.055) / 1.055; 2.4) end;

  def luminance:
    normhex as $h
    | if $h == null then null
      else ($h[0:2] | hex2num) as $r | ($h[2:4] | hex2num) as $g | ($h[4:6] | hex2num) as $b
        | if ($r == null or $g == null or $b == null) then null
          else 0.2126 * ($r | lin) + 0.7152 * ($g | lin) + 0.0722 * ($b | lin) end
      end;

  def ratio($a; $b):
    ($a | luminance) as $la | ($b | luminance) as $lb
    | if ($la == null or $lb == null) then null
      else (([$la, $lb] | max) + 0.05) / (([$la, $lb] | min) + 0.05) end;

  def round2: (. * 100 | round) / 100;

  # ── one contrast assertion ────────────────────────────────────────────────
  # $tree is a color subtree; $theme labels the finding.
  def pair($tree; $theme; $fgpath; $bgpath; $need):
    ($tree | getpath($fgpath)) as $fg
    | ($tree | getpath($bgpath)) as $bg
    | ($fgpath | join(".")) as $fname
    | ($bgpath | join(".")) as $bname
    | if $fg == null or $bg == null then empty          # absent keys: the key check owns this
      elif ($fg | normhex) == null then "[FAIL] \($theme) \($fname) is not a hex color: \($fg|tostring)"
      elif ($bg | normhex) == null then "[FAIL] \($theme) \($bname) is not a hex color: \($bg|tostring)"
      else ratio($fg; $bg) as $r
        | if $r < $need
          then "[FAIL] \($theme) contrast \($fname) on \($bname) = \($r|round2):1 (need \($need):1)"
          else empty end
      end;

  # ── the whole contrast sweep over one color tree ──────────────────────────
  def surfaces: ["background", "card", "subtle"];
  def fills:    ["500", "600", "700"];

  def contrast_sweep($tree; $theme):
    if $tree == null then empty
    else
      ( surfaces[] as $s
        | (["text", "primary"], ["text", "secondary"]) as $t
        | pair($tree; $theme; $t; ["surface", $s]; 4.5) ),
      # muted is explicitly allowed down to 3:1 and never lower (design-rules.md § Color)
      ( surfaces[] as $s | pair($tree; $theme; ["text", "muted"]; ["surface", $s]; 3) ),
      # inverse text lives on brand fills, not on light surfaces
      ( fills[] as $f | pair($tree; $theme; ["text", "inverse"]; ["brand", $f]; 4.5) ),
      ( ["success", "warning", "danger", "info"][] as $k
        | pair($tree; $theme; ["semantic", $k, "fg"]; ["semantic", $k, "bg"]; 4.5) ),
      ( ["background", "card"][] as $s | pair($tree; $theme; ["border", "focus"]; ["surface", $s]; 3) )
    end;

  # ── required key paths ────────────────────────────────────────────────────
  def brand_steps: ["50","100","200","300","400","500","600","700","800","900"];
  def neutral_steps: ["0","50","100","200","300","400","500","600","700","800","900","1000"];

  def color_paths:
    (brand_steps | map(["brand", .]))
    + [["neutral", "0"], ["neutral", "1000"]]
    + (["success","warning","danger","info"] | map(. as $k | [["semantic",$k,"fg"], ["semantic",$k,"bg"]]) | add)
    + (surfaces | map(["surface", .]))
    + (["primary","secondary","muted","inverse"] | map(["text", .]))
    + (["default","muted","focus"] | map(["border", .]));

  def missing($tree; $label; $paths):
    if $tree == null then "[FAIL] \($label) subtree is missing entirely"
    else $paths[] as $p
      | if ($tree | getpath($p)) == null then "[FAIL] \($label) missing key \($p|join("."))" else empty end
    end;

  # ── spacing / radius ──────────────────────────────────────────────────────
  # Values may be rem, px, or a bare number (px). Everything resolves to px and
  # must land on the 4px grid.
  def topx:
    if type == "number" then .
    elif type == "string" then
      ( . | ascii_downcase | gsub("\\s"; "") ) as $v
      | if   ($v | endswith("rem")) then (($v | rtrimstr("rem") | tonumber?) // null) as $n | (if $n == null then null else $n * 16 end)
        elif ($v | endswith("px"))  then (($v | rtrimstr("px")  | tonumber?) // null)
        else ($v | tonumber?) // null end
    else null end;

  def spacing_findings:
    (.spacing // null) as $sp
    | if $sp == null then "[FAIL] spacing subtree is missing entirely"
      else ( ["0","1","2","3","4","6","8","12","16","24"][] as $k
             | if ($sp | has($k) | not) then "[FAIL] spacing missing key spacing.\($k)" else empty end ),
           ( $sp | to_entries[] as $e
             | ($e.value | topx) as $px
             | if $px == null then "[FAIL] spacing.\($e.key) is not a length: \($e.value|tostring)"
               elif (($px * 1000 | round) % 4000) != 0 then "[FAIL] spacing.\($e.key) = \($px)px is off the 4px grid"
               else empty end )
      end;

  def radius_findings:
    (.radius // null) as $rd
    | if $rd == null then "[FAIL] radius subtree is missing entirely"
      else ( ["none","sm","md","lg","full"][] as $k
             | if ($rd | has($k) | not) then "[FAIL] radius missing key radius.\($k)" else empty end ),
           ( $rd | keys[] as $k
             | if ((["none","sm","md","lg","full"] | index($k)) == null)
               then "[FAIL] radius.\($k) is off the named scale (none|sm|md|lg|full)" else empty end )
      end;

  # ── typography ────────────────────────────────────────────────────────────
  def typography_findings:
    (.typography // null) as $ty
    | if $ty == null then "[FAIL] typography subtree is missing entirely"
      else ( [["family","sans"], ["family","mono"], ["weight","regular"], ["weight","bold"]][] as $p
             | if ($ty | getpath($p)) == null then "[FAIL] typography missing key \($p|join("."))" else empty end ),
           ( ["display","h1","h2","h3","h4","body-lg","body","small","caption"][] as $s
             | ["size","lineHeight","weight"][] as $f
             | if ($ty | getpath(["scale", $s, $f])) == null
               then "[FAIL] typography missing key scale.\($s).\($f)" else empty end ),
           ( ($ty.weight // {} | keys | length) as $w
             | if $w > 3 then "[FAIL] \($w) font weights loaded (budget 3)" else empty end ),
           ( ($ty.family // {} | to_entries | map(select(.key != "mono")) | length) as $f
             | if $f > 2 then "[FAIL] \($f) non-mono font families (budget 1 sans + 1 mono)" else empty end )
      end;

  # ── budgets ───────────────────────────────────────────────────────────────
  def brand_budget:
    (.color.brand // null) as $b
    | if $b == null then empty
      else ($b | keys | map(select(. | test("^[0-9]+$"))) | length) as $steps
        | if $steps > 0 and $steps < 9 then "[FAIL] brand scale has \($steps) numeric steps (need the full 50-900)" else empty end
      end;

  # ── run everything ────────────────────────────────────────────────────────
  [ missing(.color; "color"; color_paths),
    missing(.darkMode.color; "darkMode.color"; color_paths),
    contrast_sweep(.color; "light"),
    contrast_sweep(.darkMode.color; "dark"),
    typography_findings,
    spacing_findings,
    radius_findings,
    brand_budget
  ] | .[]
' "$TOKENS" 2>&1)

JQ_RC=$?
if [ "$JQ_RC" -ne 0 ]; then
  echo "design-check: token evaluation failed" >&2
  printf '%s\n' "$FINDINGS" >&2
  exit 2
fi

# ── foundation.json, when given ─────────────────────────────────────────────
if [ -n "$FOUNDATION" ]; then
  FOUND=$(jq -r '
    [ (if has("foundation_version") | not then "[FAIL] foundation.json missing foundation_version" else empty end),
      (if (.primitives // [] | length) == 0 then "[FAIL] foundation.json declares no primitives" else empty end),
      ( .primitives // [] | to_entries[] as $e
        | ["name","variants","states"][] as $k
        | if ($e.value | has($k) | not)
          then "[FAIL] foundation primitive #\($e.key) missing \($k)" else empty end ),
      (if (.shell.regions // [] | length) == 0 then "[FAIL] foundation.json shell declares no regions" else empty end)
    ] | .[]
  ' "$FOUNDATION" 2>/dev/null)
  if [ -n "$FOUND" ]; then
    FINDINGS=$(printf '%s\n%s' "$FINDINGS" "$FOUND" | sed '/^$/d')
  fi
fi

FINDINGS=$(printf '%s' "$FINDINGS" | sed '/^$/d')

if [ -z "$FINDINGS" ]; then
  echo "design-check: clean — contrast, spacing, radius, keys, budgets"
  exit 0
fi

printf '%s\n' "$FINDINGS"
printf 'design-check: %d findings\n' "$(printf '%s\n' "$FINDINGS" | wc -l | tr -d ' ')"
exit 1
