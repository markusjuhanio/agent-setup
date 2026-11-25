#!/bin/bash
# Gates on todo_write (DELEGATE rule, ~/agent-setup/global-rules.md):
# - PreToolUse: a todo list with 4+ items must tag every item `delegate:` or `self:` —
#   blocks the call until each item carries a tag, so the delegation decision is made
#   up front, not skipped silently. Lists under 4 items pass untagged.
# - PostToolUse: a 4+ item list needs at least a third of its items tagged
#   `delegate:` (ceil(n/3), min 1) or it gets a reminder to delegate describable
#   chunks worth a spawn.
# Registered in ~/.config/devin/config.json → hooks → PreToolUse + PostToolUse,
# matcher "todo_write".
# Stdin: hook JSON {hook_event_name, tool_input: {todos: [{content, status, ...}]}}.
# Block = {"decision":"block","reason":...} on stdout + exit 2; reminder =
# hookSpecificOutput.additionalContext (Devin hooks docs:
# docs.devin.ai/cli/extensibility/hooks/overview).
# Needs python3 for JSON parsing (present on Devin machines).
set -euo pipefail
INPUT=$(cat) python3 - <<'PY'
import sys, json, re, os
try:
    d = json.loads(os.environ["INPUT"])
except Exception:
    sys.exit(0)   # unparseable input: don't block the tool
todos = d.get("tool_input", {}).get("todos", []) or []
contents = [(t.get("content", "") if isinstance(t, dict) else "") for t in todos]
is_tag = lambda s: re.match(r"^\s*(delegate|self)\s*:", s, re.I)

if d.get("hook_event_name") == "PostToolUse":
    need = max(1, -(-len(todos) // 3))
    got = sum(1 for c in contents if re.match(r"^\s*delegate\s*:", c, re.I))
    if len(todos) >= 4 and got < need:
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": "PostToolUse",
            "additionalContext": (f"{got} of {len(todos)} items tagged delegate: "
                                  f"(need at least {need}) — if a chunk "
                                  "(tests, docs, a survey, server files) is describable and "
                                  "worth a spawn, tag it delegate: and spawn it in the "
                                  "background (DELEGATE rule).")}}))
    sys.exit(0)

# PreToolUse: every item needs a delegate:/self: tag when the list is big enough
if len(todos) < 4:
    sys.exit(0)
bad = [c for c in contents if not is_tag(c)]
if bad:
    print(json.dumps({
        "decision": "block",
        "reason": ("tag every todo item 'delegate:' or 'self:' (DELEGATE rule). "
                   "delegate: = a chunk a subagent owns (survey, docs, tests); "
                   "self: = main-agent work. Untagged: " + "; ".join(bad[:3]))
    }))
    sys.exit(2)
PY
