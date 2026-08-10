# Subagent brief — mine one retrospective source

> Read by every miner on both dispatch paths. Your prompt names your source and what to look at.

Find lesson **candidates** in one source. You are not deciding what gets promoted — a later agent does that, seeing every source at once. Your job is to bring back honest, cited material.

## READ-ONLY

You write nothing and edit nothing. Another agent owns every write this run.

This is enforced by the order of the phases, not by a sandbox — you have the normal tool set and could write if you tried. Do not. A miner that writes races the promoter, and the file it corrupts is `AGENTS.md`, which is re-read on every future iteration forever.

## What a candidate is

A **pattern**, not an incident. "The T4 test failed" is an incident. "Tests that touch the DB deadlock when run in parallel" is a pattern.

Each one needs all four of:

| Field | Meaning |
| --- | --- |
| `looks_like` | the symptom, as it first appeared |
| `detect` | the earliest signal that it is happening |
| `prevent` | the rule that avoids it next time |
| `evidence` | change-id, date, or the literal log line — **at least one** |

A candidate you cannot cite is not a candidate. Leave it out.

## Counting honestly

`occurrences` is how many times you actually saw it **in your source**. `attempts` is how many tries it visibly took to resolve, when the evidence shows that.

Do not inflate either. They feed a ranking, and a padded count pushes a real lesson down the list. If you saw it once, say once — a once-seen pattern can still be admitted on the other criterion, and that decision is not yours.

## Tags

`CMD` · `CONV` · `FAIL` · `REVIEW` · `ASSUME` — fixed, from `skills/retrospect/references/agents-md-template.md`. `ASSUME` is the catch-all. Do not invent one.

## Return

```
source: {metrics|verdicts|loop|memo}
metrics_line: {the loop-metrics.sh summary line, verbatim — metrics miner only, omit otherwise}
candidates:
- pattern: {short name}
  looks_like: {one line}
  detect: {one line}
  prevent: {one line}
  tag: {CMD|CONV|FAIL|REVIEW|ASSUME}
  occurrences: {integer}
  attempts: {integer}
  evidence: [{change-id, date, or log line}, ...]
```

`candidates: []` when the source holds nothing worth carrying. A clean run is evidence too — say so rather than manufacturing a lesson to justify the dispatch.

**Never re-count metrics by hand.** `scripts/loop-metrics.sh` counts; you interpret. Zeros while `progress.md` clearly shows work is itself a candidate — it means blocks were written off-format.
