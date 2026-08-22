---
name: prd-generator
description: >
  Use when the user wants to start a new project from a PRD. Triggers include
  "create a PRD", "write product requirements", "build a product spec",
  "clone a product", "replicate a product", "generate a PRD for", or any
  /prd command in the Do-it plugin. Produces .do-it/specs/prd.md as the
  foundation document for the rest of the loop.
version: 0.5.0
---

# PRD Generator

Produce `.do-it/specs/prd.md` — read by every later step (`/grill`, `/build`, `/review`, `/iterate`, `/ralph`).

## Inputs

Ask with `AskUserQuestion` when either is missing · **what to build** (a URL to clone or learn from, or a one-line description) · the **project name**. With a URL, `WebFetch` it. With a description, ask 2 to 4 high-leverage questions first.

**Confidence rule.** Below 80% on any aspect — features, architecture, audience, tech — stop and ask. A wrong assumption here compounds across every iteration.

## Step 1 — Understand the product

**The URL case.** One page is not a product. A landing page sells. The feature set lives in the pricing tiers, the docs, the changelog, and the help centre. §7.1 becomes every change folder's `tasks.md`. To build it out of hero copy is how a whole project inherits marketing language as its backlog.

Dispatch **one band**: up to 5 read-only `Task` subagents in a **single message**. Cover the entry URL and its obvious public surfaces · the product or landing page · pricing · docs · the changelog or release notes · the help centre. Use fewer surfaces when the site plainly lacks them. Never use more than five.

Each subagent gets this as a hard constraint, not an aspiration:

> Read only URLs on the entry URL's **origin**. Do not follow links off it. Write nothing — no files, no `.do-it/**`. Return text only.

```
features:
- {name} · {what a user can invoke} · {observed|claimed|inferred} · {evidence url}
```

| Tag | Means |
| --- | --- |
| `observed` | the subagent saw the UI or an actual screenshot of it |
| `claimed` | a page asserts the feature exists |
| `inferred` | deduced from surrounding evidence |

That tag lets the human correct the inventory in seconds. It also makes a JS-heavy SPA's thin result **visible**, in place of marketing copy laundered into §7.1 as fact.

**The command thread merges.** Dedupe by the slugified feature name. Keep the strongest tag and every evidence URL. Plain code, no agent. No subagent writes anything, and `.do-it/specs/` keeps one writer.

One round. No frontier, no crawl, no second pass — the PRD is a small document the human corrects two steps later.

Then extract purpose, core features, user flows, UI patterns, integrations, content model. Present the summary with its tags, take corrections.

`Task` unavailable → a single `WebFetch` of the entry URL, exactly as before. Say once that the inventory covers one page.

**The description case.** There is no origin to read, so there is no recon band. Skip it. Probe instead · who the user is (one persona is enough for v1) · the single most valuable thing this does for them · what an existing product gets *wrong* · the first thing a user does after signup.

## Step 2 — Declare `project_type` (REQUIRED)

- `software` — codebase, app, library, service. `/build` enforces TDD, runs tests/typecheck/lint, commits per task.
- `generic` — doc, deck, site, design, content artifact. `/build` produces the artifact; `/review` checks PRD acceptance criteria.

Record it in PRD §1.0.

## Step 3a — Frontend stack (software only) — BLOCKING

Recommend the latest stable choice for four rows, one line of rationale each: **framework**, **styling / UI**, **package manager**, **test runner**. Present as a table and **wait for explicit approval** — the user may swap any choice.

This is the only stack decision that blocks the PRD. F0 uses it for three things · the runnable shell · the warm preview · the component foundation (`${CLAUDE_PLUGIN_ROOT}/references/first-paint.md`).

## Step 3b — Backend stack — DEFERRED

Do NOT block on any of these · backend · database · auth · storage · payments · hosting · CI · observability. Write them into PRD §4.1 as `TBD` rows, and name the front-runner in the Rationale cell. The first `data-schema` task decides them, once the data model is real. Until then the adapter pattern feeds every component from fixtures (`${CLAUDE_PLUGIN_ROOT}/references/adapter-pattern.md`).

`generic` projects replace 3a and 3b with a format decision: docx | pptx | site | design file, plus target length and distribution channel.

## Step 4 — Generate

Read `references/prd-template.md` first. Fill its pre-pixel sections; deferred sections stay stubs until F1 ships.

**§7.1 is load-bearing** — each feature becomes one change folder with a layer-tagged `tasks.md`:

- One vertical slice per feature, buildable in one focused session.
- One acceptance criterion each: testable (software), observable (generic).
- Ordered so dependencies resolve in sequence. IDs `F1`, `F2`, … in priority order.
- F1 is the thinnest slice that renders one screen from fixture data. Auth, onboarding, and settings go to F2+.

## Step 5 — Write it

`mkdir -p .do-it/specs`, then write `.do-it/specs/prd.md` in the project root (current working directory) — never the plugin folder. Ask before overwriting an existing `prd.md`.

## Step 6 — Hand off

> PRD saved to `.do-it/specs/prd.md`. Next: run `/grill` to challenge it before anyone writes code.

## Anti-patterns

- ❌ Crawling off the entry URL's origin.
- ❌ A recon subagent writing any file, least of all under `.do-it/`.
- ❌ Running recon on the description case. There is nothing to read.
- ❌ Presenting `claimed` or `inferred` features to the user as if they were `observed`.
- ❌ A second recon round. One band, then the human corrects it.
