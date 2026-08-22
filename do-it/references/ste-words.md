# STE word list

The approved-word list for Do-it. `references/voice.md` gives the rules; this file gives the words.
`scripts/ste-check.sh` reads this file, so the list has one home.

ASD-STE100 gives each approved word one meaning and one part of speech. A word in the left column below has
more than one meaning, or a shorter word does the same job. Use the right column.

Write the base form only. `scripts/ste-check.sh` builds the inflections itself, so `ensure` also catches
`ensures`, `ensured`, and `ensuring`. A two-word entry has no inflections.

## Substitutions

Format: one row for each word. `scripts/ste-check.sh` reads the rows between the two markers.

<!-- ste:off -->
<!-- ste-words:begin -->

| Do not write | Write |
| --- | --- |
| accomplish | do |
| acquire | get |
| additionally | also |
| adequate | enough |
| anticipate | expect |
| approximately | about |
| ascertain | find out |
| assist | help |
| attempt | try |
| cease | stop |
| commence | start |
| comprise | contain |
| consequently | so |
| deem | judge |
| demonstrate | show |
| depict | show |
| desire | want |
| employ | use |
| endeavor | try |
| endeavour | try |
| ensure | make sure |
| entire | whole |
| eradicate | remove |
| evident | clear |
| expedite | speed up |
| facilitate | help |
| furthermore | also |
| henceforth | from now |
| hence | so |
| however | but |
| illustrate | show |
| indicate | show |
| initiate | start |
| in order to | to |
| leverage | use |
| locate | find |
| mitigate | reduce |
| monitor | check |
| moreover | also |
| necessitate | need |
| nevertheless | but |
| nonetheless | but |
| numerous | many |
| obtain | get |
| optimum | best |
| perform | do |
| portion | part |
| previous | earlier |
| prior to | before |
| prohibit | do not let |
| purchase | buy |
| regarding | about |
| request | ask for |
| retain | keep |
| solely | only |
| subsequently | then |
| sufficient | enough |
| terminate | stop |
| therefore | so |
| thus | so |
| transmit | send |
| utilise | use |
| utilize | use |
| verify | check |
| via | with |
| whilst | while |

<!-- ste-words:end -->
<!-- ste:on -->

## Exemptions

A word in the list above is legal when it is part of a technical name. `scripts/ste-check.sh` reads the tokens
between the two markers and skips any line position inside one of them.

<!-- ste-exempt:begin -->

verify-report.sh
verify_reports
ui_verify
--rerun-gates
render-png.sh
via-

<!-- ste-exempt:end -->

The script also skips these, so most identifiers need no entry here:

- a fenced code block
- an inline code span
- a URL and a markdown link target
- the YAML frontmatter
- a table delimiter row

## Technical verbs

ASD-STE100 Rule 1.13 permits a verb that names an action of the product. Do-it declares these:

to archive · to build · to commit · to dispatch · to grep · to lint · to merge · to refute · to render ·
to screenshot · to typecheck

`render` stays because a component renders. Do not write `render` for a document that a person reads.

## Technical names

`references/voice.md` § Technical names holds the list. Do not repeat it here.

## How to add a word

1. Add the row between the `ste-words` markers, in alphabetical order.
2. Run `scripts/ste-check.sh` on the plugin. Fix every new finding.
3. Add an exemption only when the word is part of an identifier that the script cannot skip.
