---
name: loop-runner
description: >
  Set up and explain the autonomous Ralph loop — a shell script that re-invokes
  Claude with the project's iteration contract until either all stories pass
  or max iterations is hit. Triggered by /ralph. Adapted from snarktank/ralph
  (the canonical Ralph Wiggum loop implementation).
version: 0.1.0
---

# Loop Runner — autonomous loop setup

The interactive commands (`/build`, `/review`, `/iterate`) are great for steering. The Ralph loop is for **walking away**. It runs `claude --print` repeatedly with a fresh context each time, until the model emits a literal `<promise>COMPLETE</promise>` or the iteration ceiling is hit.

This is **not** a daemon. It's a deliberately simple bash loop, lifted from snarktank/ralph. Fresh context per iteration is the whole point — it's what stops context rot from compounding across long runs.

## What this skill does

1. Verifies the project is ready for the loop.
2. Writes `.do-it/doit.sh` (the runner) and `.do-it/PROMPT.md` (the iteration contract) from this skill's `scripts/` templates.
3. Tells the user the exact command to run.

This skill does **not** start the loop itself. The loop must run **outside** the Claude session so each iteration is a separate CLI process.

## Process

### Step 1: Preflight

Check that the project is ready. Refuse to set up the loop if any of these are missing:

- `.do-it/prd.md` exists and parses (§1.0 has `project_type`).
- `.do-it/plan.json` exists with at least one story.
- For software projects: the `branch_name` from the PRD exists as a git branch, or the user has explicitly approved creating it.
- §10 of the PRD has no open questions that block currently-pending stories.

If any check fails, list what's missing and tell the user how to fix it. Don't proceed.

### Step 2: Resolve max iterations

Default: **20**. If the user passed an argument to `/ralph`, use that. Refuse values >100 (sanity ceiling).

### Step 3: Materialize the runner

Copy `scripts/doit.sh` from this skill's directory to `.do-it/doit.sh` in the project root. Make it executable (`chmod +x`).

Substitute `{MAX_ITERATIONS}` in the script with the resolved value.

### Step 4: Materialize the PROMPT contract

Copy `scripts/PROMPT.md` from this skill's directory to `.do-it/PROMPT.md`.

Substitute these placeholders (read them from `plan.json` and the PRD):

- `{PROJECT_NAME}`
- `{PROJECT_TYPE}` — `software` or `generic`
- `{BRANCH_NAME}` — for software projects
- `{CWD}` — the absolute path of the project root

### Step 5: Brief the user

Output exactly this block:

````
Ralph loop ready. Files written:
- .do-it/doit.sh  — the runner (chmod +x'd)
- .do-it/PROMPT.md — the iteration contract

Review .do-it/PROMPT.md before launching. It instructs the model to:
1. Read .do-it/prd.md, .do-it/plan.json, .do-it/progress.md, AGENTS.md.
2. Pick the next passes:false story (priority order, dependencies respected).
3. Build it under the build-loop skill discipline.
4. Update plan.json (passes:true), append progress.md, update AGENTS.md if reusable.
5. Run /review-equivalent: two fresh-subagent reviews.
6. If verdict is REVISE, apply the iterate-fix discipline before exiting.
7. If all stories pass, emit <promise>COMPLETE</promise>.

To start:

    bash .do-it/doit.sh

The runner stops automatically on <promise>COMPLETE</promise> or after {MAX_ITERATIONS} iterations.

Watch progress in another terminal:

    tail -f .do-it/progress.md

The script uses --dangerously-skip-permissions to run unattended. The model is operating on your repo with file write, git, and shell access. The .do-it/PROMPT.md is the *only* place that constrains its behavior — review it.
````

### Step 6: Do not auto-launch

**Never** run the loop via Bash from inside the Claude session. Two reasons:

1. The loop would run *inside* the current session's context, defeating the fresh-context point.
2. `--dangerously-skip-permissions` requires the user's explicit, separate action — they need to look at the script before launching.

## How the runner works (for users who want to know)

Lifted directly from snarktank/ralph:

```bash
for i in $(seq 1 $MAX_ITERATIONS); do
    OUTPUT=$(claude --dangerously-skip-permissions --print < .do-it/PROMPT.md 2>&1 | tee /dev/stderr) || true
    if echo "$OUTPUT" | grep -q "<promise>COMPLETE</promise>"; then
        exit 0
    fi
    sleep 2
done
exit 1
```

Key properties:

- **Fresh context every iteration** — each `claude --print` is a new process. The only memory carried forward is `.do-it/plan.json`, `.do-it/progress.md`, `AGENTS.md`, and git history.
- **`|| true`** — one failed iteration doesn't kill the loop.
- **`grep -q "<promise>COMPLETE</promise>"`** — the literal string is the only "done" signal. Ungame-able.
- **Hard ceiling** — `MAX_ITERATIONS` is the only exit other than the stop token. No `while true`.
- **`sleep 2`** — keeps load reasonable.

## Optional hardening (frankbria/ralph-claude-code style)

Not enabled by default. If the user asks, this skill can also write:

- `.do-it/.last-branch` for branch-change archival
- `.do-it/archive/YYYY-MM-DD-{branch}/` rotation when `branchName` changes
- Per-hour rate-limit checking
- A circuit breaker that stops on N consecutive no-progress iterations (compares git diff between iterations)

Suggest these to the user only if they're running long autonomous sessions (>30 iterations) or doing branch-heavy work.

## Stop signal contract

The build-loop and review-work skills are responsible for emitting `<promise>COMPLETE</promise>` when (and only when) every story in `plan.json` has `passes: true`. The runner doesn't compute this — it just greps. The Ralph loop's discipline is entirely encoded in `.do-it/PROMPT.md`.

This means **the prompt is the program**. Treat changes to `.do-it/PROMPT.md` as code changes — diff them, review them, test them on a low-iteration run first.

## Anti-patterns

- ❌ Running `.do-it/doit.sh` from inside the Claude session. Defeats the fresh-context point.
- ❌ Letting the loop run without first reviewing `.do-it/PROMPT.md`.
- ❌ Editing the runner to remove the iteration ceiling.
- ❌ Editing PROMPT.md to remove the stop-token requirement.
- ❌ Using the loop on a project with no `.do-it/plan.json`. It has nothing to iterate over.
