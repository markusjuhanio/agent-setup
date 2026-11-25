#!/bin/bash
# Continue gate: one automatic "continue" per turn in sessions that have a
# task list. The agent sometimes ends its turn early (e.g. after a command
# exits 0); this nudge replaces a manual `continue` from the owner.
# State per session in ${TMPDIR}/devin-continue-gate-<session_id>.json:
#   seen_todos = a successful todo_write ran this session (the session has a
#              task list, so a stop may be early)
# Legs:
# - PostToolUse todo_write: on tool_response.success, write {"seen_todos": true}
#   to the session state file. A failed todo_write changes nothing.
# - Stop: exit 0 when stop_hook_active (the blocked stop already got its
#   continue), when no state file exists (the session never ran todo_write),
#   or when seen_todos is not true. Otherwise print a block once — the next
#   stop carries stop_hook_active and passes, so it cannot loop.
# Registered in ~/.config/devin/config.json → hooks (canonical:
# ~/agent-setup/config/hooks.json via sync-devin-config.sh): PostToolUse on
# todo_write, Stop.
# Stdin: hook JSON (session_id, hook_event_name, tool_name, tool_response,
# stop_hook_active). Block = {"decision":"block","reason":...} on stdout +
# exit 2. Needs python3 (present on Devin machines).
set -euo pipefail
INPUT=$(cat) python3 - <<'PY'
import sys, json, re, os

try:
    d = json.loads(os.environ["INPUT"])
except Exception:
    sys.exit(0)
sid = re.sub(r"[^A-Za-z0-9_-]", "", str(d.get("session_id") or ""))
if not sid:
    sys.exit(0)
state_path = os.path.join(os.environ.get("TMPDIR", "/tmp"), f"devin-continue-gate-{sid}.json")

event = d.get("hook_event_name")
tool = d.get("tool_name", "")

if event == "PostToolUse" and tool == "todo_write":
    if (d.get("tool_response") or {}).get("success"):
        try:
            with open(state_path, "w") as f:
                json.dump({"seen_todos": True}, f)
        except Exception:
            pass
    sys.exit(0)

if event == "Stop":
    if d.get("stop_hook_active"):
        sys.exit(0)
    try:
        with open(state_path) as f:
            st = json.load(f)
    except Exception:
        sys.exit(0)
    if not isinstance(st, dict) or not st.get("seen_todos"):
        sys.exit(0)
    print(json.dumps({"decision": "block", "reason":
        "Continue check: this session has a task list, so the stop may be early. "
        "If work remains, continue it now. If the task is done or you are waiting "
        "for the owner, stop again right away — do not start new work."}))
    sys.exit(2)

sys.exit(0)
PY
