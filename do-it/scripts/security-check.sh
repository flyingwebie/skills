#!/usr/bin/env bash
# do-it/scripts/security-check.sh — deterministic security scan of a diff.
#
# Zero LLM tokens. Runs inside the build subagent before each task's commit,
# and again over the whole feature diff at the feature-end review.
#
# Usage:
#   security-check.sh                  scan staged changes (pre-commit); falls
#                                      back to the working tree if nothing staged
#   security-check.sh --worktree       scan unstaged working-tree changes
#   security-check.sh --range A..B     scan a commit range (the feature diff)
#   security-check.sh --strict         WARN findings block too
#
# Severity model:
#   BLOCK — committed credentials / key material. Near-zero false positives.
#           Exit 1. The task is NOT done until this is clean.
#   WARN  — dangerous sink or weakened control. Reported, does not block; the
#           feature-end review reads these and judges them in context.
#
# Suppress a single line by putting `do-it:allow-secret` in a comment on it.
#
# Exit: 0 = clean (or WARN-only without --strict), 1 = blocking finding,
#       2 = usage error.

set -u

MODE=staged
RANGE=""
STRICT=0

while [ $# -gt 0 ]; do
  case "$1" in
    --staged)   MODE=staged;   shift ;;
    --worktree) MODE=worktree; shift ;;
    --range)    MODE=range; RANGE="${2:-}"; [ -n "$RANGE" ] || { echo "security-check: --range needs a rev range" >&2; exit 2; }; shift 2 ;;
    --strict)   STRICT=1; shift ;;
    -h|--help)  sed -n '3,26p' "$0"; exit 0 ;;
    *)          echo "security-check: unknown argument '$1'" >&2; exit 2 ;;
  esac
done

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "security-check: not a git repository — skipped (0 findings)"
  exit 0
fi

# ── untracked files ─────────────────────────────────────────────────────────
# `git diff` only ever reports TRACKED changes. Build subagents run this scan
# BEFORE committing, so on any task that creates new files the diff is empty and
# the scan silently passes on zero bytes. The worst case is the `ui-shell`
# scaffold task, which generates an entire application — every file of it
# untracked — and then commits it. Without this, that commit is never scanned.
#
# --exclude-standard honours .gitignore/.git/info/exclude, so node_modules,
# build output and ignored .env files stay out. Binaries and oversized files are
# skipped; anything skipped is reported, never silently dropped.
UNTRACKED_MAX_BYTES=${SECURITY_CHECK_MAX_FILE_BYTES:-524288}
UNTRACKED_MAX_FILES=${SECURITY_CHECK_MAX_FILES:-2000}
UNTRACKED_SKIPPED=0

untracked_list() {
  git ls-files --others --exclude-standard 2>/dev/null | head -n "$UNTRACKED_MAX_FILES"
}

untracked_diff() {
  local f size
  untracked_list | while IFS= read -r f; do
    [ -f "$f" ] || continue
    # grep -I succeeds only on text files — the binary filter.
    LC_ALL=C grep -qI . -- "$f" 2>/dev/null || continue
    size=$(wc -c < "$f" 2>/dev/null || echo 0)
    [ "$size" -le "$UNTRACKED_MAX_BYTES" ] || continue
    # Exits 1 when files differ (always, vs /dev/null) — that is not an error.
    git diff --no-index --unified=0 --no-color -- /dev/null "$f" 2>/dev/null || true
  done
}

add_untracked() {
  local u_names u_diff
  u_names=$(untracked_list)
  [ -n "$u_names" ] || return 0
  u_diff=$(untracked_diff)
  NAMES=$(printf '%s\n%s' "$NAMES" "$u_names" | sed '/^$/d')
  DIFF=$(printf '%s\n%s' "$DIFF" "$u_diff" | sed '/^$/d')
  UNTRACKED_SKIPPED=$(printf '%s\n' "$u_names" | wc -l | tr -d ' ')
  SCOPE="$SCOPE + $UNTRACKED_SKIPPED untracked"
}

