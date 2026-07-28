# PRD Template (Do-it)

Use this template structure when generating the final PRD. Fill every section. Adapt headings to the specific product — remove sections that genuinely don't apply, but err on the side of inclusion.

The PRD is read by every later step of the loop, so be explicit and unambiguous.

---

## Template Structure

````markdown
# PRD: {Project Name}

> {One-line summary}
> Generated on: {date}

---

## 1.0 Project Metadata

This block becomes `.do-it/specs/_meta.json`. Full schema reference: `${CLAUDE_PLUGIN_ROOT}/references/meta-schema.md`.

```yaml
# Identity
project_type: software           # software | generic
project_name: {Project Name}
branch_name: feature/{slug}       # software projects: git branch the loop uses
loop_mode: interactive            # interactive | autonomous (informational)

# Designer-led mode
frontend_first: true              # UI-first review gate per feature
platforms: [web, rn-expo]         # web | website | rn-expo | native-ios | native-android
gate_strictness: per-feature      # strict | per-feature | soft

# Tooling (build-loop reads these to run the right commands)
package_manager: pnpm             # npm | pnpm | yarn | bun | uv | poetry | cargo | go
test_runner: vitest               # vitest | jest | playwright | pytest | go-test | swift-test | gradle-test
typecheck_cmd: "pnpm typecheck"
lint_cmd:      "pnpm lint"
test_cmd:      "pnpm test --run"
dev_cmd:       "pnpm dev"
build_cmd:     "pnpm build"

# Git workflow
commit_convention: conventional   # conventional | gitmoji | freeform
production_branch: main
use_worktrees:     false          # true → each change runs in .worktrees/<change-id>/

# Cadence — how often judgment runs (the MVP-speed dials)
review_cadence: per-feature       # per-feature (fast, default) | per-task | off
wiki_cadence:   per-feature       # per-feature (default) | per-task | off
ui_verify:      auto              # auto | argent | playwright | manual | none
security_scan:  true              # deterministic diff scan on every task

# Loop behavior
max_iterations_default: 20
subagent_concurrency:   4

# Adapter pattern paths
data_source_env:    VITE_DATA_SOURCE
mock_data_dir:      src/data
test_fixtures_dir:  src/test/fixtures
hooks_dir:          src/hooks
```

**Why fill these in upfront?** Each unset field means the build-loop has to *infer* on every iteration — wasted tokens, occasional wrong guesses. Setting them once at PRD time saves N×iteration_count tokens across the project.

**The cadence block is where MVP speed comes from.** At the defaults, LLM review and the `docs/` pass run **once per feature**, not once per task — an 8-task feature costs 8 build subagents + 2 reviewers + 1 wiki + 1 retrospective instead of 32 reviewers + 8 wiki passes. Every task still gets the Iron Law, a full typecheck/lint/test run, and a credential scan; those are mechanical and free. Only flip `review_cadence: per-task` when the project is genuinely high-risk throughout (auth, payments, migrations) — for a single risky task, run `/do-it:review <change-id>/<task-id>` by hand instead.

**Required minimum:** `project_type`, `project_name`. Everything else has documented defaults in `meta-schema.md`.

**`frontend_first: true`** turns on the per-feature UI-first review gate. See `${CLAUDE_PLUGIN_ROOT}/references/layer-ordering.md`.
**`use_worktrees: true`** isolates each open change in `.worktrees/<change-id>/`. See `${CLAUDE_PLUGIN_ROOT}/skills/worktrees/SKILL.md`.

---

## 1. Product Vision & Overview

### 1.1 Problem Statement
What problem does this solve? Why does it exist? Who suffers today and how?

### 1.2 Product Vision
One paragraph. What is the goal of building this?

### 1.3 Target Audience
2-4 user personas with brief descriptions.

### 1.4 Success Metrics
| Metric | Target | Measurement Method |
| ------ | ------ | ------------------ |
| ...    | ...    | ...                |

---

## 2. User Stories & Personas

### 2.1 User Personas
For each persona:
- **Name & Role** — archetype description
- **Goals** — what they want to achieve
- **Pain Points** — what frustrates them today
- **Key Actions** — primary things they do in the product

### 2.2 User Stories
Group by persona. Format: *"As a {persona}, I want to {action} so that {benefit}."*
Prioritize with MoSCoW labels: **Must Have**, **Should Have**, **Could Have**, **Won't Have (v1)**.

---

## 3. Features Breakdown

### 3.1 Feature Map
| #   | Feature | Priority    | Complexity | Description |
| --- | ------- | ----------- | ---------- | ----------- |
| F1  | ...     | Must Have   | Medium     | ...         |

### 3.2 Detailed Feature Specs
For each Must Have and Should Have feature:
- **Description** — what it does
- **User flow** — step-by-step
- **Acceptance criteria** — testable conditions (used directly by `/review`)
- **Edge cases**
- **Dependencies**

---

## 4. Technical Architecture *(software projects)*

### 4.1 Tech Stack
| Layer    | Technology | Version | Rationale |
| -------- | ---------- | ------- | --------- |

