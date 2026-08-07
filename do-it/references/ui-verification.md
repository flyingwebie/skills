# UI Verification — proving the UI renders

Read when the **UI-first gate** fires: every `ui-*` task in a change is checked and no `<!-- gate-passed -->` marker exists yet.

The gate answers one question: **does the screen this feature promised actually exist and work?** Tests prove it compiles; only a driver proves it renders.

By the time the gate fires, most of the work is already done — the preview has been warm since the first `ui-*` task and every UI task screenshotted itself (`first-paint.md`). The gate is an **assertion over captures that already exist**, not a boot-verify-teardown cycle.

## Step 1 — Self-check (always, ~0 tokens)

Mechanical. Run in the loop thread; no subagent.

| Check | How |
| --- | --- |
| Every `ui-*` task checked | read `tasks.md` |
| Production build green | `build_cmd` |
| Tests green | `test_cmd` |
| Types + lint clean | `typecheck_cmd`, `lint_cmd` |
| No credentials in the feature diff | `scripts/security-check.sh --range <base>..HEAD` |
| Domain components import from `hooks_dir`, not `mock_data_dir` | grep the UI source; any direct fixture import fails |
| F0 foundation matches its manifest | every primitive/state in `.do-it/design/foundation.json` has implementation, test and gallery capture |

Any red → the gate does **not** pass. Treat it as a REVISE on the offending `ui-*` task: `iterate-fix`, re-run. Two consecutive failures → `<promise>PAUSE</promise>`.

## Step 2 — Assert the UI

1. **Collect the captures.** One screenshot per `ui-*` task should already exist under `.do-it/preview/<change-id>/`. Every screen and component the feature added must be represented.
2. **Capture anything missing** against the warm preview in `.do-it/preview.json`. Boot one only if none is live (`first-paint.md` Step 4).
3. **Assert, per screen:** the fixture data is visible, the console is clean, no crash overlay, no empty state where data was expected.

Driver resolution — `_meta.json.ui_verify`:

| Value | Behavior |
| --- | --- |
| `auto` (default) | Resolve from `platforms`. Exactly one driver → use it silently. More than one or none → ask once with `AskUserQuestion` and **persist the answer** to `_meta.json.ui_verify`. |
| `argent` | Mobile / TV / Electron |
| `playwright` | Web |
| `manual` | Skip automation; PAUSE with a checklist |
| `none` | Skip Step 2; Step 1 alone decides |

Platform → driver: `rn-expo`, `native-ios`, `native-android` → `argent`. `web`, `website` → `playwright`. Mixed → **ask**; one gate is driven one way per run.

**argent:** follow its own skills — `argent-ios-simulator-setup` / `argent-android-emulator-setup`, then `argent-react-native-app-workflow`, `argent-device-interact`, `argent-test-ui-flow`. **Never derive tap coordinates from a screenshot** — call a discovery tool (`describe`, `debugger-component-tree`) and use the coordinates it returns.

**playwright:** navigate each route; snapshot the accessibility tree (cheaper and more assertable than pixels) plus one screenshot; assert fixtures render and no console/request errors. If the Playwright MCP isn't connected but the project has Playwright as a dev dependency, run the project's own e2e command instead.

**manual:** write a checklist to `progress.md` and PAUSE:

```markdown
### Gate — {change-id}: your eyes needed
Run: {dev_cmd}
Look at:
- {route/screen} — expect {what the fixtures show}
Then: /do-it:review {change-id}, or resume the loop.
```

## Step 3 — Verdict and marker

**Pass** (Step 1 green AND Step 2 green, or `ui_verify: none`):

1. Write `<!-- gate-passed: YYYY-MM-DD -->` into `tasks.md` immediately below the gate line. Only this procedure or a `/do-it:review` PASS may write it — never a build subagent.
2. Append to `progress.md`:
   ```markdown
   ### Gate passed — {change-id}
   self-check: build ✓ tests ✓ types ✓ lint ✓ security ✓ adapter-boundary ✓
   verified via: {argent <device> | playwright <browser> | manual | none}
   screens: {route — shot path, one per line}
   ```
3. Continue with the change's backend tasks in the same turn.

**Fail:** no marker. Record what was wrong, `iterate-fix` the responsible `ui-*` task, re-verify once. Still failing → PAUSE.

**`review_mode: manual`** overrides everything: PAUSE even on a green pass so a human sees the UI. The marker is written after they say go.

## Degradation — none of this is a hard requirement

Probe once per session, before the first gate: argent → are `mcp__argent__*` tools present, else `command -v argent`. playwright → is a Playwright MCP connected, else is Playwright installed.

Resolved driver unavailable → do not retry, do not install anything, do not fail the gate on that basis. Fall back:

1. The project's own e2e/visual command (`test:e2e`, `test:visual`) → run it.
2. Otherwise `manual`: PAUSE with the checklist, and say once which driver would have automated it.

`autonomy_level: autonomous` → pass on Step 1 alone and log `ui_verified: false` in the `progress.md` block so the feature review knows the UI was never looked at.

## Anti-patterns

- ❌ Guessing tap coordinates from a screenshot. Discovery tool first, always.
- ❌ Tearing the preview down between tasks or after a gate. It stays warm for the run.
- ❌ Dispatching review subagents at the gate. Mechanical + visual only; judgment runs once, at feature end.
- ❌ Writing the marker when Step 1 is red because the screenshots looked fine.
- ❌ Making argent or Playwright a hard requirement. Both are optional accelerators.
