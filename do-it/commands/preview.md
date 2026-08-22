---
description: Start (or reuse) a warm preview of the app and screenshot it. The fastest way to see what has been built.
argument-hint: "[stop | status | <route>]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, AskUserQuestion
---

# /do-it:preview — see the app now

Boots the app once, keeps it warm for the session, and hands you a screenshot. Everything else in Do-it reuses that same preview instead of booting its own.

Full procedure: `${CLAUDE_PLUGIN_ROOT}/references/first-paint.md`.

## Arguments

| `$1` | Behavior |
| --- | --- |
| *(none)* | Start or reuse the preview, screenshot the gallery route (`/__preview`), report the URL and path. |
| `<route>` | Same, but navigate to that route first — e.g. `/do-it:preview /games`. |
| `status` | Read-only. Report whether a preview is live, its URL/device, uptime. Boots nothing. |
| `stop` | Tear down the dev server and simulator, delete `.do-it/preview.json`. |

## Process

1. **Reuse before booting.** Read `.do-it/preview.json`. If it exists and its pid is alive, use it. Two dev servers on one project is a bug, not a fallback.
2. **No runnable app?** Follow `first-paint.md` Step 2 — scaffold from `_meta.json.platforms`, asking once if it is ambiguous. Then continue.
3. **Boot and poll.** Start `dev_cmd` in the background and poll the port until it answers. Never report "running" off a sleep.
4. **Screenshot** with the `ui_verify` driver (Playwright for web, argent for mobile). With no driver, report the URL and skip the shot. Say once what would automate it.
5. **Record** the handle in `.do-it/preview.json`.

## Report

```
Preview {started | reused}: {url or device}   up {duration}
Route: {route}   Screenshot: {path}
Console: {clean | N errors}
```

Console errors are a finding, not a footnote — name them.

## When this runs on its own

- The loop thread warms it before the first `ui-*` task of a run (build-loop Step 5).
- Every `ui-component` / `ui-wire` task screenshots against it.
- The UI-first gate asserts over captures that already exist, instead of booting.
- `/do-it:loop stop`, `/do-it:cancel-ralph`, and COMPLETE tear it down. A PAUSE does not — it is resumable.

You only need this command by hand when you want to look at the app right now.

## Anti-patterns

- ❌ Booting a second preview when one is live.
- ❌ Reporting a URL without polling the port.
- ❌ Tearing the preview down between tasks. It is warm for the whole run.
- ❌ Treating a blank screenshot or a red console as a pass.
- ❌ Running it on a `generic` (non-software) project — there is nothing to preview.
