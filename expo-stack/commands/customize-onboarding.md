---
description: "Design or rework the first-run experience — pre-sign-in steps, post-sign-up setup, gating and permissions"
allowed-tools: Read, Write, Edit, Bash(node:*,npx:*,ls:*,cat:*), Glob, Grep, Skill
argument-hint: "[what you want the flow to do] [--steps 3]"
---

# /expo-stack:customize-onboarding

Reshape the first-run experience. Load `expo-stack-onboarding` first — it holds the model this command edits.

## The distinction that decides everything

Two flows, not one. Putting a step in the wrong one is the mistake worth catching early.

| | Pre-sign-in `(onboarding)` | Post-sign-up `(app)/setup` |
|---|---|---|
| Purpose | Show value, earn the account | Personalise, collect what the product needs |
| Runs | Once per **device install** | Once per **user** |
| State | `expo-sqlite/kv-store`, synchronous | Convex `profiles.onboardingCompletedAt` |
| Survives reinstall | No — and that is fine | Yes, it is on the account |
| Skippable | Always | Only if genuinely optional |

Ask which one a step belongs to by asking what happens if the user reinstalls. If the answer should be "it remembers", it belongs on the account.

## Before editing, ask two things

1. **What does the user need to believe to sign up?** That is the pre-sign-in flow, and it is usually one screen, not four.
2. **What does the product genuinely need before it can work?** That is post-sign-up. Everything else can wait for the moment it is needed.

If the answers are thin, say so. A three-screen carousel in front of an app whose value is obvious in one screen costs signups.

## Editing

Steps live in `src/screens/onboarding/` and `src/screens/setup/`; routes in `src/app/(onboarding)/` and `src/app/(app)/setup/` are one-line re-exports. Add a step by adding a screen and its route file. Keep the route file a re-export.

Reorder by renaming route files, not by moving logic between screens.

Gating is in `src/app/_layout.tsx` (pre-sign-in) and `src/app/(app)/_layout.tsx` (post-sign-up). Both are guard conditions — read them before adding a third flag.

### Steps that need to be routes vs pages

Use **routes** (a `Stack`) when each step deserves its own URL, back behaviour and deep link. Default to this.

Use **`react-native-pager-view`** only when swiping between steps is itself the interaction. It buys gesture paging and costs you back-navigation and deep links.

### The rules with teeth

**Write each step's answer as you go**, rather than accumulating them for one submit at the end. People abandon multi-step flows; partial answers are worth keeping, and resuming mid-flow then costs nothing.

**Permissions in context, never in a row up front.** Ask for notifications when the user turns on a reminder, for the camera when they tap the camera. A permissions carousel trains people to deny — and on iOS a denied permission cannot be re-requested in-app, so the cost is permanent, not a bad first impression.

**Every pre-sign-in step gets a skip** unless the app truly cannot function without the answer. A required step in front of your value proposition is a wall.

**Hold the splash until every gate resolves.** Rendering before `isPending` and the profile query settle flashes the wrong screen on every launch — the cheapest quality bug there is, and the most noticeable.

**Every string through `t()` from the start.** Onboarding is the most likely screen to be seen in another language, and retrofitting it is worse than any other screen because the layout reflows.

### Motion

Stagger content in with `EaseView` and an array of delays — it runs off the JS thread. Animate the content, not the chrome: progress bar, header and buttons moving as well reads as busy, not polished. See `expo-stack-motion`.

### Paywall

If the app monetises, the paywall is an onboarding step — after value is shown, after sign-up so the purchase attaches to an account and restores across devices. Gate it on a RevenueCat entitlement, never a local flag. `/expo-stack:configure-monetization` handles the wiring.

## Verify

Drive it with argent, and test the paths people actually take:

- First launch → does the flow appear at all?
- Skip → does it still reach the app?
- Kill and relaunch → does it *not* appear again?
- Sign out and back in → does pre-sign-in stay done while post-sign-up state persists?
- Reinstall (clear app data) → pre-sign-in returns, account setup does not

That third and fifth case are where flag-in-the-wrong-place bugs surface, and they are invisible from the code.

Then `/expo-stack:polish` for press states, keyboard behaviour and empty states across the new screens.
