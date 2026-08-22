# Do-it Voice — ASD-STE100

How Do-it writes. It applies to every artifact the loop produces. It applies to every report a subagent
returns. It applies to every sentence an agent says to the user.

The standard is [ASD-STE100 Simplified Technical English](https://www.asd-ste100.org/). It is the controlled
English of aircraft manuals. One word has one meaning. One sentence has one instruction. A tired reader, or a
reader in a hurry, still gets it right the first time.

Tokens written are tokens re-read. `progress.md`, the memo, `docs/`, and every subagent report come back on a
later iteration. A long artifact taxes every future iteration, forever. So Do-it writes two classes of text, and
only one of them is English.

## Two classes

| Class | Where | Rule |
| --- | --- | --- |
| **SENTENCE** | `SKILL.md`, `commands/*.md`, `references/**`, `docs/**`, `AGENTS.md`, the prose in `progress.md` blocks, spec text, review verdict text, and chat | Full ASD-STE100. See the rules below. |
| **RECORD** | The capped data lines · `progress.md` task line · `loop-memo.md` rows · `tasks.md` outcome note · `AGENTS.md` entry · every fixed report block a brief defines | Data, not English. STE does not apply. Keep the format its owner file defines. |

A RECORD is a row in a table that lost its borders. Do not add words to it, and do not make it a sentence.

```
- 05-29 F2/T3 ui-component BoardGameList — 4f a1b2c3d 47t ✓
```

That line is a RECORD. It stays as it is.

## SENTENCE rules

1. Use only the approved words. `references/ste-words.md` holds the substitution list.
2. Give each word one meaning and one part of speech. Do not write `screen` as a noun and as a verb.
3. Write in the active voice. `The guard stops the loop`, not `The loop is stopped by the guard`.
4. Use the imperative for an instruction. `Run the gate.`
5. Keep the articles. Write `the band`, not `band`.
6. Use the simple tenses only: simple present, simple past, simple future.
7. Do not use an `-ing` form as a verb. Write `Dispatch the band`, not `Dispatching the band`.
8. Write a maximum of 20 words in an instruction, and a maximum of 25 in a description.
9. Write one instruction in one sentence. Two instructions need two sentences.
10. Write a maximum of 6 sentences in a paragraph.
11. Use the same word for the same thing every time. A `band` is always a `band`.
12. Do not use an abbreviation the file does not define first.
13. Write the warning before the step, never after it.

Do not write: filler (`just`, `really`, `basically`, `simply`), hedging (`it might be worth`, `you could
consider`), a pleasantry, or a restatement of what a file already says.

Keep these exact. Never shorten one of them:

- code, a file path, a symbol name, a command, an error string, a sha
- an RFC 2119 keyword (SHALL, MUST, SHOULD)
- a `<promise>` token, `<!-- gate-passed -->`, the `**Verdict:**` line anchor

## Technical names

ASD-STE100 Rule 1.5 permits a technical name. Do-it declares these, and they are legal everywhere:

`band` · `change` · `delta` · `first paint` · `fixture` · `gate` · `grill` · `guard` · `layer` · `lens` ·
`memo` · `promise token` · `refuter` · `sidecar` · `task` · `worktree`

Every path, identifier, config key, command, sha, and error string is also a technical name.
`references/ste-words.md` § Technical verbs holds the verbs.

## Never compress, never shorten

Write these at full length, in plain STE sentences, whatever the budget says:

- A security finding and a credential warning. A misread here leaks a key.
- A `### Decision needed` block and a `### Needs grill` block. A human reads these cold.
- A description of a destructive or irreversible action (a migration, a history rewrite, a payment).
- A commit message. It follows `commit_convention`, not this file.
- Any text a short form would make ambiguous in order (`migrate table drop column backup first`).

When you are not sure about a safety line, write it long. The budget pays for bookkeeping, not for warnings.

## Caps — enforced, not suggested

| Artifact | Cap |
| --- | --- |
| `progress.md` per-task entry | **1 line**. A block is only for a gate, a review, an iteration, an archive, or a decision. |
| `loop-memo.md` | 25 lines, rolling overwrite |
| `AGENTS.md` | 60 lines; an entry is 2 lines or fewer, dated, and meets the admission threshold |
| `docs/entities/*.md` | 120 lines |
| `docs/concepts/*.md` | 150 lines |
| a subagent report block | the brief's block, exactly — no prose above it and none below it |
| a task box outcome note | 6 words or fewer |

`scripts/doc-budget.sh` checks these caps and calls `scripts/ste-check.sh` on the prose. An over-cap line is a
finding. An STE finding is a finding. Both count the same as a lint error.

## Subagent reports

The heavy context dies with the subagent. Only the report crosses back to the parent, exactly as written. The
parent pays for every extra line for the rest of the run.

Return the brief's block. Return nothing else. Do not write `Here is what I found`. Do not add a summary
paragraph. Do not restate the task.

## Check your own writing

```bash
"${CLAUDE_PLUGIN_ROOT}/scripts/ste-check.sh" <path>...
```

Exit 0 means clean. Exit 1 means the file has findings, and it prints one line for each.

## Anti-patterns

- ❌ A fragment where a sentence belongs. STE keeps the articles and the verb.
- ❌ A passive sentence. Name the actor.
- ❌ A sentence over 20 words in a step.
- ❌ Two instructions in one sentence.
- ❌ A non-approved word in prose when `ste-words.md` gives a replacement.
- ❌ A RECORD line rewritten as English. It is data, and a script reads it.
- ❌ A short form in a security warning or a decision block.
- ❌ A subagent report wrapped in explanation.
- ❌ A capped file written past its cap, and trimmed later.
