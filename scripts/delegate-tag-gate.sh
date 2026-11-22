#!/bin/bash
# PreToolUse gate on todo_write (DELEGATE rule, ~/agent-setup/global-rules.md): a todo list
# with 4+ items must tag every item `delegate:` or `self:` — blocks the call until each
# item carries a tag, so the delegation decision is made up front, not skipped silently.
# Lists under 4 items pass untagged (trivial work needs no split). Registered in
# ~/.config/devin/config.json → hooks → PreToolUse, matcher "todo_write".
# Stdin: hook JSON {tool_input: {todos: [{content, status, ...}]}}. Block = JSON decision
# on stdout + exit 2 (Devin hooks docs: decision/reason JSON, exit codes — docs.devin.ai/cli/extensibility/hooks/overview).
# Needs python3 for JSON parsing (present on Devin machines).
set -euo pipefail
INPUT=$(cat) python3 - <<'PY'
import sys, json, re, os
try:
    d = json.loads(os.environ["INPUT"])
except Exception:
    sys.exit(0)   # unparseable input: don't block the tool
todos = d.get("tool_input", {}).get("todos", []) or []
if len(todos) < 4:
    sys.exit(0)
bad = [t.get("content", "") for t in todos
       if not re.match(r"^\s*(delegate|self)\s*:", t.get("content", ""), re.I)]
if bad:
    print(json.dumps({
        "decision": "block",
        "reason": ("tag every todo item 'delegate:' or 'self:' (DELEGATE rule). "
                   "delegate: = a chunk a subagent owns (survey, docs, tests); "
                   "self: = main-agent work. Untagged: " + "; ".join(bad[:3]))
    }))
    sys.exit(2)
PY
