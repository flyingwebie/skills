# Loop memo — `.do-it/loop-memo.md`

The loop's working memory. Run N reads what runs 1 to N-1 did, tried, and ruled out. It does not derive that from the disk again. **Rolling overwrite, with a hard cap of 25 lines.** `progress.md` stays the append-only history.

The loop reads this file first each iteration, and rewrites it once after each completed band. Every line here is a RECORD (`references/voice.md`) · data, not English · no prose.

Rules:

- The **loop thread only** writes it. A build subagent never touches it. A retrospect the user asks for may prune promoted `failed:` bullets at an archive barrier.
- Apply every report in the band, then rewrite once. Also rewrite immediately before any turn end or PAUSE.
- Read **first**, before anything else.
- Keep caps by pruning oldest. Durable `failed:` lessons stay here until an explicit or enabled retrospective promotes them.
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
