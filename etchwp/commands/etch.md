---
description: "Build live in a connected Etch builder tab via the Etch Connector (with ACSS enforcement)"
allowed-tools: Read, Write, Edit, Bash(npx:*,bun:*,ls:*,mkdir:*,curl:*), Glob, Grep
argument-hint: "<what to build> | status | connect"
---

# /etch

Build directly in a live Etch builder tab through the Etch Connector. Generation follows the same etchwp pipeline as `/generate` and `/section`; only the delivery differs — blocks are created in the tab via the `etch.*` API instead of printed for pasting.

All transport mechanics live in the `etch-connector` skill at `@${CLAUDE_PLUGIN_ROOT}/skills/etch-connector/SKILL.md`. Read it (and its references) before the first drive of a session.

## Arguments

- `<what to build>` (default): natural-language request — "hero for the homepage", "3-tier pricing section", "team card component". If omitted, ask.
- `status`: report connection state (`serve` running? tabs linked? ACSS mode?) and stop.
- `connect`: run only the connection walkthrough (Step 1) and stop.

## Pipeline

1. **Connect** — per `etch-connector` skill Steps 1–2: read `--help`, ask backend (bridge default; offer CDP for visual self-verification), start `serve` in background, walk the user through the sparkles button, confirm with `tabs --json`. If no tab links after guidance, offer the `/section` paste flow as fallback and stop.
2. **Detect ACSS** — run the `acss-detection` skill (connected path, recipe 1). Persist to `.etch-components/config.json`, announce the mode in one line. When present, also read `etch.skills.get("acss")` and follow Etch's own ACSS conventions.
   > When ACSS is detected, ACSS usage is mandatory, not preferred: utilities verified in `acss-classes.md`, custom CSS only with verified `var(--token)` values. Hardcoded design values or invented class/token names are generation errors — correct before pushing.
3. **Generate** — same knowledge chain as `/generate`: `etch-conventions` (Class Convention + structure) + `html-generation` (semantic structure, ACSS-mode-aware classes) + `css-generation` only for residual CSS no utility covers. Show the user a compact outline of what will be built before pushing anything non-trivial.
4. **Push** — per `etch-connector` skill Step 6: create the Section > Container tree, `addClass` every BEM + utility class, attach residual CSS via `etch.styles`. Do **not** call `etch.saveAsync()` — changes stay live-but-unsaved until the user asks to save (tell them so).
5. **Verify** — per Step 7: structural check always; CDP `shot` + `computed` when available (ACSS token resolution check); otherwise ask the user to confirm visually. On mismatch, fix and re-verify before reporting success.
6. **Register** — via the `persistence` skill: registry entry (Check Existing → Register Component, `files: {}` for live-only builds) plus the `etch` push-state object, always written after a push, with `verified` reflecting step 5's actual outcome (`true` only on a passed check).

## Failure paths

- Exit 1 mid-session → re-run the connection checklist (skill Step 5); don't blind-retry.
- Repeated exit 2 on one call → pull current Public API docs before retrying.
- User has no builder tab available → `/section` paste flow.
