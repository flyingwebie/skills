---
name: expo-stack-styling
description: Styling rules for this stack — Uniwind (Tailwind v4) as the default, StyleSheet for genuinely dynamic values, and the native React Native style props that replace third-party libraries. Use when writing or reviewing any component's visual styling, setting up theming and dark mode, or when a shadow, gradient, gap or blur is needed.
---

# Styling

Defer to `uni-stack/uniwind` for the full Uniwind API and to `code-with-beto/skills` → `theming` for the native-color theme system. This skill is the decision layer: which tool for which job, and the traps.

## The split

| Use | For |
|---|---|
| **Uniwind `className`** | Everything static. This is the default and should cover ~95% of styling. |
| **`StyleSheet` / inline `style`** | Values that cannot be expressed as a class name: animation interpolations, colors from an API, computed dimensions. |

Do not mix the two for the **same property** on the same element. Pick one per property, or the specificity rules below will surprise you.

## Setup (once)

```js
// metro.config.js
const { getDefaultConfig } = require('expo/metro-config')
const { withUniwindConfig } = require('uniwind/metro')

const config = getDefaultConfig(__dirname)

module.exports = withUniwindConfig(config, {
  cssEntryFile: './src/global.css',
  dtsFile: './src/uniwind-types.d.ts',
})
```

```css
/* src/global.css */
@import 'tailwindcss';
@import 'uniwind';
```

Four things that go wrong here:

1. **`withUniwindConfig` must be the outermost wrapper.** Any other `with*Config` goes inside it.
2. **`cssEntryFile` must be a relative string** — `'./src/global.css'`. Not `path.resolve(...)`, not absolute.
3. **The CSS file's location defines the scan root.** Class names outside that directory are never generated (silently). Add `@source` for each extra directory — see `expo-stack-architecture` for the monorepo case.
4. **Import `global.css` from `src/app/_layout.tsx`, never from the root entry file.** Importing it where the root component is registered turns every CSS edit into a full reload instead of a hot reload.

`uniwind-types.d.ts` is generated from the CSS entry, so **TypeScript shows errors until it exists**. Starting Metro is not always enough — it emits on the CSS transform, so a bundler that has not yet served a bundle may not have produced it. The reliable way, and what CI should run before `tsc` or a Tailwind linter:

```bash
npx uniwind generate-artifacts --css ./src/global.css --dts ./src/uniwind-types.d.ts
```

## `className` on third-party components

**Uniwind only adds `className` to React Native's built-ins.** Any other component — `pressto`'s pressables, `SafeAreaView` from safe-area-context, `Animated.View`, anything from a UI library — has no `className` prop at all, and TypeScript rejects it.

Wrap once, in one place, and import from there:

```tsx
// src/components/pressable.tsx
import { PressableScale } from 'pressto'
import { withUniwind } from 'uniwind'

export const Press = withUniwind(PressableScale)
```

For components whose styling goes through a differently-named prop, map it:

```tsx
const StyledProgress = withUniwind(ProgressBar, {
  width: { fromClassName: 'widthClassName', styleProperty: 'width' },
})
<StyledProgress widthClassName="w-64" progress={0.5} />
```

When wrapping is impractical (a prop that takes a resolved style object, navigation `screenOptions`), use `useResolveClassNames('bg-white dark:bg-gray-900')` to turn classes into a style object.

## Theme variables: every theme must define the same set

Theme-varying colours go in `@variant` blocks, **not** `@theme`. `@theme` is for tokens that do not change with the theme (spacing, radii); `@theme static` additionally keeps a token available to `useCSSVariable` even when no `className` references it.

```css
@layer theme {
  :root {
    @variant light { --color-bg: #ffffff; --color-fg: #0a0a0a; }
    @variant dark  { --color-bg: #0a0a0a; --color-fg: #fafafa; }
  }
}
```

Define **exactly the same variables in every theme**. Miss one and Uniwind refuses to generate artifacts with `All themes must have the same variables` — which is a good error, but only if you know it means "add the variable to the other theme", not "the CSS is malformed".

Reference a variable by its name minus the `--color-` prefix: `--color-bg` → `bg-bg` / `text-bg`.

Uniwind supports **Tailwind v4 only**. A v3-style `tailwind.config.js` is not read.

## Specificity — the order that catches people

```tsx
<View className="bg-red-500 bg-blue-500" />          // undefined winner — Uniwind does NOT dedupe
<View className="bg-blue-500 bg-red-500!" />         // red — `!` raises priority
<View className="bg-red-500!" style={{ backgroundColor: 'blue' }} />  // BLUE
```

**Inline `style` always beats `className`, even `!`.** In shared components where a consumer passes `className`, run the merge through `tailwind-merge` so overrides behave predictably:

