# SecGuardRail for Claude Code: adds the SecGuardRail hooks to your Claude Code settings.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 [-Scope user|project] [-ProjectDir DIR]
#
#   -Scope user      %USERPROFILE%\.claude\settings.json (default)
#   -Scope project   DIR\.claude\settings.local.json (DIR is the current folder unless set)
#
# What it does:
#   - Keeps every setting you already have and adds the SecGuardRail entries:
#     one PreToolUse entry per tool class, one PostToolUse entry and the
#     lifecycle events (the settings shown in settings.example.json).
#   - Saves the file as FILE.secguardrail-backup before it writes, so the
#     uninstaller can put the original back byte for byte.
#   - Changes nothing and exits 1 when the file is not valid JSON, when hooks
#     are turned off (disableAllHooks), or when one of these events already
#     has a hook that is not from SecGuardRail.
#   - Running it again changes nothing.
# The key is not written anywhere: the hooks read it from GUARDRAIL_HOOK_KEY.
param(
  [ValidateSet('user', 'project')][string]$Scope = 'user',
  [string]$ProjectDir = (Get-Location).Path
)
$UserHome = if ($env:USERPROFILE) { $env:USERPROFILE } else { $HOME }
$File = if ($Scope -eq 'user') { Join-Path $UserHome '.claude\settings.json' } else { Join-Path $ProjectDir '.claude\settings.local.json' }
# The hook configuration the SecGuardRail dashboard generates (Integrations > Claude Code)
$SnippetJson = @'
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "^(Bash|PowerShell)$",
        "hooks": [
          {
            "type": "http",
            "url": "https://secguardrail.com/api/hooks/claude-code",
            "headers": {
              "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}"
            },
            "allowedEnvVars": [
              "GUARDRAIL_HOOK_KEY"
            ],
            "timeout": 10,
            "onFailure": "block"
          }
        ]
      },
      {
        "matcher": "^(Edit|MultiEdit|Write|NotebookEdit)$",
        "hooks": [
          {
            "type": "http",
            "url": "https://secguardrail.com/api/hooks/claude-code",
            "headers": {
              "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}"
            },
            "allowedEnvVars": [
              "GUARDRAIL_HOOK_KEY"
            ],
            "timeout": 10,
            "onFailure": "block"
          }
        ]
      },
      {
        "matcher": "^(Read|Grep|Glob)$",
        "hooks": [
          {
            "type": "http",
            "url": "https://secguardrail.com/api/hooks/claude-code",
            "headers": {
              "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}"
            },
            "allowedEnvVars": [
              "GUARDRAIL_HOOK_KEY"
            ],
            "timeout": 10,
            "onFailure": "continue"
          }
        ]
      },
      {
        "matcher": "^mcp__.*",
        "hooks": [
          {
            "type": "http",
            "url": "https://secguardrail.com/api/hooks/claude-code",
            "headers": {
              "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}"
            },
            "allowedEnvVars": [
              "GUARDRAIL_HOOK_KEY"
            ],
            "timeout": 10,
            "onFailure": "block"
          }
        ]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "^(Bash|PowerShell)$|^(Edit|MultiEdit|Write|NotebookEdit)$|^(Read|Grep|Glob)$|^mcp__.*|^(WebFetch|WebSearch)$",
        "hooks": [
          {
            "type": "http",
            "url": "https://secguardrail.com/api/hooks/claude-code",
            "headers": {
              "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}"
            },
            "allowedEnvVars": [
              "GUARDRAIL_HOOK_KEY"
            ],
            "timeout": 10,
            "onFailure": "continue"
          }
        ]
      }
    ],
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "http",
            "url": "https://secguardrail.com/api/hooks/claude-code",
            "headers": {
              "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}"
            },
            "allowedEnvVars": [
              "GUARDRAIL_HOOK_KEY"
            ],
            "timeout": 5,
            "onFailure": "continue"
          }
        ]
      }
    ],
    "PostToolUseFailure": [
      {
        "hooks": [
          {
            "type": "http",
            "url": "https://secguardrail.com/api/hooks/claude-code",
            "headers": {
              "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}"
            },
            "allowedEnvVars": [
              "GUARDRAIL_HOOK_KEY"
            ],
            "timeout": 5,
            "onFailure": "continue"
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "http",
            "url": "https://secguardrail.com/api/hooks/claude-code",
            "headers": {
              "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}"
            },
            "allowedEnvVars": [
              "GUARDRAIL_HOOK_KEY"
            ],
            "timeout": 5,
            "onFailure": "continue"
          }
        ]
      }
    ],
    "SubagentStop": [
      {
        "hooks": [
          {
            "type": "http",
            "url": "https://secguardrail.com/api/hooks/claude-code",
            "headers": {
              "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}"
            },
            "allowedEnvVars": [
              "GUARDRAIL_HOOK_KEY"
            ],
            "timeout": 5,
            "onFailure": "continue"
          }
        ]
      }
    ],
    "Notification": [
      {
        "hooks": [
          {
            "type": "http",
            "url": "https://secguardrail.com/api/hooks/claude-code",
            "headers": {
              "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}"
            },
            "allowedEnvVars": [
              "GUARDRAIL_HOOK_KEY"
            ],
            "timeout": 5,
            "onFailure": "continue"
          }
        ]
      }
    ],
    "PreCompact": [
      {
        "hooks": [
          {
            "type": "http",
            "url": "https://secguardrail.com/api/hooks/claude-code",
            "headers": {
              "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}"
            },
            "allowedEnvVars": [
              "GUARDRAIL_HOOK_KEY"
            ],
            "timeout": 5,
            "onFailure": "continue"
          }
        ]
      }
    ],
    "SessionEnd": [
      {
        "hooks": [
          {
            "type": "http",
            "url": "https://secguardrail.com/api/hooks/claude-code",
            "headers": {
              "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}"
            },
            "allowedEnvVars": [
              "GUARDRAIL_HOOK_KEY"
            ],
            "timeout": 5,
            "onFailure": "continue"
          }
        ]
      }
    ]
  }
}
'@
$ErrorActionPreference = 'Stop'
$Bak = "$File.secguardrail-backup"
$Absent = "$File.secguardrail-absent"
$Utf8Strict = New-Object System.Text.UTF8Encoding($false, $true)

