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

Ask with `AskUserQuestion` if missing: **what to build** (a URL to clone/learn from, or a one-line description) and the **project name**. URL → `WebFetch` it. Description → ask 2–4 high-leverage questions first.

**Confidence rule.** Below 80% on any aspect — features, architecture, audience, tech — stop and ask. A wrong assumption here compounds across every iteration.

## Step 1 — Understand the product

**URL case.** One page is not a product. A landing page sells; the feature set lives in pricing tiers, docs, the changelog, and the help centre. §7.1 becomes every change folder's `tasks.md`, so building it out of hero copy is how a whole project inherits marketing language as its backlog.

Dispatch **one band** — up to 5 read-only `Task` subagents in a **single message** — over the entry URL and its obvious public surfaces: the product/landing page, pricing, docs, changelog or release notes, help centre. Fewer surfaces if the site plainly lacks them; never more than five.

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

That tag is what lets the human correct the inventory in seconds, and it makes a JS-heavy SPA's thin result **visible** instead of laundering marketing copy into §7.1 as fact.

**The command thread merges** — dedupe by slugified feature name, keep the strongest tag and every evidence URL. Plain code, no agent. Nothing is written by a subagent; `.do-it/specs/` stays single-writer.

One round. No frontier, no crawl, no second pass — the PRD is a small document the human corrects two steps later.

Then extract purpose, core features, user flows, UI patterns, integrations, content model. Present the summary with its tags, take corrections.

`Task` unavailable → a single `WebFetch` of the entry URL, exactly as before. Say once that the inventory covers one page.

**Description case.** No origin to read, so no recon band — skip it entirely. Probe instead: who the user is (one persona is enough for v1); the single most valuable thing this does for them; what existing products get *wrong*; the first thing a user does after signup.

## Step 2 — Declare `project_type` (REQUIRED)

- `software` — codebase, app, library, service. `/build` enforces TDD, runs tests/typecheck/lint, commits per task.
- `generic` — doc, deck, site, design, content artifact. `/build` produces the artifact; `/review` checks PRD acceptance criteria.

Record it in PRD §1.0.

## Step 3a — Frontend stack (software only) — BLOCKING

Recommend the latest stable choice for four rows, one line of rationale each: **framework**, **styling / UI**, **package manager**, **test runner**. Present as a table and **wait for explicit approval** — the user may swap any choice.

This is the only stack decision that blocks the PRD: F0 uses it for the runnable shell, warm preview, and component foundation (`${CLAUDE_PLUGIN_ROOT}/references/first-paint.md`).

## Step 3b — Backend stack — DEFERRED

Do NOT block on backend, database, auth, storage, payments, hosting, CI, or monitoring. Write them into PRD §4.1 as `TBD` rows, front-runner named in the Rationale cell. They are decided at the first `data-schema` task, when the data model is real; until then the adapter pattern feeds every component from fixtures (`${CLAUDE_PLUGIN_ROOT}/references/adapter-pattern.md`).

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

> PRD saved to `.do-it/specs/prd.md`. Next: run `/grill` to challenge it before any code is written.

## Anti-patterns

- ❌ Crawling off the entry URL's origin.
- ❌ A recon subagent writing any file, least of all under `.do-it/`.
- ❌ Running recon on the description case. There is nothing to read.
- ❌ Presenting `claimed` or `inferred` features to the user as if they were `observed`.
- ❌ A second recon round. One band, then the human corrects it.
