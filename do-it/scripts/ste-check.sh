#!/usr/bin/env bash
# do-it/scripts/ste-check.sh — the voice gate.
#
# references/voice.md sets ASD-STE100 Simplified Technical English as the house
# voice, and Do-it's own rule is that a check a model must remember is a check
# that drifts. This script is the check. It reads the word list out of
# references/ste-words.md and reports four classes of finding.
#
# Usage:
#   ste-check.sh [--words FILE] [--max-words N] [--no-passive] [--quiet] PATH...
#
# Exit: 0 = clean, 1 = findings (one line each on stdout), 2 = usage/environment.
#
# Classes
#   word      a word ste-words.md replaces
#   length    a sentence over --max-words (default 20)
#   passive   a passive verb where an actor belongs
#   gerund    an -ing form used as a verb at the start of a sentence
#
# What it does not read
#   a fenced code block, an inline code span, a URL, a markdown link target, the
#   YAML frontmatter, a table delimiter row, a middot list (ASD-STE100 asks for a
#   list where prose gets long), a `**Label:** value` field line that does not end
#   in a full stop, and anything between an `<!-- ste:off -->` marker and the next
#   `<!-- ste:on -->` marker.
#
# A RECORD line (references/voice.md § Two classes) is data, not English. Wrap
# one in a fenced block or an ste:off region so this script leaves it alone.

set -uo pipefail

SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
WORDS="$SELF_DIR/../references/ste-words.md"
MAX_WORDS=20
QUIET=0
PASSIVE=1

while [ $# -gt 0 ]; do
  case "$1" in
    --words)      WORDS="${2:-}"; shift 2 ;;
    --max-words)  MAX_WORDS="${2:-20}"; shift 2 ;;
    --no-passive) PASSIVE=0; shift ;;
    --quiet)      QUIET=1; shift ;;
    -h|--help)    sed -n '3,26p' "$0"; exit 0 ;;
    --)           shift; break ;;
    -*)           echo "ste-check: unknown argument '$1'" >&2; exit 2 ;;
    *)            break ;;
  esac
done

[ $# -gt 0 ] || { echo "ste-check: no paths given" >&2; exit 2; }
[ -f "$WORDS" ] || { echo "ste-check: no word list: $WORDS" >&2; exit 2; }

case "$MAX_WORDS" in
  ''|*[!0-9]*) echo "ste-check: --max-words needs an integer" >&2; exit 2 ;;
esac

FINDINGS=0
CHECKED=0