function Say([string]$Message) { Write-Host "SecGuardRail: $Message" }
function Fail([string]$Message) { [Console]::Error.WriteLine("SecGuardRail: $Message"); exit 1 }

# JSON text -> ordered dictionaries and lists; blank text is an empty object
function ConvertTo-Plain($Value) {
  if ($null -eq $Value) { return $null }
  if ($Value -is [Management.Automation.PSCustomObject]) {
    $h = [ordered]@{}
    foreach ($p in $Value.PSObject.Properties) { $h[$p.Name] = ConvertTo-Plain $p.Value }
    return $h
  }
  if ($Value -is [Array]) {
    $list = New-Object Collections.ArrayList
    foreach ($i in $Value) { [void]$list.Add((ConvertTo-Plain $i)) }
    return ,$list
  }
  return $Value
}
function Read-JsonBytes([byte[]]$Bytes) {
  $start = 0
  if ($Bytes.Length -ge 3 -and $Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF) { $start = 3 }
  $text = $Utf8Strict.GetString($Bytes, $start, $Bytes.Length - $start)
  if (-not $text.Trim()) { return [ordered]@{} }
  $parsed = ConvertFrom-Json -InputObject $text
  if ($parsed -isnot [Management.Automation.PSCustomObject]) { throw 'the file does not hold a JSON object' }
  return ConvertTo-Plain $parsed
}
function Test-Dict($v) { return $v -is [Collections.IDictionary] }
function Test-List($v) { return ($v -is [Collections.IList]) -and -not ($v -is [Collections.IDictionary]) }

