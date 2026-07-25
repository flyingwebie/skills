#!/bin/bash
# Do-it — deterministic LLM Wiki checks. Informational: always exits 0.
# Reports: orphan pages (file exists, not in index.md), index gaps (indexed,
# file missing), and pages without a last_verified freshness stamp.
# The judgment checks (contradictions, staleness, cross-refs) belong to the
# wiki-lint subagent brief — this script only does what grep can prove.
#
# Usage: wiki-check.sh [project-root]

set -uo pipefail

ROOT="${1:-.}"
DOCS="$ROOT/docs"
INDEX="$DOCS/index.md"
FINDINGS=0

if [[ ! -d "$DOCS" ]]; then
  echo "wiki-check: no docs/ directory — nothing to check"
  exit 0
fi
if [[ ! -f "$INDEX" ]]; then
  echo "[GAP] docs/index.md missing — the wiki has no entry point"
  exit 0
fi

# Pages = every .md under docs/ except index/log and README placeholders.
# NUL-delimited + `while read` so paths containing spaces stay intact.
PAGE_COUNT=0
while IFS= read -r -d '' p; do
  PAGE_COUNT=$((PAGE_COUNT + 1))
  rel="${p#"$DOCS"/}"

  # 1. Orphan: page file exists but index.md never mentions its relative path.
  if ! grep -qF "$rel" "$INDEX"; then
    echo "[ORPHAN] docs/$rel: not linked from index.md"
    FINDINGS=$((FINDINGS + 1))
  fi

  # 2. Unstamped: no last_verified frontmatter.
  if ! head -8 "$p" | grep -q '^last_verified:'; then
    echo "[UNSTAMPED] docs/$rel: no last_verified frontmatter stamp"
    FINDINGS=$((FINDINGS + 1))
  fi
done < <(find "$DOCS" -name '*.md' \
  ! -name 'index.md' ! -name 'log.md' ! -name 'README.md' -print0 2>/dev/null | LC_ALL=C sort -z)

# 3. Index gaps: index links a .md whose file doesn't exist.
# Anchors (`page.md#section`) are stripped before the existence check.
while IFS= read -r rel; do
  [[ -z "$rel" ]] && continue
  case "$rel" in http*|/*) continue ;; esac
  rel="${rel%%#*}"
  [[ -z "$rel" ]] && continue
  if [[ ! -f "$DOCS/$rel" ]]; then
    echo "[GAP] index.md links docs/$rel but the file is missing"
    FINDINGS=$((FINDINGS + 1))
  fi
done < <(grep -o '](\([^)]*\.md\(#[^)]*\)\?\))' "$INDEX" 2>/dev/null | sed 's/](\(.*\))/\1/')

if [[ $FINDINGS -eq 0 ]]; then
  echo "wiki-check: clean ($PAGE_COUNT pages)"
else
  echo "wiki-check: $FINDINGS finding(s)"
fi
exit 0
