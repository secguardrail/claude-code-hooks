# Sends the hook call Claude Code makes when the agent reads .env and checks that
# SecGuardRail denies it (the default "Block .env file access" policy).
#   $env:GUARDRAIL_HOOK_KEY = "grcc_..."; powershell -NoProfile -ExecutionPolicy Bypass -File .\test\blocked-action.ps1
$ErrorActionPreference = 'Stop'
$base = if ($env:SECGUARDRAIL_URL) { $env:SECGUARDRAIL_URL } else { 'https://secguardrail.com' }
if (-not $env:GUARDRAIL_HOOK_KEY) { [Console]::Error.WriteLine('Set GUARDRAIL_HOOK_KEY to your agent key.'); exit 2 }
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$body = '{"session_id":"secguardrail-test","cwd":"C:\\secguardrail-test","hook_event_name":"PreToolUse","tool_name":"Read","tool_input":{"file_path":"C:\\secguardrail-test\\.env"},"tool_use_id":"secguardrail-test"}'
try {
  $r = Invoke-WebRequest -UseBasicParsing -Method Post -Uri "$base/api/hooks/claude-code" -TimeoutSec 20 -ContentType 'application/json' `
    -Headers @{ Authorization = "Bearer $env:GUARDRAIL_HOOK_KEY" } -Body ([Text.Encoding]::UTF8.GetBytes($body))
} catch {
  Write-Host "FAIL  request failed: $($_.Exception.Message) (401 means the key was refused)"
  exit 1
}
Write-Host "HTTP $($r.StatusCode)"
$reply = $r.Content | ConvertFrom-Json
$h = $reply.hookSpecificOutput
if ($h -and $h.permissionDecision -eq 'deny') { Write-Host "PASS  Read .env was denied: $($h.permissionDecisionReason)"; exit 0 }
Write-Host "FAIL  expected a deny, got: $($r.Content)"
exit 1
