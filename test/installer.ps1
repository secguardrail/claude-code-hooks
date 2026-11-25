# Installer checks in a temporary USERPROFILE; your real Claude Code settings are not touched.
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\test\installer.ps1
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$T = Join-Path ([IO.Path]::GetTempPath()) ("sgr-test-" + [Guid]::NewGuid().ToString('N'))
$RealProfile = $env:USERPROFILE
$env:USERPROFILE = Join-Path $T 'home'
$F = Join-Path $env:USERPROFILE '.claude\settings.json'
[void](New-Item -ItemType Directory -Force -Path (Split-Path $F))
$Out = Join-Path $T 'out.txt'

function Pass([string]$m) { Write-Host "PASS  $m" }
function Die([string]$m) { Write-Host "FAIL  $m"; if (Test-Path $Out) { Get-Content $Out | Write-Host }; $env:USERPROFILE = $RealProfile; Remove-Item -Recurse -Force $T; exit 1 }
function Sha([string]$p) { (Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash }
function Run([string]$name, [string[]]$argv) {
  $ErrorActionPreference = 'Continue'
  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Root $name) @argv *> $Out
  return $LASTEXITCODE
}
function Has([string]$text) { return ((Get-Content -Raw $Out) -replace '\s+', ' ').Contains($text) }
function Read-Json([string]$p) { [IO.File]::ReadAllText($p) | ConvertFrom-Json }
function Write-Raw([string]$p, [string]$s) { [IO.File]::WriteAllBytes($p, [Text.Encoding]::UTF8.GetBytes($s)) }

