# Fitts's Law

> **Time to reach a target is proportional to distance divided by size.** Bigger targets and shorter distances = faster, more accurate clicks.

## Implications

- **Make primary targets big.** The most-used buttons should be the largest.
- **Group related controls.** Don't make users traverse the screen to undo a click.
- **Use screen edges and corners.** Edges and corners are infinitely large in pointing terms (you can't overshoot).
- **Increase target size on touch devices.** Fingers are bigger than cursors.

## Minimum target sizes

| Context | Minimum |
|---|---|
| Desktop click target | 24×24 CSS pixels |
| Touch target (WCAG 2.5.5 Level AAA) | 44×44 |
| Touch target (Apple HIG) | 44×44 pt |
| Touch target (Material) | 48×48 dp |

**Default to 44×44 minimum for any touch-reachable element.** Smaller is acceptable on desktop-only interfaces.

## Distance

The cursor's last position is your anchor. Common anchors:

- After clicking a button → near that button
- After typing → at the bottom of the input
- After dismissing a modal → wherever the focus returns to

Put the next likely action near the last anchor.

## Edge and corner exploitation

- **Top edge** — global menus (browser-style)
- **Bottom corners** — mobile primary actions (thumb reach)
- **Right edge** — scrollbar, sidebar triggers
- **Corners** — destructive actions only (require deliberate aim)

On a maximized window, the top-left corner is `(0, 0)` — the cursor literally cannot overshoot. macOS exploits this for the Apple menu. Use it for anything you want infallibly reachable.

## Magic touch zones (mobile)

The thumb's natural reach forms an arc from the bottom corner.

- **Bottom-center, bottom-corners**: easy reach. Put primary actions here.
- **Top corners**: hardest to reach. Reserve for low-frequency actions (close, settings).
- **Top-center**: medium difficulty. OK for headers.

## Hover targets

A hover-able element doesn't have to be the same size as its clickable area. Padding around the visible target makes the *effective* target larger without changing the visual.

```css
.icon-button {
  width: 24px;       /* visible */
  height: 24px;
  padding: 10px;     /* effective target: 44×44 */
}
```

## Anti-patterns

- ❌ Tiny X-to-close buttons in the corner of a modal (12px). Force users to aim precisely for a destructive action.
- ❌ Putting "Save" and "Discard" right next to each other at the same size. One click error away from data loss.
- ❌ Mobile primary action in the top-right corner. Thumb cannot reach without grip change.
- ❌ Decorative icons that look clickable but aren't. Wastes clicks and trust.
- ❌ Toolbars where every icon is 16×16 with no padding. Unusable on touch, frustrating on desktop.
