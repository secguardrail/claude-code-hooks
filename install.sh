#!/bin/sh
# SecGuardRail for Claude Code: adds the SecGuardRail hooks to your Claude Code settings.
#
#   sh install.sh [--scope user|project] [--project-dir DIR]
#
#   --scope user      ~/.claude/settings.json (default)
#   --scope project   DIR/.claude/settings.local.json (DIR is the current folder unless set)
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
#
# Needs python3 (preinstalled on most macOS and Linux systems) to edit JSON safely.
set -eu

SCOPE=user
PROJECT_DIR=$(pwd)
usage() { sed -n '4,7p' "$0" | sed 's/^# \{0,1\}//'; }
while [ $# -gt 0 ]; do
  case "$1" in
    --scope) [ $# -ge 2 ] || { usage >&2; exit 2; }; SCOPE=$2; shift 2 ;;
    --scope=*) SCOPE=${1#--scope=}; shift ;;
    --project-dir) [ $# -ge 2 ] || { usage >&2; exit 2; }; PROJECT_DIR=$2; shift 2 ;;
    --project-dir=*) PROJECT_DIR=${1#--project-dir=}; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "SecGuardRail: unknown option $1" >&2; usage >&2; exit 2 ;;
  esac
done
case "$SCOPE" in
  user) FILE="$HOME/.claude/settings.json" ;;
  project) FILE="$PROJECT_DIR/.claude/settings.local.json" ;;
  *) echo "SecGuardRail: --scope must be user or project" >&2; exit 2 ;;
esac
command -v python3 >/dev/null 2>&1 || { echo "SecGuardRail: python3 is needed to edit JSON safely. Install it, then run this again. Nothing was changed." >&2; exit 1; }

python3 - install "$FILE" <<'SECGUARDRAIL_PY'
DATA = {"snippet": r'''{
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
'''}
import json, os, sys

ACTION, PATH = sys.argv[1], sys.argv[2]
URL = "https://secguardrail.com/api/hooks/claude-code"
BAK = PATH + ".secguardrail-backup"
ABSENT = PATH + ".secguardrail-absent"


def say(msg):
    sys.stdout.write("SecGuardRail: " + msg + "\n")


def fail(msg):
    sys.stderr.write("SecGuardRail: " + msg + "\n")
    sys.exit(1)


def ours(h):
    return isinstance(h, dict) and h.get("url") == URL


def parse(raw):
    if raw.startswith(b"\xef\xbb\xbf"):
        raw = raw[3:]
    text = raw.decode("utf-8")
    if not text.strip():
        return {}
    return json.loads(text)


def read(path):
    with open(path, "rb") as f:
        return f.read()


def strip(cfg):
    """cfg without anything SecGuardRail added"""
    hooks = cfg.get("hooks")
    if not isinstance(hooks, dict):
        return cfg
    out, new_hooks = dict(cfg), {}
    for event, groups in hooks.items():
        if not isinstance(groups, list):
            new_hooks[event] = groups
            continue
        kept, touched = [], False
        for g in groups:
            hs = g.get("hooks") if isinstance(g, dict) else None
            if isinstance(hs, list) and any(ours(h) for h in hs):
                touched = True
                rest = [h for h in hs if not ours(h)]
                if rest:
                    g = dict(g)
                    g["hooks"] = rest
                    kept.append(g)
            else:
                kept.append(g)
        if kept or not touched:
            new_hooks[event] = kept
    if new_hooks or not hooks:
        out["hooks"] = new_hooks
    else:
        del out["hooks"]
    return out


def norm(cfg):
    """For comparisons: cfg without our hooks, empty event lists or an empty hooks object"""
    c = strip(cfg)
    h = c.get("hooks")
    if isinstance(h, dict):
        h = {k: v for k, v in h.items() if v != []}
        if h:
            c["hooks"] = h
        else:
            del c["hooks"]
    return c


def dump(cfg):
    return (json.dumps(cfg, indent=2, ensure_ascii=False) + "\n").encode("utf-8")


def write(path, data):
    d = os.path.dirname(path)
    if d:
        os.makedirs(d, exist_ok=True)
    tmp = path + ".secguardrail-tmp"
    with open(tmp, "wb") as f:
        f.write(data)
    os.replace(tmp, path)