### 4.2 System Architecture
Mermaid diagram of high-level architecture:
```mermaid
graph TD
    A[Client] --> B[Frontend]
    B --> C[API]
    C --> D[Database]
```

### 4.3 Data Model
```mermaid
erDiagram
    USER ||--o{ PROJECT : owns
```

### 4.4 API Design
| Method | Endpoint | Description | Auth Required |
| ------ | -------- | ----------- | ------------- |

### 4.5 Third-Party Integrations
| Service | Purpose | Integration Method |
| ------- | ------- | ------------------ |

---

## 4G. Deliverable Specification *(generic projects — use INSTEAD of section 4)*

### 4G.1 Format & Tooling
What format is the final deliverable (markdown, docx, pptx, html, figma file)? What tools produce it?

### 4G.2 Structure
Outline of the deliverable's structure — sections, slides, pages, chapters.

### 4G.3 Source Material
What inputs does the build need (research, brand assets, existing content)? Where do they live?

### 4G.4 Style & Voice
Brand voice, tone, formatting conventions, design system references.

---

## 5. UI/UX Guidelines *(software with UI)*

### 5.1 Design Principles
3-5 guiding principles.

### 5.2 Key Screens
Main screens/pages with purpose and layout.

### 5.3 Navigation Structure
Pattern (sidebar, top nav, tabs).

### 5.4 Responsive Strategy
How it adapts across breakpoints.

---

## 6. MVP Scope

### 6.1 MVP Feature Set
v1.0 features. Draw a clear line.

### 6.2 Out of Scope (v1)
Explicitly NOT in MVP.

### 6.3 MVP Acceptance Criteria
What must be true to call the MVP complete? These become the loop's `<promise>COMPLETE</promise>` test.

---

## 7. Development Roadmap

### 7.1 Features *(this section is what `/do-it:build` decomposes into change folders)*

List each feature as a vertical slice — one piece of user value. Each feature becomes one `.do-it/changes/<YYYY-MM-DD>-<F-id>-<slug>/` folder on first build.

| Feature ID | Title | Priority | Layers hint | Dependencies |
| ---------- | ----- | -------- | ----------- | ------------ |
| F1         | ...   | Must     | ui-types, ui-fixtures, ui-component, ui-wire, data-schema, wire-api, wire-swap | — |
| F2         | ...   | Must     | (default — leave blank to let /do-it:build infer) | F1 |

**Layer tags** (used by `/do-it:build` to order tasks and place the UI-first gate):

- `ui-types` — TypeScript types + hook signatures
- `ui-fixtures` — hardcoded sample data conforming to the types
- `ui-component` — React/RN/SwiftUI/Compose components using the hook
- `ui-wire` — routing/navigation glue (still uses fixtures)
- `data-schema` — DB migration / schema
- `wire-api` — real API endpoint
- `wire-swap` — flip the hook from fixtures to api
- `logic` — business logic that isn't UI or data layer

If `frontend_first: true`, the gate is inserted automatically between the last `ui-*` and the first non-`ui-*` task. See `${CLAUDE_PLUGIN_ROOT}/references/adapter-pattern.md` and `${CLAUDE_PLUGIN_ROOT}/references/layer-ordering.md`.

For each feature, expand:

#### F1: {Title}
- **What** — one-sentence outcome
- **Acceptance** — bullet list of conditions (testable, become `/do-it:review`'s checklist)
- **Out of scope** — explicit non-goals for this feature
- **Notes** — anything the builder needs to know
- **Layers** — (optional override of the hint in the table above)

### 7.2 Dependencies & Risks
| Risk | Likelihood | Impact | Mitigation |
| ---- | ---------- | ------ | ---------- |

---

## 8. Non-Functional Requirements *(software)*

### 8.1 Performance — page load, API response, concurrent users
### 8.2 Security — auth/authz, encryption, OWASP top 10
### 8.3 Scalability — horizontal/vertical, DB, caching
### 8.4 Accessibility — WCAG target
### 8.5 Internationalization — i18n requirements

---

## 9. Analytics & Monitoring *(software)*

### 9.1 Key Events to Track
### 9.2 Monitoring & Alerting

---

## 10. Open Questions

The grill step turns ambiguity into entries here. Each must be resolved before the dependent story can be built.

| #   | Question | Owner | Status |
| --- | -------- | ----- | ------ |
| 1   | ...      | ...   | Open   |

````

---

## Writing Guidelines

- Write in clear, direct language.
- Use tables for structured comparisons.
- Include Mermaid diagrams for architecture and data models.
- Be specific — avoid vague language like "good performance" without numbers.
- Every feature should have acceptance criteria — they will be tested literally.
- Every tech choice should have a rationale.
- Mark assumptions explicitly.
- Use MoSCoW prioritization consistently.
- **Section 7.1 Stories is the most important section** — each entry becomes a change folder with its own layer-tagged `tasks.md`. Each story must be vertical-slice sized (one context window, one commit).