case "$MODE" in
  staged)
    DIFF=$(git diff --cached -U0 --no-color --diff-filter=ACMR 2>/dev/null)
    NAMES=$(git diff --cached --name-only --diff-filter=ACMR 2>/dev/null)
    if [ -z "$DIFF" ]; then
      DIFF=$(git diff -U0 --no-color --diff-filter=ACMR 2>/dev/null)
      NAMES=$(git diff --name-only --diff-filter=ACMR 2>/dev/null)
      SCOPE="working tree (nothing staged)"
      add_untracked
    else
      SCOPE="staged changes"
    fi
    ;;
  worktree)
    DIFF=$(git diff -U0 --no-color --diff-filter=ACMR 2>/dev/null)
    NAMES=$(git diff --name-only --diff-filter=ACMR 2>/dev/null)
    SCOPE="working tree"
    add_untracked
    ;;
  range)
    DIFF=$(git diff -U0 --no-color --diff-filter=ACMR "$RANGE" 2>/dev/null)
    NAMES=$(git diff --name-only --diff-filter=ACMR "$RANGE" 2>/dev/null)
    SCOPE="range $RANGE"
    ;;
esac

BLOCKS=0
WARNS=0

# ── File-level checks: key material that should never be tracked ────────────
while IFS= read -r f; do
  [ -n "$f" ] || continue
  case "$f" in
    *.env.example|*.env.sample|*.env.template|*.env.dist) continue ;;
  esac
  if printf '%s' "$f" | grep -qE '(^|/)\.env(\.[A-Za-z0-9_-]+)?$'; then
    echo "$f:0: [BLOCK] ENV_FILE_TRACKED — .env files hold secrets; add to .gitignore and use a secret store"
    BLOCKS=$((BLOCKS + 1))
  fi
  if printf '%s' "$f" | grep -qE '\.(pem|p12|pfx|jks|keystore|key)$|(^|/)id_(rsa|dsa|ecdsa|ed25519)$|(^|/)\.npmrc$|(^|/)\.pypirc$'; then
    echo "$f:0: [BLOCK] KEY_MATERIAL_TRACKED — credential/key file added to the repo"
    BLOCKS=$((BLOCKS + 1))
  fi
done <<EOF
$NAMES
EOF

