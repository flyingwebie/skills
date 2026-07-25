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
PAGES=$(find "$DOCS" -name '*.md' \
  ! -name 'index.md' ! -name 'log.md' ! -name 'README.md' 2>/dev/null | sort)

# 1. Orphans: page file exists but index.md never mentions its relative path.
for p in $PAGES; do
  rel="${p#"$DOCS"/}"
  if ! grep -qF "$rel" "$INDEX"; then
    echo "[ORPHAN] docs/$rel: not linked from index.md"
    FINDINGS=$((FINDINGS + 1))
  fi
done

# 2. Index gaps: index links a .md whose file doesn't exist.
while IFS= read -r rel; do
  [[ -z "$rel" ]] && continue
  case "$rel" in http*|/*) continue ;; esac
  if [[ ! -f "$DOCS/$rel" ]]; then
    echo "[GAP] index.md links docs/$rel but the file is missing"
    FINDINGS=$((FINDINGS + 1))
  fi
done < <(grep -o '](\([^)]*\.md\))' "$INDEX" 2>/dev/null | sed 's/](\(.*\))/\1/')

# 3. Unstamped pages: no last_verified frontmatter.
for p in $PAGES; do
  rel="${p#"$DOCS"/}"
  if ! head -8 "$p" | grep -q '^last_verified:'; then
    echo "[UNSTAMPED] docs/$rel: no last_verified frontmatter stamp"
    FINDINGS=$((FINDINGS + 1))
  fi
done

if [[ $FINDINGS -eq 0 ]]; then
  echo "wiki-check: clean ($(echo "$PAGES" | grep -c . || true) pages)"
else
  echo "wiki-check: $FINDINGS finding(s)"
fi
exit 0