# Same layout as Python's json.dumps(indent=2, ensure_ascii=False), so sh and ps1 write the same bytes
function ConvertTo-JsonText($Value, [string]$Indent = '', [switch]$Compact, [switch]$Sorted) {
  $nl = if ($Compact) { '' } else { "`n" }
  $step = if ($Compact) { '' } else { '  ' }
  $sep = if ($Compact) { ':' } else { ': ' }
  if ($null -eq $Value) { return 'null' }
  if ($Value -is [bool]) { if ($Value) { return 'true' } else { return 'false' } }
  if ($Value -is [string]) {
    $sb = New-Object Text.StringBuilder
    [void]$sb.Append('"')
    foreach ($ch in $Value.ToCharArray()) {
      switch ($ch) {
        '"' { [void]$sb.Append('\"') }
        '\' { [void]$sb.Append('\\') }
        "`n" { [void]$sb.Append('\n') }
        "`r" { [void]$sb.Append('\r') }
        "`t" { [void]$sb.Append('\t') }
        "`b" { [void]$sb.Append('\b') }
        "`f" { [void]$sb.Append('\f') }
        default {
          if ([int]$ch -lt 0x20) { [void]$sb.Append(('\u{0:x4}' -f [int]$ch)) } else { [void]$sb.Append($ch) }
        }
      }
    }
    [void]$sb.Append('"')
    return $sb.ToString()
  }
  if ($Value -is [int] -or $Value -is [long] -or $Value -is [decimal] -or $Value -is [double] -or $Value -is [single]) {
    return ([IFormattable]$Value).ToString($null, [Globalization.CultureInfo]::InvariantCulture)
  }
  $inner = $Indent + $step
  if (Test-Dict $Value) {
    if ($Value.Count -eq 0) { return '{}' }
    $keys = @($Value.Keys)
    if ($Sorted) { $keys = @($keys | Sort-Object -CaseSensitive) }
    $parts = foreach ($k in $keys) { $inner + (ConvertTo-JsonText ([string]$k)) + $sep + (ConvertTo-JsonText $Value[$k] $inner -Compact:$Compact -Sorted:$Sorted) }
    return '{' + $nl + (@($parts) -join (',' + $nl)) + $nl + $Indent + '}'
  }
  if (Test-List $Value) {
    if ($Value.Count -eq 0) { return '[]' }
    $parts = foreach ($i in $Value) { $inner + (ConvertTo-JsonText $i $inner -Compact:$Compact -Sorted:$Sorted) }
    return '[' + $nl + (@($parts) -join (',' + $nl)) + $nl + $Indent + ']'
  }
  throw "cannot write a value of type $($Value.GetType().Name) as JSON"
}
function Get-Canonical($Value) { return ConvertTo-JsonText $Value -Compact -Sorted }
function Get-JsonBytes($Value) { return [Text.Encoding]::UTF8.GetBytes((ConvertTo-JsonText $Value) + "`n") }
function Write-Bytes([string]$Path, [byte[]]$Bytes) {
  $dir = Split-Path -Parent $Path
  if ($dir -and -not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Force -Path $dir) }
  $tmp = "$Path.secguardrail-tmp"
  [IO.File]::WriteAllBytes($tmp, $Bytes)
  Move-Item -Force -LiteralPath $tmp -Destination $Path
}
function Remove-Markers { foreach ($p in @($Bak, $Absent)) { if (Test-Path -LiteralPath $p) { Remove-Item -Force -LiteralPath $p } } }
function Copy-Dict($d) { $c = [ordered]@{}; foreach ($k in @($d.Keys)) { $c[$k] = $d[$k] }; return $c }
$Url = 'https://secguardrail.com/api/hooks/claude-code'

function Test-Ours($h) { return (Test-Dict $h) -and $h.Contains('url') -and ($h['url'] -eq $Url) }

# The settings without anything SecGuardRail added
function Remove-Ours($Cfg) {
  if (-not $Cfg.Contains('hooks') -or -not (Test-Dict $Cfg['hooks'])) { return $Cfg }
  $hooks = $Cfg['hooks']
  $out = Copy-Dict $Cfg
  $newHooks = [ordered]@{}
  foreach ($event in @($hooks.Keys)) {
    $groups = $hooks[$event]
    if (-not (Test-List $groups)) { $newHooks[$event] = $groups; continue }
    $kept = New-Object Collections.ArrayList
    $touched = $false
    foreach ($g in $groups) {
      $hs = $null
      if ((Test-Dict $g) -and $g.Contains('hooks')) { $hs = $g['hooks'] }
      $hasOurs = $false
      if (Test-List $hs) { foreach ($h in $hs) { if (Test-Ours $h) { $hasOurs = $true } } }
      if ($hasOurs) {
        $touched = $true
        $rest = New-Object Collections.ArrayList
        foreach ($h in $hs) { if (-not (Test-Ours $h)) { [void]$rest.Add($h) } }
        if ($rest.Count -gt 0) { $g2 = Copy-Dict $g; $g2['hooks'] = $rest; [void]$kept.Add($g2) }
      } else { [void]$kept.Add($g) }
    }
    if ($kept.Count -gt 0 -or -not $touched) { $newHooks[$event] = $kept }
  }
  if ($newHooks.Count -gt 0 -or $hooks.Count -eq 0) { $out['hooks'] = $newHooks } else { $out.Remove('hooks') }
  return $out
}

function Get-Norm($Cfg) {
  # For comparisons: the settings without our hooks, empty event lists or an empty hooks object
  $c = Remove-Ours $Cfg
  if ($c.Contains('hooks') -and (Test-Dict $c['hooks'])) {
    $h = [ordered]@{}
    foreach ($k in @($c['hooks'].Keys)) { $v = $c['hooks'][$k]; if (-not ((Test-List $v) -and $v.Count -eq 0)) { $h[$k] = $v } }
    if ($h.Count -gt 0) { $c['hooks'] = $h } else { $c.Remove('hooks') }
  }
  return $c
}