try {
  # 1. An existing settings file with a BOM, 4-space indent and CRLF, so a rewrite would show up in the hash
  $seed = "{`r`n    `"model`": `"opus`",`r`n    `"permissions`": { `"allow`": [`"Bash(npm test)`"] },`r`n    `"hooks`": { `"Notification`": [], `"SessionStart`": [ { `"hooks`": [ { `"type`": `"command`", `"command`": `"echo hi`" } ] } ] }`r`n}`r`n"
  [IO.File]::WriteAllBytes($F, [byte[]](@(0xEF, 0xBB, 0xBF) + [Text.Encoding]::UTF8.GetBytes($seed)))
  $orig = Sha $F

  if ((Run 'install.ps1' @('-Scope', 'user')) -ne 0) { Die 'install on an existing file' }
  if (-not (Test-Path "$F.secguardrail-backup")) { Die 'backup was not written' }
  if ((Sha "$F.secguardrail-backup") -ne $orig) { Die 'backup differs from the original' }
  $c = Read-Json $F
  $url = 'https://secguardrail.com/api/hooks/claude-code'
  if ($c.model -ne 'opus' -or $c.permissions.allow[0] -ne 'Bash(npm test)') { Die 'existing settings were not kept' }
  if ($c.hooks.SessionStart[0].hooks[0].command -ne 'echo hi') { Die 'existing SessionStart hook was not kept' }
  $matchers = @($c.hooks.PreToolUse | ForEach-Object { $_.matcher }) -join ' '
  if ($matchers -ne '^(Bash|PowerShell)$ ^(Edit|MultiEdit|Write|NotebookEdit)$ ^(Read|Grep|Glob)$ ^mcp__.*') { Die "PreToolUse matchers: $matchers" }
  $fail = @($c.hooks.PreToolUse | ForEach-Object { $_.hooks[0].onFailure }) -join ' '
  if ($fail -ne 'block block continue block') { Die "onFailure: $fail" }
  foreach ($ev in 'PostToolUse', 'UserPromptSubmit', 'PostToolUseFailure', 'Stop', 'SubagentStop', 'Notification', 'PreCompact', 'SessionEnd') {
    if ($c.hooks.$ev[0].hooks[0].url -ne $url) { Die "missing $ev" }
  }
  Pass 'install merges into existing settings and writes a byte-identical backup'

  $after = Sha $F
  if ((Run 'install.ps1' @('-Scope', 'user')) -ne 0) { Die 'second install' }
  if ((Sha $F) -ne $after -or (Sha "$F.secguardrail-backup") -ne $orig) { Die 'second install changed something' }
  Pass 'running install again changes nothing'

  if ((Run 'uninstall.ps1' @('-Scope', 'user')) -ne 0) { Die 'uninstall' }
  if ((Sha $F) -ne $orig) { Die 'uninstall did not restore the original bytes' }
  if (Test-Path "$F.secguardrail-backup") { Die 'backup left behind' }
  Pass 'uninstall restores the original byte for byte (BOM and CRLF included)'

  Write-Raw $F '{ "model": "opus", '
  $bad = Sha $F
  if ((Run 'install.ps1' @('-Scope', 'user')) -eq 0) { Die 'invalid JSON was accepted' }
  if (-not (Has 'not valid JSON')) { Die 'no clear message for invalid JSON' }
  if ((Sha $F) -ne $bad -or (Test-Path "$F.secguardrail-backup")) { Die 'invalid JSON case changed something' }
  Pass 'refuses a file that is not valid JSON, changes nothing'

  Write-Raw $F '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"my-own-check"}]}]}}'
  $bad = Sha $F
  if ((Run 'install.ps1' @('-Scope', 'user')) -eq 0) { Die 'conflicting PreToolUse hook was accepted' }
  if (-not (Has 'already has a PreToolUse hook')) { Die 'no clear message for a conflicting hook' }
  if ((Sha $F) -ne $bad -or (Test-Path "$F.secguardrail-backup")) { Die 'conflict case changed something' }
  Pass 'refuses an existing hook on the same event, changes nothing'

  Write-Raw $F '{"disableAllHooks": true}'
  if ((Run 'install.ps1' @('-Scope', 'user')) -eq 0) { Die 'disableAllHooks was accepted' }
  Pass 'refuses settings with disableAllHooks'

  Write-Raw $F "{`"model`": `"opus`"}`n"
  if ((Run 'install.ps1' @('-Scope', 'user')) -ne 0) { Die 'install for the changed-after case' }
  $c = Read-Json $F
  $c | Add-Member -NotePropertyName theme -NotePropertyValue 'dark'
  Write-Raw $F ($c | ConvertTo-Json -Depth 20)
  if ((Run 'uninstall.ps1' @('-Scope', 'user')) -ne 0) { Die 'uninstall after a later change' }
  $c = Read-Json $F
  if ($c.model -ne 'opus' -or $c.theme -ne 'dark' -or $c.PSObject.Properties['hooks']) { Die 'a later change was lost or hooks were left' }
  if (-not (Test-Path "$F.secguardrail-backup")) { Die 'backup should stay when the file changed' }
  Remove-Item "$F.secguardrail-backup"
  Pass 'uninstall keeps settings changed after the install'

  Remove-Item $F
  if ((Run 'install.ps1' @('-Scope', 'user')) -ne 0) { Die 'install with no settings file' }
  if ((Run 'uninstall.ps1' @('-Scope', 'user')) -ne 0) { Die 'uninstall of a new file' }
  if ((Test-Path $F) -or (Test-Path "$F.secguardrail-absent")) { Die 'new file not removed' }
  Pass 'a settings file the installer created is removed again'

  $repo = Join-Path $T 'repo'
  [void](New-Item -ItemType Directory -Force -Path $repo)
  if ((Run 'install.ps1' @('-Scope', 'project', '-ProjectDir', $repo)) -ne 0) { Die 'project install' }
  if (-not (Test-Path (Join-Path $repo '.claude\settings.local.json'))) { Die 'project file missing' }
  if ((Run 'uninstall.ps1' @('-Scope', 'project', '-ProjectDir', $repo)) -ne 0) { Die 'project uninstall' }
  if (Test-Path (Join-Path $repo '.claude\settings.local.json')) { Die 'project file not removed' }
  Pass 'project scope writes and removes .claude\settings.local.json'

  # The sh and ps1 installers write the same bytes
  $py = Get-Command python3 -ErrorAction SilentlyContinue
  $sh = Get-Command sh -ErrorAction SilentlyContinue
  if ($sh -and $py) {
    Write-Raw $F "{`"model`": `"opus`"}`n"
    if ((Run 'install.ps1' @('-Scope', 'user')) -ne 0) { Die 'install for the parity check' }
    $psBytes = Sha $F
    if ((Run 'uninstall.ps1' @('-Scope', 'user')) -ne 0) { Die 'uninstall for the parity check' }
    $env:HOME = $env:USERPROFILE
    $ErrorActionPreference = 'Continue'
    & sh (Join-Path $Root 'install.sh') --scope user *> $Out
    if ((Sha $F) -ne $psBytes) { Die 'install.sh and install.ps1 wrote different bytes' }
    & sh (Join-Path $Root 'uninstall.sh') --scope user *> $Out
    Pass 'install.sh and install.ps1 write identical settings'
  }
  Write-Host 'All installer checks passed.'
} finally {
  $env:USERPROFILE = $RealProfile
  if (Test-Path $T) { Remove-Item -Recurse -Force $T }
}
exit 0
