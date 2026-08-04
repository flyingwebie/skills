#!/bin/sh

# Codex currently executes command hooks only. Return the same reminder that the
# Claude prompt hook supplied, using the shared PreToolUse output schema.
cat >/dev/null
printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"If writing to a client discovery output folder, verify that the context file exists at the expected path and that the client name in the file path matches the active discovery session. If no discovery session is active, proceed normally."}}'
