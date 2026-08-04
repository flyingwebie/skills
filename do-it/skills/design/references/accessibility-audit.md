# Accessibility Audit (WCAG 2.2 AA baseline)

Run on `/do-it:design --full`. Produce `.do-it/design/audit.md`: one row per item — PASS / FAIL / TO-VERIFY / N/A — each with one line of evidence.

**No PASS without an actual check.** Every FAIL carries a one-line fix. Items that depend on shipped code (tab order, focus visibility, reduced motion) are **TO-VERIFY**, flagged for `/do-it:build` and `/do-it:review`. AA is the floor, not the ceiling.

## Contrast

- [ ] Body text ≥4.5:1 against background — every text-on-surface combination
- [ ] Large text (18pt+, or 14pt bold) ≥3:1
- [ ] UI component boundaries ≥3:1 (buttons, inputs, dividers)
- [ ] Focus indicators ≥3:1 against adjacent colors
- [ ] Disabled state ≥3:1 — still visible

## Color independence

- [ ] No information conveyed by color alone; every color cue paired with icon, text, or position
- [ ] Charts and data viz readable in grayscale
- [ ] Deuteranopia, protanopia, tritanopia simulated — all critical info still readable
- [ ] Red/green is never the only differentiator

## Typography

- [ ] Body text ≥16px (1rem)
- [ ] Body line height ≥1.4
- [ ] Line measure ≤75ch for reading-focused content
- [ ] No all-caps body text; no justified text without hyphenation

## Keyboard

- [ ] Every interactive element reachable by Tab
- [ ] Tab order matches visual order
- [ ] Focus indicator always visible
- [ ] No keyboard traps — modals dismiss with Escape
- [ ] Skip-to-content link at the top

## Screen reader

- [ ] Every image has meaningful `alt`, or `alt=""` if decorative
- [ ] Form inputs have labels
- [ ] Interactive icons have accessible names (`aria-label`)
- [ ] Heading hierarchy correct — one h1 per page, no skipped levels
- [ ] Landmark regions used (header, nav, main, footer)
- [ ] Dynamic content changes announced (`aria-live` where appropriate)

## Interaction

- [ ] Click targets ≥24×24 CSS pixels; ≥44×44 for touch (WCAG 2.5.5)
- [ ] Hover-only interactions have keyboard or click equivalents
- [ ] Drag-and-drop has a keyboard alternative
- [ ] Animations respect `prefers-reduced-motion`
- [ ] Nothing flashes more than 3 times per second

## Forms

- [ ] Required fields marked by more than color
- [ ] Errors associated with their field (`aria-describedby`)
- [ ] Error text is descriptive — "Email must include @", not "Invalid"
- [ ] Inline validation fires on blur or debounced, not on first keystroke
- [ ] Success state acknowledged

## Content

- [ ] Unique, descriptive `<title>`
- [ ] `lang` attribute on `<html>`
- [ ] Tables use `<th scope="col|row">`
- [ ] Lists use `<ul>` / `<ol>`, not styled divs

## Output shape — `.do-it/design/audit.md`

```markdown
# A11y Audit — {Project}
{YYYY-MM-DD} · WCAG 2.2 AA · PASS {N} / FAIL {M} / TO-VERIFY {V} / N/A {K}

### Contrast — PASS
- body on background 7.2:1 (AAA); brand button on white 4.8:1 (AA)

### Color independence — FAIL
- form errors red border + red text only. **Fix**: prefix icon `!` and the word "Error".

### Keyboard — TO-VERIFY
- no skip-to-content link. **Fix**: add to header template before build.
```
