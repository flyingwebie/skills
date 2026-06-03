---
description: Install (or remove) the Do-it live status line into your Claude Code settings. Required because plugins can't ship a top-level statusLine.
argument-hint: "[install|remove|status] [--user]"
allowed-tools: Bash, Read
---

# /do-it:statusline — wire up the live status line

Claude Code does **not** let a plugin ship a top-level `statusLine` — only the `agent` and `subagentStatusLine` keys from a plugin's `settings.json` are honored. So the Do-it status line (`statusline.sh`) has to be registered in **your own** settings file. This command does that, pointing at the plugin's installed script path.

It takes effect on your **next interaction** (the status line never renders until the next message), and requires that you've accepted the workspace **trust** prompt.

## Process

Parse `$ARGUMENTS`: first word is the action (`install` default, or `remove` / `status`); `--user` targets `~/.claude/settings.json` (all projects) instead of the default project file `.claude/settings.json`.

Run the matching block with Bash. All three preserve every other key in the settings file (atomic `jq` + `mv`).

### install (default)

```bash
SCRIPT="${CLAUDE_PLUGIN_ROOT}/statusline.sh"
[ -f "$SCRIPT" ] || { echo "❌ statusline.sh not found at $SCRIPT"; exit 1; }
chmod +x "$SCRIPT" 2>/dev/null

# Target: project by default, ~/.claude when --user is passed
case " $ARGUMENTS " in *" --user "*) SETTINGS="$HOME/.claude/settings.json";; *) SETTINGS=".claude/settings.json";; esac

mkdir -p "$(dirname "$SETTINGS")"
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"
tmp=$(mktemp)
jq --arg cmd "$SCRIPT" \
   '.statusLine = {type:"command", command:$cmd, padding:1, refreshInterval:2}' \
   "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"
echo "✅ Installed into $SETTINGS — appears on your next message."
jq '.statusLine' "$SETTINGS"
```

### remove

```bash
case " $ARGUMENTS " in *" --user "*) SETTINGS="$HOME/.claude/settings.json";; *) SETTINGS=".claude/settings.json";; esac
[ -f "$SETTINGS" ] || { echo "No settings file at $SETTINGS"; exit 0; }
tmp=$(mktemp); jq 'del(.statusLine)' "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"
echo "✅ Removed statusLine from $SETTINGS"
```

### status

```bash
for f in ".claude/settings.json" "$HOME/.claude/settings.json"; do
  [ -f "$f" ] && { echo "— $f"; jq '.statusLine // "(none)"' "$f"; }
done
```

## After running

Tell the user:

- It shows on the **next interaction**; send any message to see it.
- If nothing appears, check: workspace **trust** accepted (else `statusline skipped · restart to fix`), and that no other `statusLine` in a higher-priority settings file is overriding it (user settings beat project settings).
- The command writes the script's **absolute** installed path. If you later update the `do-it` plugin and the install path changes, just run `/do-it:statusline` again to refresh it.
