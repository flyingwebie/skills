# UI Verification — proving the UI actually renders before backend work starts

Read this when the **UI-first gate** fires (all `ui-*` tasks in a change are checked and no `<!-- gate-passed -->` marker exists yet), or when a feature-end review needs visual evidence.

The gate's job is one question: **does the screen this feature promised actually exist and work?** Since v0.10 the answer comes from a **cheap self-check plus a real driver** — not from three LLM review subagents. Tests already ran per task; what tests don't tell you is whether the thing renders.

## Step 1 — Self-check (always, ~0 tokens)

All of these are mechanical. Run them in the loop thread; no subagent.

| Check | How |
|---|---|
| Every `ui-*` task in the change is checked | read `tasks.md` |
| Production build is green | `build_cmd` from `_meta.json` |
| Test suite is green | `test_cmd` |
| Types + lint clean | `typecheck_cmd`, `lint_cmd` |
| No credentials in the feature diff | `scripts/security-check.sh --range <base>..HEAD` |
| Components import from `hooks_dir`, not `mock_data_dir` | `grep -rn "from ['\"].*<mock_data_dir>" <ui source dir>` — any hit is a gate failure |

Any red → the gate does **not** pass. Treat it as a REVISE on the offending `ui-*` task: apply `iterate-fix`, re-run. Two consecutive failures → `<promise>PAUSE</promise>`.

## Step 2 — Drive the real UI

Resolve the driver from `_meta.json.ui_verify`:

| `ui_verify` | Behavior |
|---|---|
| `auto` (default) | Resolve from `platforms` using the table below. If it resolves to exactly one driver, use it silently. If it resolves to **more than one** or **none**, ask the user once with `AskUserQuestion` and **persist their answer to `_meta.json.ui_verify`** so it is never asked again. |
| `argent` | Mobile/TV/Electron driver (see below) |
| `playwright` | Web driver (see below) |
| `manual` | Skip automation; PAUSE and hand the user a checklist |
| `none` | Skip Step 2 entirely; Step 1 alone decides the gate |

**Platform → driver:**

| `platforms` entry | Driver |
|---|---|
| `rn-expo`, `native-ios`, `native-android` | `argent` |
| `web`, `website` | `playwright` |
| mixed (e.g. `[web, rn-expo]`) | **ask** — one gate can only be driven one way per run; the user picks which surface is the gate |

### Driver: argent (mobile / TV / Electron)

Argent is an MCP server for iOS simulators, Android emulators, Chromium/Electron apps, and Fire TV. It is **optional** — check availability first (see Degradation).

Follow argent's own skills rather than improvising tool calls; they carry the setup and recovery procedures:

1. `argent-ios-simulator-setup` or `argent-android-emulator-setup` — boot a device and get its id. Prefer an already-running device.
2. `argent-react-native-app-workflow` (React Native projects) — start Metro, build, install, launch.
3. `argent-device-interact` — the interaction discipline. **Never derive tap coordinates from a screenshot**: call a discovery tool (`describe`, `debugger-component-tree`) and use the coordinates it returns.
4. `argent-test-ui-flow` — run the feature's happy path as an interact → screenshot → verify loop.

Per screen the feature added: launch → discover → screenshot → assert the fixture data is visible. Capture one screenshot per new screen.

### Driver: playwright (web)

Playwright's MCP server drives a real browser. Also **optional** — check availability first.

1. Start the dev server with `dev_cmd` from `_meta.json` (background), wait for the port to answer.
2. Navigate to each route the feature added.
3. Snapshot the accessibility tree (preferred over pixels — it is cheaper and assertable) and take one screenshot per route.
4. Assert: the fixture data renders, no console errors, no unhandled request failures.
5. Stop the dev server when done.

If the Playwright MCP is not connected but the project already has Playwright as a dev dependency, prefer running the project's own e2e command instead — it is cheaper and already scoped to the app.

### Driver: manual

Write a checklist to `progress.md` and emit `<promise>PAUSE</promise>`:

```markdown
### Gate — {change-id}: your eyes needed
Run: {dev_cmd}
Look at:
- {route/screen 1} — expect {what the fixtures should show}
- {route/screen 2} — ...
Then: /do-it:review {change-id}  (or re-run /do-it:ralph to resume)
```

## Step 3 — Verdict and marker

**Pass** (Step 1 green AND Step 2 green, or `ui_verify: none`):

1. Write `<!-- gate-passed: YYYY-MM-DD -->` into `tasks.md` immediately below the gate line. This marker may be written **only** here or by a `/do-it:review` PASS — never by a build subagent.
2. Append to `progress.md`:
   ```markdown
   ### Gate passed — {change-id}
   **Self-check:** build ✓ tests ✓ types ✓ lint ✓ security ✓ adapter-boundary ✓
   **UI verified via:** {argent <device> | playwright <browser> | manual | none}
   **Screens:** {list, with screenshot paths if captured}
   ```
3. Continue with the change's backend tasks in the same turn.

**Fail:** do not write the marker. Record what was wrong, apply `iterate-fix` on the responsible `ui-*` task, re-verify once. Still failing → PAUSE.

**`review_mode: manual`** overrides everything: even on a green pass, PAUSE at the gate so the human sees the UI. The marker is written after they say go.

## Degradation — the plugin must not require any of this

Probe availability **once per session** before the first gate:

- argent: are `mcp__argent__*` tools present? If not, `command -v argent`.
- playwright: is a Playwright MCP connected? If not, does the project have Playwright installed?

If the resolved driver is unavailable, do **not** retry, install anything, or fail the gate on that basis. Fall back in this order:

1. Project-owned e2e/visual command if one exists in `_meta.json` or `package.json` (`test:e2e`, `test:visual`) → run it.
2. Otherwise → treat as `manual`: PAUSE with the checklist, and say once which driver would have automated it.

In `autonomy_level: autonomous`, step 2 becomes: pass the gate on Step 1 alone, and log `ui_verified: false` in the `progress.md` block so the feature-end review knows the UI was never actually looked at.

## Anti-patterns

- ❌ Guessing tap coordinates from a screenshot. Discovery tool first, always.
- ❌ Dispatching review subagents at the gate. The gate is mechanical + visual; the judgment review happens once, at feature end.
- ❌ Booting a simulator or starting a dev server for a change with no `ui-*` tasks.
- ❌ Leaving a dev server or emulator running after the gate. Clean up.
- ❌ Making argent or Playwright a hard requirement. Both are optional accelerators.
- ❌ Writing the gate marker when Step 1 is red because the screenshots looked fine.