# ── Line-level checks over added lines only ─────────────────────────────────
CONTENT_OUT=$(printf '%s\n' "$DIFF" | awk '
function rule(sev, name, re) { n++; SEV[n] = sev; NAME[n] = name; RE[n] = re }

BEGIN {
  n = 0

  # Anything that looks like a real credential in the value position, but is
  # obviously a reference or a placeholder, is not a finding.
  PLACEHOLDER = "process\\.env|os\\.environ|os\\.getenv|import\\.meta\\.env|System\\.getenv|ENV\\[|\\$\\{|\\{\\{|<[A-Za-z_]|xxx|XXX|placeholder|PLACEHOLDER|example|EXAMPLE|changeme|CHANGEME|your[-_]|dummy|DUMMY|sample|redacted|REDACTED|\\*\\*\\*|secretRef|SecretsManager|keyring|vault"

  # ── BLOCK: credentials committed to the repo ─────────────────────────────
  rule("BLOCK", "PRIVATE_KEY",      "-----BEGIN [A-Z ]*PRIVATE KEY-----")
  rule("BLOCK", "AWS_ACCESS_KEY",   "(AKIA|ASIA|ABIA|ACCA|A3T[A-Z0-9])[A-Z0-9]{16}")
  rule("BLOCK", "GITHUB_TOKEN",     "gh[pousr]_[A-Za-z0-9]{30,}")
  rule("BLOCK", "SLACK_TOKEN",      "xox[baprs]-[A-Za-z0-9]{8,}")
  rule("BLOCK", "STRIPE_KEY",       "sk_(live|test)_[A-Za-z0-9]{16,}")
  rule("BLOCK", "GOOGLE_API_KEY",   "AIza[A-Za-z0-9_-]{30,}")
  rule("BLOCK", "ANTHROPIC_KEY",    "sk-ant-[A-Za-z0-9_-]{20,}")
  rule("BLOCK", "OPENAI_KEY",       "sk-(proj-)?[A-Za-z0-9]{32,}")
  rule("BLOCK", "SENDGRID_KEY",     "SG\\.[A-Za-z0-9_-]{16,}\\.[A-Za-z0-9_-]{16,}")
  rule("BLOCK", "JWT_LITERAL",      "eyJ[A-Za-z0-9_-]{10,}\\.eyJ[A-Za-z0-9_-]{10,}\\.")
  rule("BLOCK", "BASIC_AUTH_URL",   "[a-z][a-z0-9+.-]*://[^/:@ ]+:[^/@ ]{6,}@")
  rule("BLOCK", "HARDCODED_SECRET", "(password|passwd|pwd|secret|api_?key|apikey|access_?token|auth_?token|client_?secret|private_?key)[\"'\''`]?[ \\t]*[:=][ \\t]*[\"'\''`][^\"'\''`]{8,}[\"'\''`]")

  # ── WARN: dangerous sinks and weakened controls ──────────────────────────
  rule("WARN", "EVAL",           "(^|[^A-Za-z0-9_.])eval[ \\t]*\\(")
  rule("WARN", "SHELL_EXEC",     "child_process\\.(exec|execSync)[ \\t]*\\(|os\\.system[ \\t]*\\(|shell[ \\t]*=[ \\t]*True|subprocess\\.(call|run|Popen)[^)]*shell")
  rule("WARN", "SQL_STRING_BUILD", "(SELECT|INSERT INTO|UPDATE|DELETE FROM|DROP TABLE)[ \\t].*(\\$\\{|%s|%d|\\+[ \\t]*[A-Za-z_]|f\"|f'\''|\\|\\|)")
  rule("WARN", "XSS_SINK",       "dangerouslySetInnerHTML|\\.innerHTML[ \\t]*=|\\bv-html\\b|document\\.write[ \\t]*\\(")
  rule("WARN", "TLS_DISABLED",   "rejectUnauthorized[ \\t]*:[ \\t]*false|verify[ \\t]*=[ \\t]*False|NODE_TLS_REJECT_UNAUTHORIZED|InsecureSkipVerify[ \\t]*:[ \\t]*true")
  rule("WARN", "WEAK_HASH",      "(^|[^A-Za-z0-9_])(md5|sha1)[ \\t]*\\(|createHash\\([\"'\''`](md5|sha1)")
  rule("WARN", "UNSAFE_DESERIALIZE", "pickle\\.loads|yaml\\.load[ \\t]*\\(|unserialize[ \\t]*\\(|Marshal\\.load")
  rule("WARN", "CORS_WILDCARD", "Access-Control-Allow-Origin[^,;]*\\*|origin[ \\t]*:[ \\t]*[\"'\''`]\\*")
  rule("WARN", "AUTHZ_SUPPRESSED", "nosec|bandit[ \\t]*:[ \\t]*skip|eslint-disable[A-Za-z-]*[ \\t]+security|@ts-(ignore|nocheck)")
  rule("WARN", "RANDOM_FOR_SECRET", "Math\\.random[ \\t]*\\(\\)[^;]*(token|secret|key|password|nonce|salt)")
}

function report(sev, name, file, lno, s,   snip) {
  snip = s
  sub(/^[ \t]+/, "", snip)
  if (length(snip) > 80) snip = substr(snip, 1, 80) "…"
  printf "%s:%d: [%s] %s — %s\n", (file == "" ? "?" : file), lno, sev, name, snip
  if (sev == "BLOCK") b++; else w++
}

function check(file, lno, s,   i) {
  if (s ~ /do-it:allow-secret/) return
  for (i = 1; i <= n; i++) {
    if (s ~ RE[i]) {
      if (NAME[i] == "HARDCODED_SECRET" && s ~ PLACEHOLDER) continue
      if (NAME[i] == "BASIC_AUTH_URL"   && s ~ PLACEHOLDER) continue
      report(SEV[i], NAME[i], file, lno, s)
    }
  }
}

/^\+\+\+ / { f = substr($0, 5); sub(/^b\//, "", f); if (f == "/dev/null") f = ""; next }
/^--- /    { next }
/^@@/      { if (match($0, /\+[0-9]+/)) ln = substr($0, RSTART + 1, RLENGTH - 1) + 0; next }
/^\+/      { if (f != "") check(f, ln, substr($0, 2)); ln++; next }
{ next }

END { printf "___COUNTS %d %d\n", b + 0, w + 0 }
')

printf '%s\n' "$CONTENT_OUT" | grep -v '^___COUNTS' | grep -v '^$'
COUNTS=$(printf '%s\n' "$CONTENT_OUT" | grep '^___COUNTS' | tail -1)
BLOCKS=$((BLOCKS + $(printf '%s' "$COUNTS" | awk '{print $2+0}')))
WARNS=$((WARNS + $(printf '%s' "$COUNTS" | awk '{print $3+0}')))

echo "security-check: $SCOPE — ${BLOCKS} blocking, ${WARNS} warning(s)"

if [ "$BLOCKS" -gt 0 ]; then
  echo "security-check: FAILED — remove the credential, rotate it, and re-run. Do not commit."
  exit 1
fi
if [ "$STRICT" -eq 1 ] && [ "$WARNS" -gt 0 ]; then
  echo "security-check: FAILED (--strict) — resolve or justify each warning."
  exit 1
fi
exit 0
