---
name: expo-stack-aso
description: App Store Optimization as part of the build loop — the indexed metadata fields, keyword strategy, screenshots that rank as well as convert, review-prompt timing, and store localization matched to the app's locales. Use when preparing a store listing, choosing a title/subtitle/keywords, planning screenshots, adding a rating prompt, or asked why an app is not being found.
---

# ASO

Shipping is no longer the bottleneck. With this stack an app goes out in days, which moves the constraint to being **found** — against 2M+ apps, with paid acquisition costs climbing over 30% year on year, while **65–70% of installs still come from store search**.

An unranked listing means most potential users never see the product, however good it is. This is not marketing garnish downstream of engineering; it is the same iterate-measure loop as onboarding and the paywall, run on different surfaces.

Install [`eronred/aso-skills`](https://github.com/Eronred/aso-skills) for the working end — audit, keyword research and metadata generation against live store data. This skill is the model and the seams with the rest of the stack.

## What is actually indexed

| Field | Limit | Notes |
|---|---|---|
| **App name** (iOS) / Title (Play) | 30 | Strongest ranking signal. A core keyword here is worth up to ~10% in rankings. |
| **Subtitle** (iOS) | 30 | Second signal. Indexed **together** with the name — so use different words, never repeat. |
| **Keyword field** (iOS) | 100 | Invisible to users, fully indexed. Comma-separated, **no spaces after commas** (they cost characters), no duplicates of name/subtitle words, no filler, no plurals of words you already have. |
| **Short description** (Play) | 80 | Play's nearest equivalent to a subtitle; indexed. |
| **Full description** (Play) | 4000 | Indexed on Play. **Not** indexed on iOS — write it for humans there, for search on Play. |
| **Screenshots** | per device size | See below. |
| **Ratings & reviews** | — | A direct ranking factor on both stores. |

The two stores differ enough that a single copy deck is wrong: iOS puts its keyword weight in three short fields, Play puts it in prose.

## Screenshots rank now, not just convert

Apple's semantic search indexes the **text in your screenshots**, so captions are ranking surface as well as conversion surface. And users decide in roughly seven seconds.

- Lead with the value proposition in screenshot 1. Not a feature tour — the reason to care.
- Keyword-rich captions, written as sentences a person would read, not a keyword stuff.
- Real UI. Composited marketing mockups that do not match the app read as dishonest and hurt the install-to-retain funnel even when they lift installs.
- Cover every required device size. Missing sizes fall back to scaled ones that look wrong.
- An **app preview video** moves conversion more than the screenshots do, and it is the first thing on the page.

Capture real frames with argent (`launch-app` → `describe` → `gesture-tap` → `screenshot`) rather than mocking them up, and seed each screen with realistic data first — an empty state in screenshot 2 is a conversion hole.

## The review prompt is a ranking lever

`expo-store-review` (`StoreReview.requestReview()`) shows the native prompt. iOS caps it at **3 prompts per user per year** and silently no-ops beyond that, so each one is a scarce resource.

Prompt **after a success moment** — a completed task, a finished flow, a saved result. Never on first launch, never on an app-open counter, and never on a screen where the user has just hit an error. In this stack the natural triggers are the same events onboarding and monetization already track: `onboardingCompletedAt` plus one real completed action, or a user who has been entitled for a while and keeps returning.

It also silently no-ops in a simulator and in TestFlight. Verifying it means a real device and a real build, or reading the call site and saying so.

## Localization is the untapped half

Each locale gets its **own** name, subtitle, keyword field and screenshots, and each is indexed separately in that storefront. Most developers ship English only and leave whole markets uncontested.

This is a direct seam with `expo-stack-i18n`: the app's supported locales and the store's localized listings should be the same list. Adding a locale via `/expo-stack:add-language` without adding the matching store listing means users can run the app in their language but cannot find it in their language.

Do not machine-translate keywords. Search behaviour is not a translation of English search behaviour — the words people actually type differ per market, which is what the keyword-research skills are for.

## Cadence

ASO is not a launch checklist. Algorithms shift, competitors iterate, new keywords appear. Revisit monthly:

1. **Audit** the current listing → what is weak.
2. **Keyword research** for the gaps → high-opportunity terms in your category.
3. **Metadata optimization** → regenerate name, subtitle, keyword field.
4. Ship, wait for the ranking to settle, measure, repeat.

Metadata changes do **not** require a new binary — they submit through App Store Connect / Play Console on their own review path. That makes listing iteration cheaper than app iteration, which is the opposite of how most teams budget attention.

Change one thing at a time. Changing name, subtitle and screenshots together means no attribution when the ranking moves.

## Do not

- Repeat name words in the subtitle or keyword field. They are indexed together; repetition wastes the only characters you get.
- Put spaces after commas in the iOS keyword field.
- Treat the iOS description as ranking surface. It is not indexed there.
- Prompt for a review on first launch or after an error. You get three per year.
- Ship a locale in-app without the matching store listing.