function Invoke-Install {
  $snippet = (Read-JsonBytes ([Text.Encoding]::UTF8.GetBytes($SnippetJson)))['hooks']
  $exists = Test-Path -LiteralPath $File -PathType Leaf
  [byte[]]$raw = [byte[]]@()
  if ($exists) { $raw = [IO.File]::ReadAllBytes($File) }
  try { $cfg = Read-JsonBytes $raw } catch { Fail "$File is not valid JSON ($($_.Exception.Message)). Fix it, then run this again. Nothing was changed." }
  if ($cfg.Contains('hooks') -and -not (Test-Dict $cfg['hooks'])) { Fail "$File has a `"hooks`" value that is not an object. Nothing was changed." }
  if ($cfg.Contains('disableAllHooks') -and $cfg['disableAllHooks'] -is [bool] -and $cfg['disableAllHooks']) {
    Fail "$File sets disableAllHooks, so no hook would run. Remove that setting, then run this again. Nothing was changed."
  }
  $base = Remove-Ours $cfg
  $baseHooks = [ordered]@{}
  if ($base.Contains('hooks')) { $baseHooks = $base['hooks'] }
  foreach ($event in @($snippet.Keys)) {
    if (-not $baseHooks.Contains($event)) { continue }
    $groups = $baseHooks[$event]
    if (-not (Test-List $groups)) { Fail "$File has a $event value that is not a list. Nothing was changed." }
    foreach ($g in $groups) {
      if ((Test-Dict $g) -and $g.Contains('hooks') -and (Test-List $g['hooks']) -and $g['hooks'].Count -gt 0) {
        Fail "$File already has a $event hook that is not from SecGuardRail. Merge the two by hand (see settings.example.json) or remove yours, then run this again. Nothing was changed."
      }
    }
  }
  $merged = Copy-Dict $base
  $mergedHooks = Copy-Dict $baseHooks
  foreach ($event in @($snippet.Keys)) { $mergedHooks[$event] = $snippet[$event] }
  $merged['hooks'] = $mergedHooks
  if ($exists -and (Get-Canonical $merged) -eq (Get-Canonical $cfg)) { Say "already installed in $File; nothing to change."; return }
  # A backup taken while our hooks were already in the file holds the original: keep it
  $hadOurs = (Get-Canonical $base) -ne (Get-Canonical $cfg)
  if (-not $hadOurs -or -not ((Test-Path -LiteralPath $Bak) -or (Test-Path -LiteralPath $Absent))) {
    Remove-Markers
    if ($exists) { Write-Bytes $Bak $raw }
    else { Write-Bytes $Absent ([Text.Encoding]::UTF8.GetBytes("This settings file did not exist before SecGuardRail was installed.`n")) }
  }
  Write-Bytes $File (Get-JsonBytes $merged)
  Say "hooks added to $File."
  if (Test-Path -LiteralPath $Bak) { Say "backup: $Bak" } else { Say 'backup: none, the file is new (uninstall removes it again)' }
  if (-not $env:GUARDRAIL_HOOK_KEY) { Say 'GUARDRAIL_HOOK_KEY is not set in this session. Set it before you start Claude Code.' }
}

function Invoke-Uninstall {
  if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { Remove-Markers; Say "$File does not exist; nothing to remove."; return }
  try { $cfg = Read-JsonBytes ([IO.File]::ReadAllBytes($File)) } catch { Fail "$File is not valid JSON ($($_.Exception.Message)). Fix it or restore $Bak by hand. Nothing was changed." }
  $base = Remove-Ours $cfg
  if (Test-Path -LiteralPath $Absent) {
    if ($base.Count -eq 0) { Remove-Item -Force -LiteralPath $File; Say "removed $File (it did not exist before SecGuardRail)." }
    else { Write-Bytes $File (Get-JsonBytes $base); Say "SecGuardRail hooks removed from $File; settings added since the install were kept." }
    Remove-Item -Force -LiteralPath $Absent
    return
  }
  if (Test-Path -LiteralPath $Bak) {
    $origBytes = [IO.File]::ReadAllBytes($Bak)
    $same = $false
    try { $same = (Get-Canonical (Get-Norm (Read-JsonBytes $origBytes))) -eq (Get-Canonical (Get-Norm $cfg)) } catch { $same = $false }
    if ($same) {
      Write-Bytes $File $origBytes
      Remove-Item -Force -LiteralPath $Bak
      Say "restored $File byte for byte from the backup."
    } else {
      Write-Bytes $File (Get-JsonBytes $base)
      Say "$File changed after the install: SecGuardRail hooks removed, your changes kept. The original is still in $Bak."
    }
    return
  }
  if ((Get-Canonical $base) -ne (Get-Canonical $cfg)) { Write-Bytes $File (Get-JsonBytes $base); Say "SecGuardRail hooks removed from $File (no backup was found)." }
  else { Say "no SecGuardRail hooks in $File; nothing to remove." }
}
Invoke-Install
exit 0
