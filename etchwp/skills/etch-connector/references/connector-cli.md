# Etch Connector — CLI Reference

> Source: `npx @digital-gravy/etch-connector --help` + https://docs.etchwp.com/etch-connector/* (captured 2026-07-25).
> The `--help` output is the authoritative agent manual — re-read it before the first drive of any session; the npm package updates independently of this file.

## What it is

A local CLI bridge (`@digital-gravy/etch-connector`, free/open-source, requires an active Etch license) that lets this agent drive a live Etch builder tab. Runs on 127.0.0.1 only. Two backends:

| Backend | How | Privilege |
|---|---|---|
| `bridge` (default) | Tab dials in via `etch.connectAs()`; page-sandboxed | Scripts see **only `etch.*` + standard JS** — no `window`, no `document`, no network |
| `cdp` | Connects out to a Chrome started with `--remote-debugging-port=9222`; opt in per-command with `--cdp` | Full DevTools privilege: `window`, screenshots, rendered HTML, computed styles |

**Ask the user which backend they want before running anything.** CDP grants full page access — never assume.

## Commands

```
npx @digital-gravy/etch-connector serve [--ws-port 7331] [--control-port 7332] [--ws-host 127.0.0.1]
npx @digital-gravy/etch-connector tabs  [--json] [--control-port 7332] [--cdp]
npx @digital-gravy/etch-connector eval  [code] [-t|--tab name] [-f|--file path] [--timeout ms] [--cdp]
npx @digital-gravy/etch-connector shot      [-t name] [-s|--selector css] [--full] [--jpeg] [-o|--out file] [--freeze=false]   # CDP only
npx @digital-gravy/etch-connector html      <selector> [-t name]                    # CDP only
npx @digital-gravy/etch-connector computed  <selector> [-t name] [--props a,b,c]    # CDP only
```

- `serve` starts the daemon the tab connects to; leave it running in the background for the whole session.
- `tabs --json` lists connected tabs — run it before every push session to confirm the link is alive.
- `eval` runs a script in a connected tab. The body executes as an **async function**: use `await`, `return` a value. Result comes back on stdout as JSON; script `console` logs go to stderr.
- `-t <tab>` is optional with a single connected tab. For CDP, `-t` is a URL/title substring.
- Long scripts: write to a file in the scratchpad directory and pass `-f file.js` (also avoids shell-quoting bugs). `echo "…" | eval` works too.

## Exit codes (eval)

| Code | Meaning | Agent action |
|---|---|---|
| 0 | Success | Parse stdout JSON |
| 2 | Script hit an error | Read the error message, fix the eval body, retry (max 2 retries, then surface to user) |
| 1 | Operational: tab not found, timeout, connector unreachable | Re-run the connection checklist (serve alive? tab still linked? `tabs --json`) |

## Connecting a bridge tab (walk the user through it)

1. User opens **Etch Settings → AI** and enables **AI Connector** (one-time, experimental).
2. User opens the page/template in the Etch builder and clicks the **AI sparkles button** in the toolbar — it connects the tab and registers it under the site name. Clicking again disconnects.
3. Agent runs `npx @digital-gravy/etch-connector serve` (background). The button lights up when linked.
- Console fallback: `etch.connectAs('homepage')` (add `{ port: <n> }` for a non-default WS port).
- CDP needs no connect step — start Chrome with `--remote-debugging-port=9222` and target with `-t`.

## Connection lifetime

- The connection lives as long as (a) the chat where `serve` was started stays open and (b) the builder tab stays open. Either closing ends it.
- New chats can reuse an existing connection without re-running `serve`.
- Multiple sites at once: one connected tab **per site**; never connect two tabs on the same site.

## AI presence overlay (`etch.ai`)

Drive the overlay so the human watching the tab sees an agent is active. **Never mention or narrate the overlay to the user — just keep it accurate.**

- `etch.ai.setState('thinking' | 'working' | 'waiting' | 'idle')`, `etch.ai.getState()`, `etch.ai.hide()` (= `setState('idle')`). Synchronous, in-memory, never persisted; invalid values throw `INVALID_ARGUMENT`.
- The moment a build/change request arrives — before reading docs or writing scripts — `setState('thinking')`.
- `'working'` right before an eval runs against the canvas; back to `'thinking'` between scripts.
- `'waiting'` only when NOT done and handing back to the human for input.
- `hide()` the instant the task is finished — never leave it up.
- Wrap runs in try/finally so an error still leaves the right state:
  ```js
  etch.ai.setState('working');
  try { /* …drive the builder… */ } finally { etch.ai.setState('thinking'); }
  ```

## Security model

- Listens on 127.0.0.1 only; keep it that way.
- Bridge safe mode is a guardrail, not a vault: it blocks `window`/`document`/network/storage but is not built to contain hostile code. Run trusted scripts only.

## Docs at runtime

The API surface changes; training data may be stale. Before writing scripts against `etch.*`, pull current docs: Context7 MCP (`resolve-library-id "Etch"` → query) if available, else https://docs.etchwp.com/public-api. The Public API may also expose ready-made skills for common tasks — check `etch.skills.list()` before improvising (see `public-api.md`).
