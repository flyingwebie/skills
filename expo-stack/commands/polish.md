---
description: "Premium-UI audit — find the flat buttons, missing empty states and keyboard bugs, then verify on a device"
allowed-tools: Read, Edit, Bash(node:*,npx:*,ls:*,cat:*,rg:*,grep:*), Glob, Grep, Skill
argument-hint: "[path or screen name] [--fix]"
---

# /expo-stack:polish

Audit an app against the premium-UI checklist. Premium is not flashy — it is the pile of small decisions that individually take minutes and collectively decide whether an app feels built with care.

Load `expo-stack-premium-ui` (how it behaves) and `expo-stack-visual-design` (how it looks) first; they hold the checklists and the reasoning. This command is the procedure. The two fail independently — a screen can pass every behavioural check and still look generated.

## Scope

`$ARGUMENTS` may name a path or a screen. With no argument, audit every screen under `src/screens/` and `src/app/`.

## Procedure

**1. Static pass.** Walk the source and collect findings. `node ${CLAUDE_PLUGIN_ROOT}/scripts/doctor.mjs --json` already covers several patterns (`TouchableOpacity`, `KeyboardAvoidingView`, legacy shadows, class-name interpolation) — start there rather than re-deriving them, then look for what it cannot:

- Interactive elements with no press state.
- `useQuery` results used without a distinct `undefined` branch.
- Lists without `ListEmptyComponent`.
- Centred `ActivityIndicator` where a skeleton would fit.
- Async surfaces with no error path.
- Screens wrapped in `SafeAreaView` instead of using `contentInsetAdjustmentBehavior="automatic"`.
- `Modal` where a `formSheet` presentation belongs.
- More than ~3 independent animations on one screen, or any over 400ms.
- Haptics on scroll or on every render (over-haptics reads as cheap as none).
- Hardcoded colours on system surfaces where platform colours belong.
- Raw hex values and one-off radii/spacing in screen files — the design system leaking.
- More than one accent colour competing for the primary action.

**2. Report, ranked by what a user would notice.**

```
src/screens/settings/index.tsx:42 — TouchableOpacity with no press state → wrap with PressableScale
src/screens/home/index.tsx:88 — useQuery result used without an undefined branch → empty state flashes on every load
```

One line each: location, what is flat, the fix. Rank by user-visible impact, not by file order. A form that fights the keyboard beats a slightly-wrong shadow.

**3. Say what is already right.** Briefly. An audit that lists only faults gives no signal about what to preserve, and the next person will "fix" something that was deliberate.

**4. Verify on a device.** This is the part that makes it an audit rather than a grep.

Use argent: `list-devices` → `boot-device` → `launch-app` → `describe` → `gesture-tap`. Never derive tap coordinates from a screenshot; always call a discovery tool first.

- Tap a primary button and look for the scale-down. A press animation that exists in code but is invisible on device is not done.
- Focus a text field and confirm content moves **with** the keyboard, not after it.
- Load a list with no data and confirm the empty state, not a blank screen.
- Toggle dark mode and confirm the `dark:` variants apply.
- Haptics need a **physical device** — the simulator reports success and does nothing. Say so rather than claiming they work.

**5. Visual pass — on the screenshot, not the source.** While the app is up, screenshot each screen and critique it against the eight principles in `expo-stack-visual-design`, naming which one fails:

```
Hierarchy — section label and card titles read at the same weight → drop the labels a tier
White space — hero and section share the cards' gap → double the section gap
Repetition — three border radii on one screen → pick one for cards
Contrast — three identically-styled CTAs → one accent-filled, the rest text
```

This step cannot be done from the code. If no device is available, say the visual pass did not run rather than inferring it from JSX. `argent-screenshot-diff` makes a before/after concrete once fixes land.

## With `--fix`

Apply the mechanical ones: wrap a bare `Pressable` with `PressableScale`, add `ListEmptyComponent`, add the `undefined` branch, swap a legacy shadow for `boxShadow`, replace `SafeAreaView` with the inset behaviour.

Leave anything that is a design decision — which animation to cut, what an empty state should say, where a paywall goes. Propose those; do not decide them.

Re-verify on device after fixing. Report what you fixed, what you left, and why.

## Mobbin (optional, paid plan)

If Mobbin MCP tools are in scope, use `search_screens` / `search_flows` / `search_sections` to ground a weak surface in how shipped products solve it, then implement with this stack's primitives. Cite what you referenced.

No Mobbin connection: proceed from the checklist, mention once that Mobbin would sharpen it, and move on. Do not block on it.

## Do not

- Add animation for its own sake. The common failure is too much motion, not too little.
- Report a warning as a defect. `TouchableOpacity` in an older codebase is a migration item.
- Claim something is verified when you only read the code.
- Make a visual judgement without a screenshot. Reading JSX cannot tell you whether a layout is balanced.
- Fill white space because it looks empty. That is the feature.
