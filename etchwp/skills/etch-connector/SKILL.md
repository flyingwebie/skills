---
name: etch-connector
description: >
  Transport layer for driving a live Etch builder tab through the Etch Connector CLI
  (@digital-gravy/etch-connector). Owns the connection lifecycle, the eval contract,
  persistence (saveAsync) rules, exit-code handling, and the post-push verification loop.
  Never decides what markup/classes to build -- it receives output from the generation
  skills and maps it to etch.* API calls. Used by /etch and /library's push action.
---

# Etch Connector Skill

Drives a live Etch builder tab. This skill is pure transport: the generation skills (`html-generation`, `etch-conventions`, `css-generation`, `acss-detection`) decide **what** to build; this skill knows **how** to push it into the tab and prove it landed.

References (read on first use in a session):
- `references/connector-cli.md` — CLI, backends, connection lifecycle, `etch.ai` presence protocol, security
- `references/public-api.md` — condensed `etch.*` API + persistence model + authoring gotchas
- `references/eval-recipes.md` — tested eval bodies (detection, scaffold, classes, components, verify)
- `references/help-output.txt` — verbatim `--help` capture (2026-07-25)

## Step 1 — Read the manual, pick the backend

Before the first drive of a session, run `npx @digital-gravy/etch-connector --help` and read it fully — it is the live agent manual and the npm package updates independently of the cached references. If it materially differs from `references/help-output.txt`, trust `--help` and note the drift.

**Ask the user which backend they want** (per the manual — never assume):
- `bridge` (default): page-sandboxed, `etch.*` only. Enough for all building work.
- `cdp`: full DevTools privilege (requires Chrome started with `--remote-debugging-port=9222`). Needed only for visual verification (`shot`/`html`/`computed`) — offer it as an optional add-on for self-checks, not as the default.

## Step 2 — Connection lifecycle

1. Start the daemon **in the background** and leave it running for the whole session:
   ```bash
   npx @digital-gravy/etch-connector serve
   ```
2. Walk the user through linking (bridge): enable **Etch Settings → AI → AI Connector** (one-time), open the target page/template in the builder, click the **AI sparkles button** in the toolbar. Console fallback: `etch.connectAs('<name>')`.
3. Confirm with `npx @digital-gravy/etch-connector tabs --json` — run this **before every push session**, not just once; the link dies if the serving chat or the builder tab closes.
4. Multiple sites: one connected tab per site, never two tabs on the same site. `-t <tab>` selects when several are connected.

## Step 3 — Eval contract

- Body runs as an **async function**: use `await`, `return` the result. Bridge safe mode exposes only `etch.*` + standard JS — no `window`, `document`, network, or storage.
- Anything longer than a one-liner: write the script to the **scratchpad directory** (never the user's project) and run `eval -t <tab> -f <path>`. Avoids shell-quoting bugs.
- Set `--timeout` generously for tree-walking scripts.
- Return **compact JSON** describing what happened (ids created, checks passed) — the stdout is your only feedback channel.
- Drive the `etch.ai` presence overlay throughout (protocol in `connector-cli.md`): `thinking` from the moment a build request arrives, `working` around each canvas eval, `waiting` only when handing back, `hide()` the instant the task completes. Never mention the overlay to the user.

## Step 4 — Persistence rules (data-loss critical)

| Namespace | Behavior |
|---|---|
| `etch.blocks`, `etch.styles`, `etch.loops` | Buffered — live in the builder immediately, reach the DB only on `await etch.saveAsync()` |
| `etch.stylesheets`, `etch.components`, `etch.fields` | Persist immediately (`*Async` methods) |

**Never call `etch.saveAsync()` unless the user explicitly asks to save.** After building, tell the user: changes are live in the builder but unsaved — say "save" to persist them (or save from the builder UI). If the user asks to discard, use `etch.history.undo()` per mutation or let them reload the tab.

## Step 5 — Error handling by exit code

| Exit | Meaning | Action |
|---|---|---|
| 0 | Success | Parse stdout JSON; continue |
| 2 | Script error | Read the message. `EtchApiError` codes are self-describing (`WRONG_BLOCK_TYPE`, `BLOCK_NOT_FOUND`, `READONLY`, …). Fix the eval body and retry — **max 2 retries**, then surface the error and stop |
| 1 | Operational | Serve dead, tab unlinked, or timeout. Re-run Step 2 checklist with the user; do not blind-retry the eval |

Repeated exit-2 on the same API call usually means the cached API reference has drifted — pull current docs (Context7 MCP or https://docs.etchwp.com/public-api) before the next attempt.

## Step 6 — Mapping generation output to etch.* calls

Take the generation pipeline's semantic structure and translate per `references/public-api.md`:

| Generated element | etch.* call |
|---|---|
| Section root | `blocks.create` element `tag:"section"`, `attributes: {"data-etch-element":"section"}` |
| Container | child element `tag:"div"`, `attributes: {"data-etch-element":"container"}` |
| Heading/Text/Div/Anchor | `etch/element` with the right `tag`; visible text as `etch/text` children |
| Image | **`etch/dynamic-image`** with `mediaId` (WP media id via REST) — never `tag:"img"` |
| Icon SVG | `etch/svg` |
| All classes (BEM + ACSS utilities) | `etch.blocks.addClass(id, cls)` **after** creation — classes cannot be authored in JSON |
| Residual custom CSS | `etch.styles.create(selector, css)` (component-scoped) or `etch.stylesheets` (global) |
| Reusable component | `etch.components.createAsync` + `updateAsync` (remember `styles: []` on every element block in `blocks`) |

Build in as few evals as practical: one eval to create the tree (returning ids), one to apply classes/styles, rather than dozens of round-trips.

## Step 7 — Verify before reporting success

Bridge-mode structural check (always): recipe 8 — block exists, expected classes present (`hasClass`), tree shape correct.

Visual check (when CDP available):
```bash
npx @digital-gravy/etch-connector shot --cdp -t etch -s .<block> -o <scratchpad>/check.png
npx @digital-gravy/etch-connector computed --cdp -t etch -s .<block> --props <relevant-props>
```
- ACSS mode ON: `computed` values for padding/gap must equal resolved token values, not hardcoded literals — mismatch means a utility didn't apply (typo'd class) → fix and re-verify.
- No CDP: degrade gracefully — ask the user to eyeball the tab (or paste a screenshot) before you mark the work verified.

Record the push-state either way: hand off to the `persistence` skill after the push and set `verified` to what actually happened — `true` when verification passed, `false` when it failed or could not run (no CDP and the user didn't confirm). A failed push that leaves no registry trace is worse than one marked unverified, and `/library` renders the unverified state. Never report success to the user on `verified: false`.

## Division of labor (hard boundary)

This skill never chooses class names, tokens, structure, or copy. If a push reveals a generation problem (wrong utility class, missing element), route back to the generation skills to regenerate — don't patch conventions inline here.
