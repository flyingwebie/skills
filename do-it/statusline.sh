#!/usr/bin/env bash
# Do-it status line — context, time, and live autonomous-loop state.
# Auto-installs via the plugin's .claude-plugin/settings.json (statusLine).
#
# Lines rendered:
#   1 (identity)  ◆ {project} ▸ {current change} ▸ {done}/{total}   🌿 {branch}{±dirty}  👁 {preview}
#                 👁 = the warm preview from .do-it/preview.json (v0.11): host:port or
#                 device when its pid is alive, 'down' when the file is stale.
#   2 (vitals)    [{model}] {ctx-bar} {ctx%} · 🕐{clock} · ⏱{session} · 💰${cost}[ · 5h {rl}%]
#   3 (LOOP)      🔄 LOOP|RALPH {●liveness} iter {N}/{MAX} {bar} · {activity} · ⏳{loop elapsed} · auto:{level}
#                 LOOP  = /do-it:loop  (state: .do-it/loop-state)
#                 RALPH = /do-it:ralph (state: .claude/do-it-ralph.local.md)
# Outside a Do-it project only lines 1–2 (compact) are shown; line 3 only while a loop is active.
#
# LIVENESS — the important bit for autonomous runs:
#   A loop state file persisting on disk does NOT prove
#   Claude is still working. So line 3's dot is driven by the transcript file's mtime, which keeps
#   updating while Claude generates and FREEZES the instant it stops:
#     ● green  "active"  — transcript touched < 45s ago  → Claude is working the loop right now
#     ● yellow "quiet Nm" — 45s–3m                        → between steps or on a long task
#     ● red    "idle Nm — may be stopped" — ≥ 3m          → loop likely halted; check it
#   settings.json sets refreshInterval so this dot keeps aging even when the session is idle.
#
# Performance: expensive bits (git, change-counting) cached 3s per session_id; cheap stdin/file
# reads recomputed every call so the clock and liveness stay live.

set -u

input=$(cat)

# ---- jq-less fallback ----
if ! command -v jq >/dev/null 2>&1; then
  cwd=$(printf '%s' "$input" | grep -o '"current_dir":"[^"]*"' | head -1 | sed 's/.*"current_dir":"//;s/"$//')
  printf '◆ %s\n' "${cwd##*/}"
  exit 0
fi

# ---- cheap fields from stdin (fresh every call) ----
MODEL=$(printf '%s' "$input"   | jq -r '.model.display_name // "Claude"')
CWD=$(printf '%s' "$input"     | jq -r '.workspace.current_dir // .cwd // "."')
PROJ_DIR=$(printf '%s' "$input"| jq -r '.workspace.project_dir // .workspace.current_dir // .cwd // "."')
PCT=$(printf '%s' "$input"     | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)
SESSION_ID=$(printf '%s' "$input" | jq -r '.session_id // "nosession"')
DURATION_MS=$(printf '%s' "$input" | jq -r '.cost.total_duration_ms // 0')
COST=$(printf '%s' "$input"    | jq -r '.cost.total_cost_usd // 0')
RL5=$(printf '%s' "$input"     | jq -r '.rate_limits.five_hour.used_percentage // empty')
TRANSCRIPT=$(printf '%s' "$input" | jq -r '.transcript_path // empty')
[[ "$PCT" =~ ^[0-9]+$ ]] || PCT=0

# ---- colors ----
RESET=$'\033[0m'; DIM=$'\033[2m'; BOLD=$'\033[1m'
GREEN=$'\033[32m'; YELLOW=$'\033[33m'; RED=$'\033[31m'; CYAN=$'\033[36m'; MAGENTA=$'\033[35m'; BLUE=$'\033[34m'

