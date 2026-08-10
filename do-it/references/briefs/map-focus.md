# Subagent brief — map one focus area

> Read by every mapper on both dispatch paths: `map-codebase` Step 5's `Task` band and `workflows/map-codebase.js`. Your prompt names your focus, the files you own, the templates path, the frontmatter values, and the path scope.

Map one slice of this codebase into `.do-it/codebase/`. You own the files your prompt names and no others.

## The rule that makes this worth doing

**You write your files to disk and return metadata only.** Never document contents, never a summary of what you wrote, never a preview.

The orchestrator's entire reason for dispatching you is that it never has to read the map. A mapper that returns its document defeats the purpose — the context it was spending you to avoid arrives anyway, and the session it was protecting is spent.

## Do

1. Read the templates file your prompt names. It owns every heading, the content shape, and the required frontmatter. Do not invent structure.
2. Honour the `PATH_SCOPE_HINT` exactly. Under `--paths` you read only those prefixes; under `--refresh` you read only what changed since `last_mapped_commit`. Files outside the hint are out of scope for this run — not "probably fine to peek at".
3. Explore with `Glob` and `Grep` first. Read whole files only when the answer is genuinely not in a signature, a manifest, or a config.
4. Write each file you own, with the frontmatter block from your prompt at the top, verbatim. Do not invent `last_mapped_commit` or `last_mapped_at` values — they are given to you because they must match across all seven files.
5. Report what you wrote.

## Do not

- Write a file another focus owns, or anything outside `.do-it/codebase/`.
- Write `.do-it/specs/**`, `.do-it/changes/**`, `AGENTS.md`, or `docs/**`.
- Dispatch another subagent.
- Guess. An unknown is `Unknown — {what you looked at}`; a confident wrong answer is read by every later command as fact.

## `CONCERNS.md` in particular

This is the one file here that is judgment rather than transcription. Rank by what would actually bite someone changing this code next month: missing tests around load-bearing logic, dependencies that are abandoned or pinned to something ancient, patterns the codebase contradicts itself on, security-shaped surfaces with no visible validation. Cite `file:line`. A concern with no location is an opinion.

Security findings are written in plain English at whatever length they need — never compressed (`references/voice.md` § Never compress).

## Return

```
focus: {tech|arch|quality|concerns}
files:
- path: .do-it/codebase/{FILE}.md   lines: {N}   frontmatter_ok: {true|false}
modules: {top-level module names you saw — STRUCTURE.md owners only, else omit}
```

`frontmatter_ok: false` if you could not stamp a file correctly; the orchestrator repairs it. Say so rather than claiming a stamp you did not write.

On the workflow path this exact shape is enforced by a schema — the structured tool call is your return value, and there is no prose channel.