for path in "$@"; do
  if [ ! -f "$path" ]; then
    echo "ste-check: no such file: $path" >&2
    exit 2
  fi
  CHECKED=$((CHECKED + 1))

  OUT=$(awk -v words_file="$WORDS" -v max_words="$MAX_WORDS" -v do_passive="$PASSIVE" -v path="$path" '
  function clean(s,   t) {
    t = tolower(s)
    gsub(/`[^`]*`/, " ", t)                      # inline code
    gsub(/https?:\/\/[^ )>]+/, " ", t)           # url
    gsub(/\]\([^)]*\)/, "] ", t)                 # link target
    gsub(/<[^>]*>/, " ", t)                      # html / promise tags
    gsub(/[^a-z0-9_'"'"'\-]+/, " ", t)           # keep word, digit, _, -, apostrophe
    gsub(/  +/, " ", t)
    return " " t " "
  }
  function nwords(s,   n, a) { n = split(s, a, " "); return n }
  function add(w, good) { nw++; BADW[nw] = w; GOODW[nw] = good }

  BEGIN {
    # ── word list ───────────────────────────────────────────────────────────
    inw = 0; nw = 0
    while ((getline line < words_file) > 0) {
      if (line ~ /ste-words:begin/) { inw = 1; continue }
      if (line ~ /ste-words:end/)   { inw = 0; continue }
      if (!inw) continue
      if (line !~ /^\|/) continue
      if (line ~ /^\| *-+ *\|/) continue
      n = split(line, c, "|")
      if (n < 3) continue
      bad = c[2]; good = c[3]
      gsub(/^ +| +$/, "", bad); gsub(/^ +| +$/, "", good)
      if (bad == "" || bad == "Do not write") continue
      bad = tolower(bad)
      nw++; BADW[nw] = bad; GOODW[nw] = good
      if (bad ~ / /) continue                    # a phrase has no inflections
      stem = bad
      if (bad ~ /e$/) {
        add(substr(bad, 1, length(bad) - 1) "ing", good)
        add(bad "s", good); add(bad "d", good); add(bad "ly", good)
      } else if (bad ~ /y$/) {
        stem = substr(bad, 1, length(bad) - 1)
        add(stem "ies", good); add(stem "ied", good); add(bad "ing", good)
      } else {
        add(bad "s", good); add(bad "ed", good); add(bad "ing", good); add(bad "ly", good)
      }
    }
    close(words_file)

    # ── participles that make a real passive, not a predicate adjective ─────
    split("added applied archived built called checked chosen committed computed created deleted " \
          "dispatched done executed found generated given handled held kept made merged parsed " \
          "passed placed produced put read removed replaced resolved returned run scanned selected " \
          "sent set shown skipped taken told updated used written", P, " ")
    for (i in P) PART[P[i]] = 1

    split("adding applying archiving building calling checking committing creating deleting " \
          "dispatching doing executing finding generating getting giving handling keeping making " \
          "merging parsing passing putting reading removing replacing resolving returning running " \
          "scanning selecting sending setting showing skipping taking updating using writing", G, " ")
    for (i in G) GER[G[i]] = 1

    fence = 0; fence_char = ""; fence_len = 0; fm = 0; off = 0; lineno = 0
    buf = ""; bufline = 0
  }

  # ── report ────────────────────────────────────────────────────────────────
  function report(ln, class, detail) {
    printf "%s:%d  %-8s %s\n", path, ln, class, detail
    found++
  }

  # a word sits on one line, so check it per line and keep the line number exact
  function check_words(text, ln,   t, i) {
    if (text ~ /^[ \t]*$/) return
    t = clean(text)
    if (t ~ /^ *$/) return
    for (i = 1; i <= nw; i++)
      if (index(t, " " BADW[i] " ") > 0)
        report(ln, "word", "\"" BADW[i] "\" -> \"" GOODW[i] "\"")
  }

  # a sentence can wrap over lines, so check it per unit and report the unit line
  function check_unit(text, ln,   t, i, s, ns, sent, w, j, a, k) {
    if (text ~ /^[ \t]*$/) return
    t = clean(text)
    if (t ~ /^ *$/) return
    if (text ~ /·/) return                       # a list, not a sentence
    ns = split(text, sent, /[.!?][")*_`]* +/)
    for (j = 1; j <= ns; j++) {
      s = clean(sent[j])
      if (s ~ /^ *$/) continue
      w = nwords(s)
      if (w > max_words)
        report(ln, "length", w " words (max " max_words ")")

      if (do_passive) {
        k = split(s, a, " ")
        for (i = 1; i < k; i++) {
          if (a[i] ~ /^(is|are|was|were|be|been|being)$/ && (a[i+1] in PART))
            report(ln, "passive", "\"" a[i] " " a[i+1] "\" -> name the actor")
        }
        if (k >= 1 && (a[1] in GER))
          report(ln, "gerund", "\"" a[1] "\" -> use the imperative")
      }
    }
  }

  function flush() {
    if (buf != "") check_unit(buf, bufline)
    buf = ""; bufline = 0
  }

  { lineno++ }

  # frontmatter
  lineno == 1 && /^---[ \t]*$/ { fm = 1; next }
  fm == 1 { if ($0 ~ /^---[ \t]*$/) fm = 0; next }

  # ste:off region
  /<!-- *ste:off *-->/ { flush(); off = 1; next }
  /<!-- *ste:on *-->/  { off = 0; next }
  off == 1 { next }

  # fenced code — a fence closes only on the SAME character, at the same length or
  # longer, with no info string. A ``` inside a ~~~markdown block is content.
  /^[ \t]*(```+|~~~+)/ {
    m = $0
    sub(/^[ \t]*/, "", m)
    fc = substr(m, 1, 1)
    flen = 0
    while (substr(m, flen + 1, 1) == fc) flen++
    rest = substr(m, flen + 1)
    if (fence == 0) {
      flush(); fence = 1; fence_char = fc; fence_len = flen; next
    }
    gsub(/[ \t]/, "", rest)
    if (fc == fence_char && flen >= fence_len && rest == "") { fence = 0 }
    next
  }
  fence == 1 { next }

  # blank line ends a unit
  /^[ \t]*$/ { flush(); next }

  # heading: words only, no length or voice check
  /^[ \t]*#/ {
    flush()
    h = $0; sub(/^[ \t]*#+[ \t]*/, "", h)
    check_words(h, lineno)
    next
  }

  # table delimiter row
  /^[ \t]*\|[ \t:|-]*\|[ \t]*$/ { flush(); next }

  # table row: each cell is its own unit
  /^[ \t]*\|/ {
    flush()
    n = split($0, cell, "|")
    for (i = 2; i < n; i++) { check_words(cell[i], lineno); check_unit(cell[i], lineno) }
    next
  }

  # a `**Label:** value` field line is a field, not a sentence — its own unit
  /^[ \t]*\*\*[^*]+:\*\*/ && !/[.!?]([")*_`]*)?$/ {
    flush()
    check_words($0, lineno)
    next
  }

  # bullet or numbered item starts a new unit
  /^[ \t]*([-*+]|[0-9]+\.)[ \t]+/ {
    flush()
    bufline = lineno
    buf = $0
    check_words($0, lineno)
    next
  }

  # blockquote marker is not prose
  { line = $0; sub(/^[ \t]*>[ \t]?/, "", line)
    check_words(line, lineno)
    if (buf == "") { bufline = lineno; buf = line } else { buf = buf " " line }
  }

  END { flush(); exit 0 }
  ' "$path") || { echo "ste-check: awk failed on $path" >&2; exit 2; }

  if [ -n "$OUT" ]; then
    [ "$QUIET" -eq 1 ] || printf '%s\n' "$OUT"
    N=$(printf '%s\n' "$OUT" | wc -l | tr -d ' ')
    FINDINGS=$((FINDINGS + N))
  fi
done

if [ "$FINDINGS" -eq 0 ]; then
  [ "$QUIET" -eq 1 ] || printf 'ste-check: clean — %d file(s)\n' "$CHECKED"
  exit 0
fi

printf 'ste-check: %d findings in %d file(s)\n' "$FINDINGS" "$CHECKED"
exit 1
