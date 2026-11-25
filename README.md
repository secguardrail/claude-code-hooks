# SecGuardRail for Claude Code

Check every Claude Code tool call before it runs. Block it, allow it, or hold it for a person, with one policy for your whole team and an audit log of every decision.

Claude Code's permission rules match command text. `Bash(git push:*)` does not stop `git -C . push`, `sh -c "git push"` or a script that pushes. A PreToolUse hook sees the call itself, so a policy can decide on what the command does, where it connects and which branch it touches.

## What this repository contains

| File | What it is |
| --- | --- |
| `settings.example.json` | The hook configuration SecGuardRail generates, with placeholders instead of a key |
| `install.sh` / `install.ps1` | Writes the hook entries into `.claude/settings.local.json` (project) or `~/.claude/settings.json` (user), keeps your existing settings, and makes a backup before writing |
| `uninstall.sh` / `uninstall.ps1` | Removes the SecGuardRail entries and restores the backup |
| `test/` | A blocked-action check you can run after installing (`blocked-action.sh` / `.ps1`), and the installer checks (`installer.sh` / `.ps1`) |
| `SHA256SUMS` | Checksums of the scripts, to verify your download before you run anything |

The installers stop and change nothing if your settings file is not valid JSON, if `disableAllHooks` is set, or if an event SecGuardRail uses already has another hook. Running them twice changes nothing. If the file has not changed since the install, the uninstaller puts it back byte for byte.

The hooks call `https://secguardrail.com/api/hooks/claude-code`. Read the scripts before you run them; they are short on purpose.

## Install

1. Create a workspace at [secguardrail.com/signup](https://secguardrail.com/signup?utm_source=github&utm_medium=repo&utm_campaign=claude-code-hooks) (Free plan: 1 developer).
2. In the dashboard, **Integrations → Claude Code → Add Agent**. Copy the key (`grcc_…`). It is shown once; SecGuardRail stores its hash, never the key.
3. Set the key in your shell, so it stays out of settings files and out of git:

   ```bash
   export GUARDRAIL_HOOK_KEY=grcc_...
   ```

   PowerShell: `$env:GUARDRAIL_HOOK_KEY = "grcc_..."`

4. Download, verify, then install the hooks (never pipe a download straight into a shell):

   ```bash
   git clone https://github.com/secguardrail/claude-code-hooks.git && cd claude-code-hooks
   shasum -a 256 -c SHA256SUMS       # Linux: sha256sum -c SHA256SUMS
   sh install.sh --scope project     # or --scope user
   ```

   PowerShell: compare `Get-FileHash .\install.ps1` with the line in `SHA256SUMS`, then run `powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -Scope project`.

5. Start Claude Code and ask it to read `.env`. The default **Block .env file access** policy denies it, and the event appears in **Activity**. Without starting Claude Code: `sh test/blocked-action.sh` (or `test\blocked-action.ps1`) sends the same hook call and expects a deny.

To remove the hooks: `sh uninstall.sh --scope project` (or `uninstall.ps1 -Scope project`).

## What the hooks do

One PreToolUse entry per tool class, each with an anchored matcher:

```json
{
  "matcher": "^(Bash|PowerShell)$",
  "hooks": [{
    "type": "http",
    "url": "https://secguardrail.com/api/hooks/claude-code",
    "headers": { "Authorization": "Bearer ${GUARDRAIL_HOOK_KEY}" },
    "allowedEnvVars": ["GUARDRAIL_HOOK_KEY"],
    "timeout": 10,
    "onFailure": "block"
  }]
}
```

- **Shell, file writes, file reads and MCP tools (`^mcp__.*`)** are checked before they run.
- **Prompts** that contain a credential, such as a GitHub token, are stopped before they are sent.
- **Tool results** are scored for prompt injection after the call; a hit marks the session and holds risky follow-up actions (network calls to unknown hosts, secret reads, `git push`).
- **Fail mode:** `onFailure: "block"` on shell, writes and MCP means the call does not run if SecGuardRail cannot answer. File reads use `continue` by default. Change it per tool class in **Settings → General**. `onFailure` needs Claude Code v2.1.295 or later.

## For a team

Put the same entries in Claude Code's managed settings so developers and agents cannot remove them, and set `allowManagedHooksOnly`. The dashboard's **Settings → Fleet deployment** generates install scripts and the managed-settings file for Windows, macOS and Linux (MDM-ready). If your managed settings use `allowedHttpHookUrls` or `httpHookAllowedEnvVars`, add `https://secguardrail.com/*` and `GUARDRAIL_HOOK_KEY` to them; otherwise the hooks cannot reach SecGuardRail and the fail mode decides.

## Honest limits

- A local administrator can edit managed settings. Tamper Protection policies stop the agent from editing hook files and settings; they do not stop an administrator.
- PostToolUse runs after the tool. It can warn the model or block it from continuing; it cannot undo the call.
- Claude Code does not send the repository name to hooks, so `repo` conditions apply to Policy Check API calls.

## Links

[Docs](https://secguardrail.com/docs?utm_source=github&utm_medium=repo&utm_campaign=claude-code-hooks#connect-claude-code) · [Claude Code security guide](https://secguardrail.com/claude-code-security?utm_source=github&utm_medium=repo&utm_campaign=claude-code-hooks) · [Pricing](https://secguardrail.com/?utm_source=github&utm_medium=repo&utm_campaign=claude-code-hooks#pricing) · Cursor: [cursor-hooks](https://github.com/secguardrail/cursor-hooks) · Codex: [codex-hooks](https://github.com/secguardrail/codex-hooks)

License: MIT. Security reports: info@secguardrail.com