```tsx
import { twMerge } from 'tailwind-merge'

export function Card({ className, ...rest }: ViewProps) {
  return <View className={twMerge('rounded-xl bg-white p-4 dark:bg-neutral-900', className)} {...rest} />
}
```

## Dynamic class names do not exist

Tailwind parses class names at **build time**, so anything constructed at runtime produces no styles:

```tsx
<Text className={`text-${color}`} />                   // ✗ nothing
<View className="bg-{{ error ? 'red' : 'green' }}-600" /> // ✗ nothing
```

Write complete names:

```tsx
<View className={error ? 'bg-red-600' : 'bg-green-600'} />   // ✓

const variants = {                                            // ✓ for prop-driven styling
  primary: 'bg-blue-500 text-white',
  danger: 'bg-red-500 text-white',
}
<Text className={variants[props.tone]} />
```

For anything with multiple axes, use `tailwind-variants` (`tv`) — Uniwind supports it, and compound variants beat hand-rolled conditionals.

## Native RN style props — check these before installing anything

The highest-value section in this skill. These properties exist in modern React Native and **AI-generated code consistently misses all of them**, reaching for a library or the deprecated API instead. MDN is the reference for their behaviour; they follow web CSS.

| Instead of | Use | Notes |
|---|---|---|
| `shadowColor` + `shadowOffset` + `shadowOpacity` + `shadowRadius` + `elevation` | **`boxShadow: '0 4px 12px rgba(0,0,0,0.15)'`** | One string, identical on iOS and Android. Multi-layer shadows supported (comma-separated). The old five-prop API is the single most common stale pattern in generated RN code. |
| `margin`/`marginRight` spacing hacks between children | **`gap`**, `rowGap`, `columnGap` | |
| `expo-linear-gradient` for a simple gradient | **`backgroundImage: 'linear-gradient(...)'`** (experimental) | Full web syntax including colour stops and percentages. Keep the library for gradients that must animate or mask. |
| a blur/effects library | **`filter: 'blur(8px)'`**, `invert`, `brightness`, `saturate` | **Android supports the full set; iOS currently only `brightness` and `opacity`.** For iOS blur you still need `expo-blur`. |
| compositing hacks | **`mixBlendMode`** | `multiply`, `screen`, `overlay`, `darken`, `difference`, … Needs something behind it to blend with. |

When reviewing code, treat the five-prop shadow API as a defect, not a style preference.

## Theming

CSS-first — no `ThemeProvider` needed for colours. Uniwind pre-registers `light`, `dark` and `system`:

```css
/* src/global.css */
@theme {
  --color-bg: #ffffff;
  --color-fg: #0a0a0a;
  --color-brand: #4f46e5;
}

@layer theme {
  :root {
    @variant dark {
      --color-bg: #0a0a0a;
      --color-fg: #fafafa;
    }
  }
}
```

```tsx
<View className="bg-bg dark:bg-bg">
  <Text className="text-fg">…</Text>
</View>
```

Switching at runtime:

```tsx
import { Uniwind, useUniwind } from 'uniwind'

Uniwind.setTheme('dark')     // also calls Appearance.setColorScheme, so Alert/Modal match
Uniwind.setTheme('system')   // re-enables following the device

const { theme, hasAdaptiveThemes } = useUniwind()
```

Note the asymmetry: setting `light`/`dark` **disables** adaptive themes until you set `system` again. A three-way switcher must render `system` as the active option when `hasAdaptiveThemes` is true, not the resolved theme.

Extra themes beyond light/dark need declaring in **both** places — `extraThemes: ['ocean']` in `metro.config.js` and `@variant ocean { … }` in CSS — then a Metro restart.

### Native platform colours

For screens that should feel like the OS rather than like your brand, use the platform palette instead of tokens: `Colors.ios.systemBackground`, `Colors.android.dynamic.surfaceContainer`. Dark mode is automatic, and on Android the palette follows the user's wallpaper (Material You). This is most of what makes a settings screen feel native rather than themed.

Use tokens for brand surfaces, platform colours for system surfaces. `code-with-beto/skills` → `theming` scaffolds a `useColors()` hook that unifies both behind semantic names; prefer that over scattering `Colors.ios.*` through components.

One implementation detail worth knowing if you write your own: platform colours are opaque objects React cannot diff, so a resolver must take the colour scheme as an argument even if it never reads it — that is what makes a light/dark toggle actually re-render.

## Debugging

Set `debug: true` in `withUniwindConfig` while developing to get errors for web-only CSS that React Native cannot apply (`Unsupported value type - "filters" for className headerBlur`). Turn it off for production builds.

After any Metro-config or theme change: `npx expo start --clear`.
