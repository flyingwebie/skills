# PRD Template (Do-it)

Structure for the generated PRD. **Fill the pre-pixel sections. Deferred sections are stubs until F1 ships** — heading plus one line naming what resolves it, nothing more. Adapt headings to the product; drop a section only when it genuinely cannot apply. Every later step of the loop reads this document, so be explicit and unambiguous.

````markdown
# PRD: {Project Name}

> {One-line summary}
> Generated on: {date}

---

## 1.0 Project Metadata

This block becomes `.do-it/specs/_meta.json`. Full schema, defaults, validators: `${CLAUDE_PLUGIN_ROOT}/references/meta-schema.md`.

```yaml
# Identity
project_type: software           # software | generic
project_name: {Project Name}
branch_name: feature/{slug}
loop_mode: interactive           # interactive | autonomous (informational)

# Designer-led mode
frontend_first: true             # UI-first review gate per feature
platforms: [web, rn-expo]        # web | website | rn-expo | native-ios | native-android
gate_strictness: per-feature     # strict | per-feature | soft

# First paint
first_paint: true                # F0 scaffold + warm preview before F1
preview_url: http://localhost:5173

# Tooling
package_manager: pnpm
test_runner: vitest
typecheck_cmd: "pnpm typecheck"
lint_cmd:      "pnpm lint"
test_cmd:      "pnpm test --run"
dev_cmd:       "pnpm dev"        # the warm preview command
build_cmd:     "pnpm build"

# Git workflow
commit_convention: conventional  # conventional | gitmoji | freeform
production_branch: main
use_worktrees:     false

# Cadence
review_cadence: per-feature      # per-feature | per-task | off
wiki_cadence:   per-feature      # per-feature | per-task | off
ui_verify:      auto             # auto | argent | playwright | manual | none
security_scan:  true

# Loop behavior
max_iterations_default: 20
subagent_concurrency:   4

# Adapter pattern paths
data_source_env:    VITE_DATA_SOURCE
mock_data_dir:      src/data
test_fixtures_dir:  src/test/fixtures
hooks_dir:          src/hooks
```

**Required minimum:** `project_type`, `project_name`. Every other field has a documented default, and setting it here stops the loop re-inferring it every iteration.

---

## 1. Product Vision & Overview

- **1.1 Problem Statement** — what it solves; who suffers today, and how.
- **1.2 Product Vision** — one paragraph on the goal of building this.
- **1.3 Target Audience** — 2-4 personas, brief.
- **1.4 Success Metrics** *(deferred — fill after F1 ships and there is something to measure)*

---

## 2. User Stories & Personas

- **2.1 Personas** — per persona: name & role, goals, pain points, key actions.
- **2.2 User Stories** — grouped by persona. *"As a {persona}, I want to {action} so that {benefit}."* MoSCoW: Must / Should / Could / Won't (v1).

---

## 3. Features Breakdown

### 3.1 Feature Map
| #   | Feature | Priority  | Complexity | Description |
| --- | ------- | --------- | ---------- | ----------- |
| F1  | ...     | Must Have | Medium     | ...         |

### 3.2 Detailed Feature Specs
Per Must and Should feature: description, user flow, **acceptance criteria** (used directly by `/review`), edge cases, dependencies.

---

## 4. Technical Architecture *(software projects)*

### 4.1 Tech Stack
Frontend rows are decided now. Backend, database, auth, storage, payments and hosting stay `TBD` until the first `data-schema` task.

| Layer | Technology | Version | Rationale |
| ----- | ---------- | ------- | --------- |
| Framework | ... | ... | ... |
| Styling / UI | ... | ... | ... |
| Package manager | ... | ... | ... |
| Test runner | ... | ... | ... |
| Backend / Database / Auth | TBD | — | front-runner: ... |

### 4.2 System Architecture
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

### 4.4 API Design *(deferred — fill at the first `wire-api` task)*

### 4.5 Third-Party Integrations *(deferred — fill when a feature actually needs one)*

---

## 4G. Deliverable Specification *(generic projects — use INSTEAD of section 4)*

- **4G.1 Format & Tooling** — final format (markdown, docx, pptx, html, figma) and the tools that produce it.
- **4G.2 Structure** — sections, slides, pages, chapters.
- **4G.3 Source Material** — inputs the build needs (research, brand assets, existing content) and where they live.
- **4G.4 Style & Voice** — brand voice, tone, formatting conventions, design system references.

---

## 5. UI/UX Guidelines *(software with UI)*

- **5.1 Design Principles** — 3-5 of them.
- **5.2 Key Screens** — purpose and layout of each.
- **5.3 Navigation** — sidebar, top nav, tabs.
- **5.4 Responsive Strategy** — how it adapts across breakpoints.

---

## 6. MVP Scope

- **6.1 MVP Feature Set** — v1.0 features. Draw a clear line.
- **6.2 Out of Scope (v1)** — explicitly NOT in the MVP.
- **6.3 MVP Acceptance Criteria** — what must be true to call the MVP complete. These become the loop's `<promise>COMPLETE</promise>` test.

---

## 7. Development Roadmap

### 7.1 Features *(this section is what `/do-it:build` decomposes into change folders)*

Each feature is one vertical slice of user value, and becomes one `.do-it/changes/<YYYY-MM-DD>-<F-id>-<slug>/` folder on first build.

**F1 RULE:** F1 MUST be the thinnest slice that renders one screen from fixture data — `ui-types`, `ui-fixtures`, `ui-component`, `ui-wire`, no backend layers. Push auth, onboarding, and settings to F2+.

| Feature ID | Title | Priority | Layers hint | Dependencies |
| ---------- | ----- | -------- | ----------- | ------------ |
| F1         | ...   | Must     | ui-types, ui-fixtures, ui-component, ui-wire | — |
| F2         | ...   | Must     | (blank → `/do-it:build` infers) | F1 |

Layer tags and where the UI-first gate lands: `${CLAUDE_PLUGIN_ROOT}/references/layer-ordering.md`. The swap mechanism: `${CLAUDE_PLUGIN_ROOT}/references/adapter-pattern.md`.

For each feature, expand:

#### F1: {Title}
- **What** — one-sentence outcome
- **Acceptance** — testable conditions, become `/do-it:review`'s checklist
- **Out of scope** — explicit non-goals for this feature
- **Notes** — anything the builder needs to know
- **Layers** — optional override of the table hint

### 7.2 Dependencies & Risks *(deferred — fill at the first feature review)*

---

## 8. Non-Functional Requirements *(software — deferred until F1 ships)*

Performance, security, scalability, accessibility target, i18n. Stub the headings; numbers come once there is a running app to measure.

---

## 9. Analytics & Monitoring *(software — deferred until F1 ships)*

Key events, monitoring, alerting.

---

## 10. Open Questions

The grill turns ambiguity into entries here. Each must be resolved before the dependent feature is built.

| #   | Question | Owner | Status |
| --- | -------- | ----- | ------ |
| 1   | ...      | ...   | Open   |

````

---

## Writing Guidelines

- Clear, direct language. Tables for comparisons, Mermaid for architecture and data models.
- Be specific — no "good performance" without a number. Mark assumptions explicitly.
- Every feature gets acceptance criteria; they are tested literally. Every non-`TBD` tech choice gets a rationale.
- **§7.1 is the most important section.** Each entry becomes a change folder with its own layer-tagged `tasks.md`, so each must be vertical-slice sized: one context window, one commit per task.
