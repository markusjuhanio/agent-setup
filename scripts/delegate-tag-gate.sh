#!/bin/bash
# Advisory todo hook for the DELEGATE rule (~/agent-setup/global-rules.md).
# PostToolUse only: warns after a 4+ item todo list when items lack
# delegate:/self: tags, or when fewer than a third of the items are delegate:
# chunks. It never blocks the tool call.
# Registered in ~/agent-setup/config/hooks.json → PostToolUse, matcher "todo_write".
# Stdin: hook JSON {hook_event_name, tool_input: {todos: [{content, status, ...}]}}.
# Needs python3 for JSON parsing.
set -euo pipefail
INPUT=$(cat) python3 - <<'PY'
import sys, json, re, os
try:
    d = json.loads(os.environ["INPUT"])
except Exception:
    sys.exit(0)
if d.get("hook_event_name") != "PostToolUse":
    sys.exit(0)

todos = d.get("tool_input", {}).get("todos", []) or []
contents = [(t.get("content", "") if isinstance(t, dict) else "") for t in todos]
if len(contents) < 4:
    sys.exit(0)

is_tag = lambda s: re.match(r"^\s*(delegate|self)\s*:", s, re.I)
warnings = []
untagged = [c for c in contents if not is_tag(c)]
if untagged:
    warnings.append("tag todo items 'delegate:' or 'self:' when the list is large; untagged: " + "; ".join(untagged[:3]))

need = max(1, -(-len(contents) // 3))
got = sum(1 for c in contents if re.match(r"^\s*delegate\s*:", c, re.I))
if got < need:
    warnings.append(f"{got} of {len(contents)} items tagged delegate: (need at least {need}) — if a chunk is describable and worth a spawn, tag it delegate: and spawn it in the background (DELEGATE rule).")

if warnings:
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PostToolUse",
        "additionalContext": "\n".join(warnings)
    }}))
PY
