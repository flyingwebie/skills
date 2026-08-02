---
description: "Change app identity and visual brand — name, bundle id, scheme, theme colours, icon and splash"
allowed-tools: Read, Write, Edit, Bash(node:*,npx:*,bunx:*,ls:*,cat:*,jq:*,sips:*,git:*), Glob, Grep, Skill
argument-hint: "[\"App Name\"] [--bundle-id com.acme.app] [--scheme acme] [--colors]"
---

# /expo-stack:rebrand

Two separable jobs. Do them in this order, because the first is mechanical and the second is not.

## 1. Identity — scripted

Name, slug, bundle identifier and URL scheme live in five files and must agree. Changing them by hand reliably misses one, and the expensive miss is `scheme`: it appears in `app.json` **and** in `convex/auth.ts` `trustedOrigins`, and when they disagree the OAuth deep-link callback is rejected with an error that points at neither file.

```bash
node ${CLAUDE_PLUGIN_ROOT}/scripts/rebrand.mjs \
  --name "Acme Notes" --bundle-id com.acme.notes --scheme acmenotes --dry-run
```

Show the dry run, then run it for real. It updates `app.json`, `app.config.ts` (including `APP_ID_PREFIX`, so dev/preview/production variants follow), `convex/auth.ts`, and `package.json`.

Verify afterwards rather than assuming:

```bash
npx expo config --json | jq '.name, .scheme, .ios.bundleIdentifier'
APP_VARIANT=production npx expo config --json | jq '.name, .ios.bundleIdentifier'
```

**Warn before changing a published bundle identifier.** To the stores and to every device it is a *different app*: existing installs will not update to it, and an app already on sale cannot be renamed into a new id. Free before first release; a migration afterwards. Say this once, clearly, then do what the user decides.

Changing the scheme also invalidates every OAuth redirect URI registered with a provider — those need updating in each provider's console.

## 2. Visual brand — judgement

Load `expo-stack-styling` first. Colours live in `src/global.css` as `@variant` blocks:

```css
@layer theme {
  :root {
    @variant light { --color-bg: …; --color-brand: …; }
    @variant dark  { --color-bg: …; --color-brand: …; }
  }
}
```

Rules that are not stylistic preferences:

- **Every theme must define exactly the same variables.** Add one to `light` and not `dark` and Uniwind refuses to generate artifacts (`All themes must have the same variables`).
- **Theme-varying colours never go in `@theme`.** That block is for tokens that do not change with the theme — spacing, radii. `@theme static` additionally keeps a token readable by `useCSSVariable` when no class name references it.
- After editing, regenerate and restart:
  ```bash
  npx uniwind generate-artifacts --css ./src/global.css --dts ./src/uniwind-types.d.ts
  npx expo start --clear
  ```

### Picking colours

If the user gives a brand colour, derive the set from it rather than inventing eight unrelated values: brand, a foreground that meets contrast **on** the brand, and neutrals for bg/surface/fg/muted/border.

Check contrast, do not eyeball it. Body text needs 4.5:1 against its background, large text 3:1. A brand colour that fails against white usually needs a darkened variant for text and the original kept for fills.

Dark mode is not the light palette inverted. Backgrounds lift rather than going pure black; brand colours usually need lightening to stay legible on dark surfaces.

**Do not touch system surfaces.** Settings screens and native controls should keep `Colors.ios.*` / `Colors.android.dynamic.*` — that is what makes them feel like the OS and gives Material You for free. Brand colours belong on brand surfaces.

### Icon and splash

`code-with-beto/skills` → `app-icon` generates icons including iOS 26 Liquid Glass and Android adaptive formats. Offer it rather than hand-rolling.

The splash background in `app.json` must match the app's actual background in **both** themes, or launch flashes the wrong colour before the first frame. The scaffold sets `backgroundColor` and `dark.backgroundColor` — keep both in step with the theme tokens.

Icon and splash changes are native config: they require a rebuild and are never OTA-safe.

## Verify

Rebuild, then drive it with argent: launch, screenshot light, toggle to dark, screenshot again. Compare against what you intended. Check the icon on the home screen and the splash on cold launch — those are exactly the two surfaces that a Metro reload does not show you.

## Do not

- Invent a brand colour when the user has one. Ask.
- Change the bundle id "to tidy it up" on a published app.
- Put brand colours on native system surfaces.
