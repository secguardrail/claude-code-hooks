#!/bin/sh
# Installer checks in a temporary HOME; your real Claude Code settings are not touched.
#   sh test/installer.sh
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export HOME="$T/home"
F="$HOME/.claude/settings.json"
mkdir -p "$HOME/.claude"

pass() { echo "PASS  $1"; }
die() { echo "FAIL  $1" >&2; exit 1; }
sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
install() { sh "$ROOT/install.sh" "$@" >"$T/out" 2>&1; }
uninstall() { sh "$ROOT/uninstall.sh" "$@" >"$T/out" 2>&1; }

# 1. An existing user settings file with odd formatting (4-space indent, CRLF), so a
#    rewrite would show up in the hash
printf '{\r\n    "model": "opus",\r\n    "permissions": { "allow": ["Bash(npm test)"] },\r\n    "hooks": { "Notification": [], "SessionStart": [ { "hooks": [ { "type": "command", "command": "echo hi" } ] } ] }\r\n}\r\n' > "$F"
ORIG=$(sha "$F")

install --scope user || { cat "$T/out"; die "install on an existing file"; }
[ -f "$F.secguardrail-backup" ] || die "backup was not written"
[ "$(sha "$F.secguardrail-backup")" = "$ORIG" ] || die "backup differs from the original"
python3 - "$F" <<'PY' || die "merged settings are wrong"
import json, sys
c = json.load(open(sys.argv[1], encoding="utf-8"))
url = "https://secguardrail.com/api/hooks/claude-code"
assert c["model"] == "opus" and c["permissions"] == {"allow": ["Bash(npm test)"]}
assert c["hooks"]["SessionStart"][0]["hooks"][0]["command"] == "echo hi"
pre = c["hooks"]["PreToolUse"]
assert [g["matcher"] for g in pre] == ["^(Bash|PowerShell)$", "^(Edit|MultiEdit|Write|NotebookEdit)$", "^(Read|Grep|Glob)$", "^mcp__.*"]
assert [g["hooks"][0]["onFailure"] for g in pre] == ["block", "block", "continue", "block"]
for ev in ["PostToolUse", "UserPromptSubmit", "PostToolUseFailure", "Stop", "SubagentStop", "Notification", "PreCompact", "SessionEnd"]:
    assert c["hooks"][ev][0]["hooks"][0]["url"] == url, ev
assert "grcc_" not in open(sys.argv[1], encoding="utf-8").read()
PY
pass "install merges into existing settings and writes a byte-identical backup"

AFTER=$(sha "$F")
install --scope user || die "second install"
[ "$(sha "$F")" = "$AFTER" ] || die "second install changed the file"
[ "$(sha "$F.secguardrail-backup")" = "$ORIG" ] || die "second install changed the backup"
pass "running install again changes nothing"

uninstall --scope user || die "uninstall"
[ "$(sha "$F")" = "$ORIG" ] || die "uninstall did not restore the original bytes"
[ ! -e "$F.secguardrail-backup" ] || die "backup left behind"
pass "uninstall restores the original byte for byte"

printf '{ "model": "opus", ' > "$F"
BAD=$(sha "$F")
if install --scope user; then die "invalid JSON was accepted"; fi
grep -q "not valid JSON" "$T/out" || die "no clear message for invalid JSON"
[ "$(sha "$F")" = "$BAD" ] && [ ! -e "$F.secguardrail-backup" ] || die "invalid JSON case changed something"
pass "refuses a file that is not valid JSON, changes nothing"

printf '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"my-own-check"}]}]}}\n' > "$F"
BAD=$(sha "$F")
if install --scope user; then die "conflicting PreToolUse hook was accepted"; fi
grep -q "already has a PreToolUse hook" "$T/out" || die "no clear message for a conflicting hook"
[ "$(sha "$F")" = "$BAD" ] && [ ! -e "$F.secguardrail-backup" ] || die "conflict case changed something"
pass "refuses an existing hook on the same event, changes nothing"

printf '{"disableAllHooks": true}\n' > "$F"
if install --scope user; then die "disableAllHooks was accepted"; fi
pass "refuses settings with disableAllHooks"

printf '{"model": "opus"}\n' > "$F"
ORIG=$(sha "$F")
install --scope user || die "install for the changed-after case"
python3 - "$F" <<'PY'
import json, sys
c = json.load(open(sys.argv[1], encoding="utf-8"))
c["theme"] = "dark"
open(sys.argv[1], "w", encoding="utf-8").write(json.dumps(c, indent=2))
PY
uninstall --scope user || die "uninstall after a later change"
python3 - "$F" <<'PY' || die "a later change was lost or hooks were left"
import json, sys
assert json.load(open(sys.argv[1], encoding="utf-8")) == {"model": "opus", "theme": "dark"}
PY
[ -f "$F.secguardrail-backup" ] || die "backup should stay when the file changed"
rm -f "$F.secguardrail-backup"
pass "uninstall keeps settings changed after the install"

rm -f "$F"
install --scope user || die "install with no settings file"
[ -f "$F.secguardrail-absent" ] || die "no marker for a new file"
uninstall --scope user || die "uninstall of a new file"
[ ! -e "$F" ] && [ ! -e "$F.secguardrail-absent" ] || die "new file not removed"
pass "a settings file the installer created is removed again"

mkdir -p "$T/repo"
install --scope project --project-dir "$T/repo" || die "project install"
[ -f "$T/repo/.claude/settings.local.json" ] || die "project file missing"
uninstall --scope project --project-dir "$T/repo" || die "project uninstall"
[ ! -e "$T/repo/.claude/settings.local.json" ] || die "project file not removed"
pass "project scope writes and removes .claude/settings.local.json"

echo "All installer checks passed."
