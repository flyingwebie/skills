# First Paint — a running app the user can look at, in iteration 1

The user should see their app running **before** they see a task list. This file is the procedure.

Read it in three cases · the first change's first task is `ui-shell` · someone ran `/do-it:preview` · `dev_cmd` does not answer and a `ui-*` task is next.

## Why this exists

Do-it used to assume a runnable app already existed. Nothing created one, and nothing rendered anything until the UI-first gate — five tasks and two commands after the user started. The adapter pattern's own reference admitted it: *"Time to first visible UI: Same."*

The fix is three moves:

1. **`F0-foundation` is the first UI change.** `ui-shell` ends with a screenshot of the running app; `ui-foundation` then builds the shared component base before F1.
2. **The preview stays warm.** Boot once, screenshot after every `ui-*` task, tear down at the end of the run — not per gate.
3. **A preview gallery route** renders each foundation primitive and each domain component the moment it exists.

Measured against the old path: **31 ordered steps to first pixel, ~5 of them blocking the user. Target: 1 build iteration.**

## Step 1 — Resolve the preview target

Read `_meta.json`: `platforms`, `dev_cmd`, `ui_verify`. Then:

| State | Action |
| --- | --- |
| `.do-it/preview.json` exists and its process is alive | **Reuse it.** Never boot a second one. |
| `dev_cmd` set and answers on its port | Record it as the preview, skip Step 2. |
| Runnable app exists (entrypoint + manifest) but no `dev_cmd` | Infer `dev_cmd`, persist it to `_meta.json`, go to Step 3. |
| No runnable app | Scaffold — Step 2. |

## Step 2 — Scaffold (only when there is no app)

Only when the repo has no app entrypoint. Pick from `platforms`; if it is empty or ambiguous, ask once with `AskUserQuestion` and persist the answer to `_meta.json.platforms`.

| `platforms` | Scaffold |
| --- | --- |
| `web` + React | `npm create vite@latest . -- --template react-ts` |
| `web` + Next | `npx create-next-app@latest . --ts --app --no-git` |
| `web` + Astro | `npm create astro@latest . -- --template minimal --typescript strict` |
| `rn-expo` | `npx create-expo-app@latest . --template blank-typescript` |
| `native-ios`, `native-android` | **Do not scaffold.** Xcode/Android Studio project generation is not scriptable enough to do blind. PAUSE with a one-line instruction for the user, then resume. |

Rules:

- Scaffold **into the existing repo** (`.`), never a subdirectory — a nested app breaks every path in `_meta.json`.
- Never scaffold over a non-empty app. If files collide, stop and report.
- Commit the scaffold as its own commit: `chore: [{change-id}/{task-id}] scaffold app shell`.
- Persist resolved commands through a structured edit that preserves every metadata key. Do not re-infer declared values.

A runnable brownfield app skips the scaffolding only. F0 still checks the shell and the gallery. It reads `.do-it/design/foundation.json`, inventories the existing component system, and creates the missing primitives only. Never replace an established design system.

## Step 2b — The preview gallery route

The scaffolding also creates one route with one job. It renders every component so far, each wired to its fixture hook:

| Platform | Gallery route |
| --- | --- |
| Vite / React | `src/routes/__preview.tsx` → `/__preview` |
| Next.js | `app/__preview/page.tsx` → `/__preview` |
| Astro | `src/pages/__preview.astro` → `/__preview` |
| Expo / RN | `PreviewScreen` in the nav stack, reachable by deep link |

Every `ui-foundation` and `ui-component` task appends its variants/states to this route. That makes the shared base visible before F1 and each domain component visible on the task that builds it.

The gallery is real code in the real app, not a prototype. It is the pattern Storybook formalizes, without the dependency. Keep it out of a production build. Guard the route on `import.meta.env.DEV`, or delete it at the first `wire-swap`. Say which one in the change's proposal.

## Step 3 — The Iron Law still applies

`ui-shell` is a task like any other. Its failing test is a **smoke test**:

```
the app boots and the shell route renders
```

