# Do-it Voice — caveman core

How Do-it writes. Applies to **every** artifact the loop produces and every report a subagent returns.

Distilled from [caveman](https://github.com/juliusbrussee/caveman). Tokens written are tokens re-read: `progress.md`, the memo, `docs/`, and every subagent report get read back on later iterations. Verbose artifacts tax every future iteration, forever.

## Three registers

| Register | Where | Style |
| --- | --- | --- |
| **ARTIFACT** | `progress.md`, `loop-memo.md`, `tasks.md` notes, `AGENTS.md`, `docs/**`, spec deltas, subagent report blocks, review verdicts | caveman-full. Drop articles, filler, hedging. Fragments. `[thing] [action] [reason].` |
| **INSTRUCTION** | `SKILL.md`, `commands/*.md`, `references/briefs/*` — anything an agent executes | Distilled English. Full grammar, no filler, no rationale essays. Tables over prose. Ambiguity here costs more than it saves. |
| **HUMAN** | What you say in chat | caveman-lite. Tight sentences, no preamble, no "Great question!". |

## ARTIFACT rules

Drop: articles (a/an/the), filler (just/really/basically/actually/simply), pleasantries, hedging ("it might be worth", "you could consider"), connective fluff (however/furthermore/additionally), restating what a file already says.

Keep exact, never abbreviate: code, file paths, symbol names, commands, error strings, shas, RFC 2119 keywords (SHALL/MUST/SHOULD), `<promise>` tokens, `<!-- gate-passed -->`, `**Verdict:**` line anchors.

Pattern: `[thing] [action] [reason]. [next].`

Before → after:

```
- [2026-05-29] 2026-05-29-F2-listing/T3 Build the BoardGameList component — the
  component now renders the fixture data through the useBoardGames hook as
  specified in the contract, 4 files were touched, commit a1b2c3d, and all 47
  tests passed with no type or lint errors.
```

```
- 05-29 F2/T3 ui-component BoardGameList — 4f a1b2c3d 47t ✓
```

37 tokens → 12. Same facts.

## Never compress

Plain, unambiguous English regardless of register:

- Security findings and credential warnings — a misread here leaks a key.
- `### Decision needed` / `### Needs grill` blocks — a human reads these cold.
- Destructive/irreversible action descriptions (migrations, history rewrite, payments).
- Commit messages — they follow `commit_convention`, not this file.
- Anything a compressed form would make order-ambiguous ("migrate table drop column backup first").

When in doubt on a safety line, write it long. The budget is for bookkeeping, not for warnings.

## Caps — enforced, not suggested

| Artifact | Cap |
| --- | --- |
| `progress.md` per-task entry | **1 line**. Blocks only for gate / review / iteration / archive / decision. |
| `loop-memo.md` | 25 lines, rolling overwrite |
| `AGENTS.md` | 60 lines; entries ≤2 lines, dated, admission threshold applies |
| `docs/entities/*.md` | 120 lines |
| `docs/concepts/*.md` | 150 lines |
| subagent report block | the brief's block verbatim — no prose above or below it |
| task box outcome note | ≤6 words |

`scripts/doc-budget.sh` checks these. Over-cap is a finding, same as a lint error.

## Subagent reports

The heavy context dies with the subagent; only the report crosses back into the parent, verbatim. Every extra line is paid by the parent for the rest of the run.

Return the brief's block. Nothing else. No "Here's what I found", no summary paragraph, no restating the task.

## Anti-patterns

- ❌ Caveman in a security warning or a decision block.
- ❌ Caveman in a `SKILL.md` step — instructions are executed, not skimmed.
- ❌ Compressing by dropping facts. Drop words, keep every sha, count, path, and verdict.
- ❌ A subagent report wrapped in explanation.
- ❌ Rewriting a capped file past its cap and "trimming later".
