# Loop memo template — `.do-it/loop-memo.md`

The loop's working memory: run N reads what runs 1..N-1 did, tried, and ruled out — without re-deriving it from the whole disk. This file is a **rolling overwrite with a hard cap of 80 lines** (one screen); `progress.md` stays the append-only history.

Rules (enforced by the contract and build-loop Step 6):

- Written by the **loop thread only** — never by build subagents.
- Updated at the end of **every task cycle**, and immediately before any turn end or PAUSE.
- Read **first** each iteration — before `docs/index.md` and everything else.
- Sections keep their caps by pruning the oldest bullets; durable "Tried & failed" lessons get promoted to `AGENTS.md` by `/do-it:retrospect`, then deleted here.
- If the file is missing, create it from this template on the first update.

```markdown
---
updated: <UTC ISO-8601>
iteration: <n>
head: <short sha, or "-">
current: <change-id>/<task-id, or "-">
---

## Now
<!-- 1-3 lines: what I'm doing and why -->

## Recently done
<!-- max 10 bullets, one per task, newest first:
     "F2/T3 ui-component PASS (1 revise: <5-word cause>)" — prune oldest -->

## Tried & failed
<!-- max 8 bullets: approach → why it failed → do instead.
     Promoted to AGENTS.md at retrospect, then deleted here. -->

## Open questions / blocked
<!-- awaiting grill/decision; empty when none -->

## Next up
<!-- 1-3 bullets -->
```
