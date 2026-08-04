---
name: expo-stack
description: Scaffold, configure, diagnose, polish, and ship production Expo applications with the Expo Stack workflow in Codex.
---

# Expo Stack for Codex

Choose the requested workflow and read its command file completely:

- `new`: `../../commands/new.md`
- `setup`: `../../commands/setup.md`
- `doctor`: `../../commands/doctor.md`
- `add`: `../../commands/add.md`
- `rebrand`: `../../commands/rebrand.md`
- `customize-onboarding`: `../../commands/customize-onboarding.md`
- `configure-monetization`: `../../commands/configure-monetization.md`
- `add-language`: `../../commands/add-language.md`
- `polish`: `../../commands/polish.md`
- `ship`: `../../commands/ship.md`

Invoke a workflow as `$expo-stack <workflow> [arguments]`. Load the focused skills in this plugin's parent `skills/` directory when the selected command points to them.

Resolve `${CLAUDE_PLUGIN_ROOT}` and `${PLUGIN_ROOT}` to the installed plugin root, treat `@path` as a file reference, and map legacy argument and tool names to the current Codex session. Never guess current Expo or dependency versions: use the version-resolution scripts and current official documentation required by the workflow. For visible mobile changes, use the device tooling available in the current environment; if it is unavailable, report the unverified visual step explicitly.
