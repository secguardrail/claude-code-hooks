#!/bin/sh
# Sends the hook call Claude Code makes when the agent reads .env and checks that
# SecGuardRail denies it (the default "Block .env file access" policy).
#   GUARDRAIL_HOOK_KEY=grcc_... sh test/blocked-action.sh
# The key is passed to curl on stdin, so it does not appear in the process list.
set -eu
URL="${SECGUARDRAIL_URL:-https://secguardrail.com}/api/hooks/claude-code"
[ -n "${GUARDRAIL_HOOK_KEY:-}" ] || { echo "Set GUARDRAIL_HOOK_KEY to your agent key." >&2; exit 2; }
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
printf '%s' '{"session_id":"secguardrail-test","cwd":"/tmp/secguardrail-test","hook_event_name":"PreToolUse","tool_name":"Read","tool_input":{"file_path":"/tmp/secguardrail-test/.env"},"tool_use_id":"secguardrail-test"}' > "$T/body"
CODE=$(printf 'Authorization: Bearer %s\n' "$GUARDRAIL_HOOK_KEY" | curl -sS -m 20 -o "$T/reply" -w '%{http_code}' -X POST "$URL" \
  -H @- -H 'Content-Type: application/json' --data-binary @"$T/body")
echo "HTTP $CODE"
if [ "$CODE" != 200 ]; then echo "FAIL  SecGuardRail answered HTTP $CODE (401 means the key was refused)." >&2; exit 1; fi
if grep -q '"permissionDecision":"deny"' "$T/reply"; then
  REASON=$(sed -n 's/.*"permissionDecisionReason":"\([^"]*\)".*/\1/p' "$T/reply")
  echo "PASS  Read .env was denied: $REASON"
else
  echo "FAIL  expected a deny, got: $(cat "$T/reply")" >&2
  exit 1
fi