Write it first. It fails, because there is no app, or no route. Scaffold the app and wire the route. Watch it pass. This is not a loophole. Scaffolding with no smoke test is how a project gets three commits deep. Then someone notices that the dev server never started.

Generic (non-software) projects have no `ui-shell` task. Skip this whole file.

## Step 4 — Boot the preview and hold it

Start `dev_cmd` in the background. Wait for the port to answer — poll it, do not sleep-and-hope. Then write `.do-it/preview.json`:

```json
{
  "driver": "playwright | argent | none",
  "url": "http://localhost:5173",
  "device": "iPhone 16 (UDID) | -",
  "pid": 12345,
  "dev_cmd": "pnpm dev",
  "started": "2026-08-04T21:12:00Z"
}
```

`.do-it/preview.json` is ephemeral. Gitignore it. Replace a stale entry whose pid is dead. Never trust one.

Driver resolution is the same table `ui-verification.md` uses (`ui_verify`, then `platforms`). Mobile boots the simulator once and leaves it booted.

## Step 5 — Screenshot, and show the user

Capture one screenshot. Save to `.do-it/preview/<change-id>/<task-id>.png`.

Then say this, and nothing more:

```
App running: {url or device}
Screenshot: {path}
Next: {change-id}/{next-task-id} {title}
```

**On F0 `ui-shell` specifically, end the interactive turn here when `first_paint: true`.** The user sees the real shell in iteration 1; the next band builds foundation primitives in the same warm preview. Resume with `/do-it:build` or `/do-it:loop`.

Skip the stop when `first_paint: false` or `autonomy_level: autonomous` — still log the screenshot and keep building.

## Step 6 — Screenshot after every `ui-*` task

The preview is already warm, so this costs one tool call.

After a `ui-*` task passes its mechanical gates, take the shot. Use `/__preview` for `ui-foundation` and `ui-component`, and the real route for `ui-wire`. Screenshot to `.do-it/preview/<change-id>/<task-id>.png`. Append the path to the task's progress line.

The build subagent takes this shot itself. It is one call against an already-warm preview. The subagent returns the path in its `screenshot:` field. It must never *boot* a preview. When `.do-it/preview.json` is absent, or its pid is dead, it reports `screenshot: -`, and the loop thread decides.

A screenshot that shows a blank screen, a crash overlay, or a console error is a red gate. Run `iterate-fix` on the root cause before anyone checks the box. A component that compiles and does not render is not done.

This turns the UI-first gate from an event into a formality. When the gate fires, someone already saw every screen in the feature.

## Step 7 — Teardown

Stop the dev server and the simulator when the **run** ends — `/do-it:loop stop`, `/do-it:cancel-ralph`, COMPLETE, or session end. Delete `.do-it/preview.json`.

**Not on PAUSE.** A PAUSE sits mid-run, and the run resumes. It is often a `review_mode: manual` gate, where the whole point is that the human looks at the running app. A teardown there re-creates the boot-per-gate cycle this file exists to remove.

`/do-it:preview stop` does this on demand.

## Degradation

No driver installed, no browser, headless CI — none of this is fatal:

1. No Playwright/argent MCP → still start `dev_cmd`, still report the URL. Skip screenshots; say once that screenshots need a driver.
2. Can't scaffold (native iOS/Android) → PAUSE with the one command the user should run.
3. `dev_cmd` won't start → that is a real failure. Report the actual stderr; do not proceed to `ui-fixtures` against an app that does not boot.

Never fail a build because a screenshot tool is missing. Never pass a `ui-*` task because one is.

## Anti-patterns

- ❌ Building F1 `ui-types`, domain components, or backend work before F0 shell/foundation archives.
- ❌ Booting a dev server per gate and tearing it down after. Boot once per run.
- ❌ Scaffolding into a subdirectory, or over an existing app.
- ❌ Reporting "app running" without having polled the port.
- ❌ Checking a `ui-*` box when the screenshot is blank or the console is red.
- ❌ Skipping the smoke test because "it's just a scaffold".
- ❌ Leaving a simulator or dev server running after the run ends.
