# Loop memo — `.do-it/loop-memo.md`

The loop's working memory: run N reads what runs 1..N-1 did, tried, and ruled out, without re-deriving it from disk. **Rolling overwrite, hard cap 25 lines.** `progress.md` stays the append-only history.

This file is read first every iteration *and* rewritten every task cycle — it is paid twice per task. Caveman register (`references/voice.md`): fragments, no articles, no prose.

Rules:

- Written by the **loop thread only**; build subagents never touch it. The retrospect subagent is the one exception — it runs at an archive barrier, alone, and deletes the `failed:` bullets it promoted to `AGENTS.md`.
- Rewritten at the end of every task cycle, and immediately before any turn end or PAUSE. A turn ending without a current memo is incomplete.
- Read **first**, before anything else.
- Keep caps by pruning oldest. Durable `failed:` lessons get promoted to `AGENTS.md` by `/do-it:retrospect`, then deleted here.
- Missing → create from this template on the first update.

```markdown
---
updated: <UTC ISO-8601>
iter: <n>
head: <short sha>
current: <change-id>/<task-id>
---

now: <1 line — what I'm doing, why>

done:            # max 6, newest first, one line each
- F2/T3 ui-component List — a1b2c3d, shot ok
- F2/T2 ui-fixtures — b2c3d4e

failed:          # max 5. approach → why → do instead
- vitest jsdom for RN — no native mocks → use jest-expo

open:            # blocked / awaiting decision. empty when none
next:
- F2/T4 ui-wire /games
```

Anything longer than one line belongs in `progress.md` or `AGENTS.md`, not here.

`scripts/doc-budget.sh` enforces the cap.
