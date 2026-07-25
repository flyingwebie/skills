---
name: prd-generator
description: >
  Use when the user wants to start a new project from a PRD. Triggers include
  "create a PRD", "write product requirements", "build a product spec",
  "clone a product", "replicate a product", "generate a PRD for", or any
  /prd command in the Do-it plugin. Produces .do-it/specs/prd.md as the
  foundation document for the rest of the loop.
version: 0.2.0
---

# PRD Generator — the foundation of the loop

Generate a Product Requirements Document that the rest of the Do-it (`/grill`, `/build`, `/review`, `/iterate`, `/ralph`) will build against. This is the single most load‑bearing artifact in the workflow — every later step reads it.

Adapted from the standalone `prd-builder` skill, with three additions specific to the loop:

1. A required `project_type` field (`software` | `generic`) that downstream skills branch on.
2. Output location is `.do-it/specs/prd.md` in the project root, not a generic outputs folder.
3. Features/stories are written so each maps cleanly to one change folder under `.do-it/changes/` (build-loop Step 2 bootstraps one per Must/Should feature).

## Required Inputs

Collect these from the user before starting. If either is missing, ask for it via `AskUserQuestion`:

1. **What to build** — either a URL of an existing product to clone/learn from, OR a one‑line description of what the user wants to build.
2. **Project name** — what the user wants to call it.

If the user gave a URL, **use WebFetch** to actually fetch it. If they gave a description, ask 2–4 high‑leverage clarifying questions before you propose anything.

## Confidence rule

If confidence drops below 80% on any aspect — features, architecture, audience, tech choices — **stop and ask**. Do not guess. The PRD is load‑bearing; a wrong assumption here compounds across every loop iteration.

## Workflow

### Step 1 — Product analysis (URL case) OR Concept exploration (description case)

**URL case.** WebFetch the URL. Extract:

- Product purpose — what problem it solves, who it's for
- Core features — primary functionality
- User flows — signup, main actions, settings
- UI patterns — layout, navigation, responsive behavior
- Integrations — payment, auth, analytics, APIs
- Content model — entities (users, posts, projects)

Present findings as a structured summary, ask the user to correct or expand, then move on.

**Description case.** Probe the idea with `AskUserQuestion`:

- Who is the user? (one persona is fine for v1)
- What is the single most valuable thing this product does for them?
- What does an existing product in the space get *wrong*? (anchors differentiation)
- What's the "first thing the user does after signup"? (anchors the MVP)

### Step 2 — Declare project type (REQUIRED)

Ask the user — or infer from context and confirm:

| Type      | What it means                                   | What it triggers downstream                                     |
| --------- | ----------------------------------------------- | --------------------------------------------------------------- |
| `software`| Codebase, app, library, service.                | `/build` enforces TDD. Tests/typecheck/lint run. Git commits.   |
| `generic` | Doc, deck, site, design, content artifact.      | `/build` produces the artifact. `/review` checks PRD criteria.  |

Record this in the PRD as `project_type: software` (or `generic`) in section 1.0.

### Step 3 — Tech stack recommendation (software only — skip for generic)

For software projects, recommend a modern, proven stack. For each layer suggest the latest stable choice and a one‑line rationale:

- Frontend (e.g., Next.js 15, Nuxt 4, SvelteKit 2, Remix, Astro)
- UI / styling (e.g., Tailwind CSS 4, shadcn/ui, Radix)
- Backend / API (e.g., Node.js + Hono, Go + Fiber, Python + FastAPI, Rails 8)
- Database (e.g., PostgreSQL + Drizzle, Supabase, Turso)
- Auth (e.g., Clerk, Auth.js v5, Supabase Auth, Lucia, BetterAuth)
- File storage, real‑time, payments, hosting, CI/CD, monitoring — only if relevant

Present as a table. **Wait for explicit approval.** The user may swap any choice. Do not generate the PRD until the stack is locked.

For `generic` projects, replace this step with a **format/medium decision**: docx vs pptx vs site vs design file, target length, distribution channel.

### Step 4 — Generate the PRD

Once project type and stack/format are locked, generate the full PRD using the template at `references/prd-template.md`. Read that file first.

**Decompose features into stories.** Section 6 ("MVP Scope") should list features in a form that maps 1:1 to the change folders `/do-it:build` bootstraps (one per Must/Should feature, each with a layer-tagged `tasks.md`):

- Each story is **one vertical slice** — implementable in one focused session.
- Each has a clear **acceptance criterion** (testable for software, observable for generic).
- Order them so dependencies resolve in sequence.
- Assign provisional IDs `S01`, `S02`, … in priority order.

### Step 5 — Write to `.do-it/specs/prd.md`

Save to `.do-it/specs/prd.md` in the **project root** (current working directory), not the plugin folder or session outputs.

```bash
mkdir -p .ralph
# write prd.md
```

If `.do-it/specs/prd.md` already exists, ask the user before overwriting.

### Step 6 — Hand off

Tell the user:

> PRD saved to `.do-it/specs/prd.md`. Next: run `/grill` to challenge it before any code is written. The grill catches gaps and contradictions while they're cheap to fix.

## Key principles

- **Analyze first, recommend second** — never suggest a stack without understanding the product.
- **Modern but proven** — latest stable of established tools, not bleeding‑edge.
- **User decides** — provide rationale; respect their choices.
- **Stories must be atomic** — if a story doesn't fit in one focused build iteration, split it.
- **Stop when unsure** — below 80% confidence, ask.
