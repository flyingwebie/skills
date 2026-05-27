# Accessibility Audit (WCAG AA baseline)

Run this checklist against `.do-it/design/` before exiting `/do-it:design`. Produce `.do-it/design/audit.md` with a row per item: PASS / FAIL / N/A with one-line evidence.

## Contrast

- [ ] Body text ≥ 4.5:1 against background (every text-on-surface combination)
- [ ] Large text (18pt+ or 14pt bold) ≥ 3:1
- [ ] UI component boundaries ≥ 3:1 (buttons, inputs, dividers)
- [ ] Focus indicators ≥ 3:1 against adjacent colors
- [ ] Disabled state still ≥ 3:1 (not invisible)

## Color independence

- [ ] No information conveyed by color alone — every color cue paired with icon, text, or position
- [ ] Charts / data viz tested in grayscale
- [ ] Color-blindness check (deuteranopia, protanopia, tritanopia) — all critical info readable
- [ ] Don't use red/green as the only differentiator (most common color-blindness pair)

## Typography

- [ ] Body text ≥ 16px (1rem)
- [ ] Line height ≥ 1.4 for body
- [ ] Line measure ≤ 75ch for reading-focused content
- [ ] No all-caps body text
- [ ] No justified text without hyphenation

## Keyboard

- [ ] Every interactive element reachable by Tab
- [ ] Tab order matches visual order
- [ ] Focus indicator always visible
- [ ] No keyboard traps (modal dismissable with Escape)
- [ ] Skip-to-content link available at the top

## Screen reader

- [ ] All images have meaningful `alt` text (or `alt=""` if decorative)
- [ ] Form inputs have labels
- [ ] Icons that are interactive have accessible names (`aria-label`)
- [ ] Heading hierarchy is correct (one h1 per page, no skipped levels)
- [ ] Landmark regions used (header, nav, main, footer)
- [ ] Dynamic content changes announced (aria-live where appropriate)

## Interaction

- [ ] Click targets ≥ 24×24 CSS pixels (44×44 for mobile per WCAG 2.5.5)
- [ ] Hover-only interactions have keyboard or click equivalents
- [ ] Drag-and-drop has a keyboard alternative
- [ ] Animations respect `prefers-reduced-motion`
- [ ] No content that flashes more than 3 times per second

## Forms

- [ ] Required fields clearly marked (not by color alone)
- [ ] Error messages associated with fields (`aria-describedby`)
- [ ] Error messages descriptive ("Email must include @" not "Invalid")
- [ ] Inline validation doesn't fire prematurely (debounce or on blur)
- [ ] Success state is acknowledged

## Content

- [ ] Page has a unique, descriptive `<title>`
- [ ] Language attribute on `<html>`
- [ ] Tables use proper headers (`<th scope="col|row">`)
- [ ] Lists use `<ul>` / `<ol>`, not styled divs

## Output

```markdown
# Accessibility Audit — {Project Name}

**Date**: {YYYY-MM-DD}
**Standard**: WCAG 2.2 AA
**Auditor**: Do-it design skill

## Summary
- PASS: {N}
- FAIL: {M}
- N/A:  {K}

## Findings

### Contrast — ✅ PASS
- Body text on background: 7.2:1 (AAA)
- Brand button on white: 4.8:1 (AA)
- …

### Color independence — ❌ FAIL
- Form errors rely only on red border + red text. **Fix**: add an icon (e.g. `!`) prefix and the word "Error" to each message.

### Typography — ✅ PASS
- …

### Keyboard — ⚠️  ITEM
- No skip-to-content link defined yet. **Fix**: add to header template before build starts.

…
```

## When you can't verify yet

If an item depends on actual code (e.g., "Tab order correct"), mark it as **TO-VERIFY** with a note for `/do-it:build` and `/do-it:review` to check during implementation. Don't claim PASS without verification.

## Anti-patterns

- ❌ Marking PASS without running an actual contrast check.
- ❌ Skipping the audit because "we'll fix it later". Later = never.
- ❌ Treating WCAG AA as the ceiling. AAA where you can; AA is the floor.
- ❌ Listing failures without fixes. Every FAIL must have a one-line remediation.