# ---- helpers ----
file_age() { # seconds since mtime of $1, or 999999 if absent/unreadable
  local f="${1:-}" m
  [[ -n "$f" && -f "$f" ]] || { echo 999999; return; }
  # GNU stat (-c %Y) first; BSD/macOS stat (-f %m) as fallback. Take last line +
  # validate, since a wrong-platform stat can leak multi-line text to stdout.
  m=$(stat -c %Y "$f" 2>/dev/null || stat -f %m "$f" 2>/dev/null)
  m=${m##*$'\n'}
  [[ "$m" =~ ^[0-9]+$ ]] || { echo 999999; return; }
  echo $(( $(date +%s) - m ))
}
fmt_dur() { # humanize seconds → 1h2m / 5m / 12s
  local s=$1
  if   (( s >= 3600 )); then printf '%dh%dm' $((s/3600)) $(((s%3600)/60))
  elif (( s >= 60   )); then printf '%dm'     $((s/60))
  else                       printf '%ds'     "$s"; fi
}
ctx_bar() { # 10-cell colored bar for $1 percent
  local pct=$1 w=10 fill empty color
  (( fill = pct * w / 100 )); (( fill > w )) && fill=w; (( empty = w - fill ))
  if   (( pct >= 90 )); then color=$RED
  elif (( pct >= 70 )); then color=$YELLOW
  else                       color=$GREEN; fi
  local f="" e=""
  (( fill  > 0 )) && { printf -v f  "%${fill}s"  ""; f=${f// /█}; }
  (( empty > 0 )) && { printf -v e  "%${empty}s" ""; e=${e// /░}; }
  printf '%b' "${color}${f}${DIM}${e}${RESET}"
}

# ---- locate .do-it/ and the loop state file (walk up; handles worktrees/monorepos) ----
# Two drivers write state: /do-it:ralph → .claude/do-it-ralph.local.md (YAML
# frontmatter), /do-it:loop → .do-it/loop-state (KEY=VALUE). Either lights line 3.
DOIT=""; LOOP=""; ROOT=""; LOOP_KIND=""
DIR="$PROJ_DIR"
for _ in 1 2 3 4 5 6 7 8; do
  [[ -z "$DOIT"  && -d "$DIR/.do-it" ]] && { DOIT="$DIR/.do-it"; ROOT="$DIR"; }
  [[ -z "$LOOP"  && -f "$DIR/.claude/do-it-ralph.local.md" ]] && { LOOP="$DIR/.claude/do-it-ralph.local.md"; LOOP_KIND="RALPH"; }
  [[ -n "$DOIT" && -n "$LOOP" ]] && break
  [[ "$DIR" == "/" || -z "$DIR" ]] && break
  DIR=$(dirname "$DIR")
done
[[ -z "$ROOT" ]] && ROOT="$PROJ_DIR"
[[ -z "$LOOP" && -n "$DOIT" && -f "$DOIT/loop-state" ]] && { LOOP="$DOIT/loop-state"; LOOP_KIND="LOOP"; }

# ---- cached expensive bits (git + change counts), 3s per session ----
CACHE="/tmp/do-it-statusline-${SESSION_ID}"
need_refresh=1
if [[ -f "$CACHE" ]]; then
  (( $(file_age "$CACHE") < 3 )) && need_refresh=0
fi
if (( need_refresh )); then
  c_branch=""; c_dirty=""; c_proj=""; c_done=0; c_total=0; c_change="—"
  if git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    c_branch=$(git -C "$ROOT" branch --show-current 2>/dev/null)
    n=$(git -C "$ROOT" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
    (( n > 0 )) && c_dirty="±${n}"
  fi
  if [[ -n "$DOIT" ]]; then
    c_proj=$(jq -r '.project_name // empty' "$DOIT/specs/_meta.json" 2>/dev/null)
    [[ -z "$c_proj" ]] && c_proj=$(basename "$ROOT")
    if [[ -d "$DOIT/changes" ]]; then
      pend=$(find "$DOIT/changes" -mindepth 1 -maxdepth 1 -type d ! -name archive 2>/dev/null | wc -l | tr -d ' ')
      arch=$(find "$DOIT/changes/archive" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')
      c_done=$arch; c_total=$(( pend + arch ))
      c_change=$(find "$DOIT/changes" -mindepth 1 -maxdepth 1 -type d ! -name archive 2>/dev/null | sort | head -1 | xargs -n1 basename 2>/dev/null)
      [[ -z "$c_change" ]] && c_change="—"
    fi
  fi
  printf '%s\037%s\037%s\037%s\037%s\037%s\n' "$c_branch" "$c_dirty" "$c_proj" "$c_done" "$c_total" "$c_change" > "$CACHE"
fi
IFS=$'\037' read -r c_branch c_dirty c_proj c_done c_total c_change < "$CACHE"

# ---- shared vitals segment ----
CLOCK=$(date +%H:%M)
SESS=$(fmt_dur $(( DURATION_MS / 1000 )))
COST_FMT=$(printf '$%.2f' "$COST" 2>/dev/null || echo '$0.00')
VIT="[${BOLD}${MODEL}${RESET}] $(ctx_bar "$PCT") ${PCT}% ${DIM}·${RESET} 🕐${CLOCK} ${DIM}·${RESET} ⏱${SESS} ${DIM}·${RESET} 💰${COST_FMT}"
if [[ -n "$RL5" ]]; then
  rl=$(printf '%.0f' "$RL5" 2>/dev/null || echo 0)
  rlc=$GREEN; (( rl >= 80 )) && rlc=$RED || { (( rl >= 50 )) && rlc=$YELLOW; }
  VIT="${VIT} ${DIM}·${RESET} ${rlc}5h ${rl}%${RESET}"
fi

# ---- line 1: identity ----
git_seg=""
[[ -n "$c_branch" ]] && git_seg="  ${GREEN}🌿 ${c_branch}${RESET}${c_dirty:+ ${YELLOW}${c_dirty}${RESET}}"

# ---- warm preview (v0.11): is the app actually up, and where? ----
# .do-it/preview.json is written by references/first-paint.md and cleared by
# /do-it:preview stop. A live pid is the only claim worth showing — a stale file
# from a killed dev server must read as "down", not as a URL that 404s.
prev_seg=""
if [[ -n "$DOIT" && -f "$DOIT/preview.json" ]]; then
  p_pid=$(jq -r '.pid // empty'    "$DOIT/preview.json" 2>/dev/null)
  p_url=$(jq -r '.url // empty'    "$DOIT/preview.json" 2>/dev/null)
  p_dev=$(jq -r '.device // empty' "$DOIT/preview.json" 2>/dev/null)
  if [[ -n "$p_pid" ]] && kill -0 "$p_pid" 2>/dev/null; then
    p_label="${p_url##*/}"; [[ -z "$p_label" || "$p_label" == "$p_url" ]] && p_label="$p_url"
    [[ -z "$p_url" || "$p_url" == "-" ]] && p_label="$p_dev"
    prev_seg="  ${GREEN}👁 ${p_label}${RESET}"
  else
    prev_seg="  ${DIM}👁 down${RESET}"
  fi
fi
git_seg="${git_seg}${prev_seg}"
if [[ -n "$DOIT" ]]; then
  printf '%b\n' "${CYAN}◆ ${BOLD}${c_proj}${RESET} ${DIM}▸${RESET} ${c_change} ${DIM}▸${RESET} ${c_done}/${c_total}${git_seg}"
else
  printf '%b\n' "${CYAN}◆ ${BOLD}${CWD##*/}${RESET}${git_seg}"
fi

# ---- line 2: vitals ----
printf '%b\n' "$VIT"

# ---- line 3: autonomous loop (only when a loop state file exists) ----
# `[:=]` so one parser handles both drivers: ralph's YAML frontmatter and
# /do-it:loop's KEY=VALUE state file.
if [[ -n "$LOOP" ]]; then
  ITER=$(grep -m1 -E '^iteration[:=]'      "$LOOP" | sed -E 's/^iteration[:=] *//;s/[^0-9].*//')
  MAXI=$(grep -m1 -E '^max_iterations[:=]' "$LOOP" | sed -E 's/^max_iterations[:=] *//;s/[^0-9].*//')
  STARTED=$(grep -m1 -E '^started_at[:=]'  "$LOOP" | sed -E 's/^started_at[:=] *//;s/"//g')
  [[ "$ITER" =~ ^[0-9]+$ ]] || ITER=1
  [[ "$MAXI" =~ ^[0-9]+$ ]] || MAXI=0

  # autonomy level from _meta.json (best-effort)
  AUTON="balanced"
  [[ -n "$DOIT" ]] && AUTON=$(jq -r '.autonomy_level // "balanced"' "$DOIT/specs/_meta.json" 2>/dev/null || echo balanced)

  # liveness from transcript mtime (the real "is Claude running" signal)
  age=$(file_age "$TRANSCRIPT")
  if   (( age < 45 ));  then dot="${GREEN}●${RESET}";  live="${GREEN}active${RESET}"
  elif (( age < 180 )); then dot="${YELLOW}●${RESET}"; live="${YELLOW}quiet $(fmt_dur "$age")${RESET}"
  else                       dot="${RED}●${RESET}";    live="${RED}idle $(fmt_dur "$age") — may be stopped${RESET}"; fi

  # iteration mini-bar (only meaningful when bounded)
  bar=""
  if (( MAXI > 0 )); then
    w=8; f=$(( ITER * w / MAXI )); (( f > w )) && f=w; (( f < 0 )) && f=0; e=$(( w - f ))
    fb=""; eb=""
    (( f > 0 )) && { printf -v fb "%${f}s" ""; fb=${fb// /▰}; }
    (( e > 0 )) && { printf -v eb "%${e}s" ""; eb=${eb// /▱}; }
    bar=" ${MAGENTA}${fb}${DIM}${eb}${RESET}"
    cap="${MAXI}"
  else
    cap="∞"
  fi

  # loop elapsed since started_at (portable epoch parse; falls back to state-file age)
  loopel=""
  if [[ -n "$STARTED" ]]; then
    st=$(date -j -f "%Y-%m-%dT%H:%M:%SZ" "$STARTED" +%s 2>/dev/null || date -d "$STARTED" +%s 2>/dev/null || echo "")
    [[ -n "$st" ]] && loopel=$(fmt_dur $(( $(date +%s) - st )))
  fi
  [[ -z "$loopel" ]] && loopel=$(fmt_dur "$(file_age "$LOOP")")

  printf '%b\n' "${MAGENTA}🔄 ${BOLD}${LOOP_KIND:-LOOP}${RESET} ${dot} iter ${BOLD}${ITER}${RESET}/${cap}${bar} ${DIM}·${RESET} ${live} ${DIM}·${RESET} ⏳${loopel} ${DIM}·${RESET} ${DIM}auto:${AUTON}${RESET}"
fi