def remove_markers():
    for p in (BAK, ABSENT):
        if os.path.exists(p):
            os.remove(p)


def install():
    snippet = json.loads(DATA["snippet"])["hooks"]
    exists = os.path.isfile(PATH)
    raw = read(PATH) if exists else b""
    try:
        cfg = parse(raw)
    except (ValueError, UnicodeDecodeError) as e:
        fail("%s is not valid JSON (%s). Fix it, then run this again. Nothing was changed." % (PATH, e))
    if not isinstance(cfg, dict):
        fail("%s does not hold a JSON object. Nothing was changed." % PATH)
    if "hooks" in cfg and not isinstance(cfg["hooks"], dict):
        fail("%s has a \"hooks\" value that is not an object. Nothing was changed." % PATH)
    if cfg.get("disableAllHooks") is True:
        fail("%s sets disableAllHooks, so no hook would run. Remove that setting, then run this again. Nothing was changed." % PATH)
    base = strip(cfg)
    for event in snippet:
        groups = base.get("hooks", {}).get(event)
        if groups is None:
            continue
        if not isinstance(groups, list):
            fail("%s has a %s value that is not a list. Nothing was changed." % (PATH, event))
        if any(isinstance(g, dict) and g.get("hooks") for g in groups):
            fail("%s already has a %s hook that is not from SecGuardRail. Merge the two by hand (see settings.example.json) or remove yours, then run this again. Nothing was changed." % (PATH, event))
    merged = dict(base)
    merged["hooks"] = dict(base.get("hooks", {}))
    for event, groups in snippet.items():
        merged["hooks"][event] = groups
    if exists and merged == cfg:
        say("already installed in %s; nothing to change." % PATH)
        return
    # A backup taken while our hooks were already in the file holds the original: keep it
    if base == cfg or not (os.path.exists(BAK) or os.path.exists(ABSENT)):
        remove_markers()
        if exists:
            write(BAK, raw)
        else:
            write(ABSENT, b"This settings file did not exist before SecGuardRail was installed.\n")
    write(PATH, dump(merged))
    say("hooks added to %s." % PATH)
    say("backup: %s" % (BAK if os.path.exists(BAK) else "none, the file is new (uninstall removes it again)"))
    if not os.environ.get("GUARDRAIL_HOOK_KEY"):
        say("GUARDRAIL_HOOK_KEY is not set in this shell. Set it before you start Claude Code.")


def uninstall():
    if not os.path.isfile(PATH):
        remove_markers()
        say("%s does not exist; nothing to remove." % PATH)
        return
    try:
        cfg = parse(read(PATH))
    except (ValueError, UnicodeDecodeError) as e:
        fail("%s is not valid JSON (%s). Fix it or restore %s by hand. Nothing was changed." % (PATH, e, BAK))
    if not isinstance(cfg, dict):
        fail("%s does not hold a JSON object. Nothing was changed." % PATH)
    base = strip(cfg)
    if os.path.exists(ABSENT):
        if base == {}:
            os.remove(PATH)
            say("removed %s (it did not exist before SecGuardRail)." % PATH)
        else:
            write(PATH, dump(base))
            say("SecGuardRail hooks removed from %s; settings added since the install were kept." % PATH)
        os.remove(ABSENT)
        return
    if os.path.exists(BAK):
        try:
            orig = parse(read(BAK))
        except (ValueError, UnicodeDecodeError):
            orig = None
        if isinstance(orig, dict) and norm(cfg) == norm(orig):
            write(PATH, read(BAK))
            os.remove(BAK)
            say("restored %s byte for byte from the backup." % PATH)
        else:
            write(PATH, dump(base))
            say("%s changed after the install: SecGuardRail hooks removed, your changes kept. The original is still in %s." % (PATH, BAK))
        return
    if base != cfg:
        write(PATH, dump(base))
        say("SecGuardRail hooks removed from %s (no backup was found)." % PATH)
    else:
        say("no SecGuardRail hooks in %s; nothing to remove." % PATH)


if ACTION == "install":
    install()
else:
    uninstall()
SECGUARDRAIL_PY
