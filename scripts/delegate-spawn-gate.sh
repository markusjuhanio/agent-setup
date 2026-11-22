#!/bin/bash
# Spawn gate for the DELEGATE rule (~/agent-setup/global-rules.md): a `delegate:`
# todo item means a subagent owns the chunk, so tagging must lead to a spawn.
# State per session in ${TMPDIR}/devin-delegate-spawn-<session_id>.json:
#   spawns   = successful run_subagent calls (review-profile spawns count too:
#              a todo item tagged delegate: for the review step needs them).
#              Residual: the budget is not per-item — one review spawn can also
#              cover one unrelated pending/completed delegate: item.
#   done     = {content: count} of delegate: items already marked completed
#              (each consumed one spawn; counts keep duplicate items apart)
#   delegate = latest applied todo_write's delegate:-tagged items
#              [{content, status}] — a list, so identical items count twice
#   items    = contents of every applied todo_write (any tag) — an all-self
#              write whose tag-stripped contents overlap the known ones by less
#              than half is a subagent's own list (hook events share the parent's
#              session_id): ignored, so a subagent cannot wipe the parent's
#              delegate state. Residuals: a foreign list sharing half or more of
#              its items is admitted (self-heals on the parent's next write);
#              a parent all-self rewrite keeping less than half known contents
#              is ignored too — escapes: a pure retag write or an empty
#              todos: [] write, which clears delegate.
#   seen_todos = a todo_write has been applied this session (gates spawns:
#              planning survey spawns before the first todo list do not fund
#              implementation chunks)
# Rules:
# - PostToolUse run_subagent: spawns += 1.
# - PreToolUse todo_write: completing delegate: items beyond the spawn count
#   blocks — spawn the chunk or retag it self: first.
# - PostToolUse todo_write (success only): commits completed delegate: items
#   to done and refreshes the delegate list (retagging self: removes the item
#   = opt-out; a failed todo_write changes nothing).
# - Stop: pending delegate: items beyond remaining spawn budget
#   (spawns - done) block once per turn (stop_hook_active lets the next stop
#   through, same as review-gate.sh). Escape: spawn the chunks, retag self:,
#   or let it stop.
# Registered in ~/.config/devin/config.json → hooks: PreToolUse + PostToolUse
# on todo_write, PostToolUse on run_subagent, Stop.
# Stdin: hook JSON (session_id, hook_event_name, tool_name, tool_input,
# tool_response, stop_hook_active). Block = {"decision":"block","reason":...}
# on stdout + exit 2. Needs python3 (present on Devin machines).
set -euo pipefail
INPUT=$(cat) python3 - <<'PY'
import sys, json, re, os
from collections import Counter

try:
    d = json.loads(os.environ["INPUT"])
except Exception:
    sys.exit(0)
sid = re.sub(r"[^A-Za-z0-9_-]", "", str(d.get("session_id") or ""))
if not sid:
    sys.exit(0)
state_path = os.path.join(os.environ.get("TMPDIR", "/tmp"), f"devin-delegate-spawn-{sid}.json")

def load():
    try:
        with open(state_path) as f:
            st = json.load(f)
    except Exception:
        st = {}
    st.setdefault("spawns", 0)
    st.setdefault("done", {})
    st.setdefault("delegate", [])
    st.setdefault("items", [])
    st.setdefault("seen_todos", False)
    return st

def save(st):
    try:
        with open(state_path, "w") as f:
            json.dump(st, f)
    except Exception:
        pass

def delegate_items(todos):
    return [(t.get("content") or "", t.get("status") or "pending")
            for t in todos
            if isinstance(t, dict) and re.match(r"^\s*delegate\s*:", t.get("content") or "", re.I)]

def strip_tag(content):
    return re.sub(r"^\s*(?:delegate|self)\s*:", "", content, flags=re.I).strip()

def block(reason):
    print(json.dumps({"decision": "block", "reason": reason}))
    sys.exit(2)

event = d.get("hook_event_name")
tool = d.get("tool_name", "")

if event == "PostToolUse" and tool == "run_subagent":
    resp = d.get("tool_response") or {}
    if resp.get("success"):
        st = load()
        if st.get("seen_todos"):
            st["spawns"] += 1
            save(st)
    sys.exit(0)

if tool == "todo_write" and event in ("PreToolUse", "PostToolUse"):
    todos = (d.get("tool_input") or {}).get("todos", []) or []
    items = delegate_items(todos)
    completed = Counter(c for c, s in items if str(s).lower() == "completed")
    st = load()

    if event == "PreToolUse":
        done = st.get("done", {})
        done_total = sum(done.values())
        new_completed = sum(max(0, n - done.get(c, 0)) for c, n in completed.items())
        if done_total + new_completed > st.get("spawns", 0):
            names = [c for c, n in completed.items() for _ in range(n)][:2]
            block(("todo_write blocked: completing delegate: item(s) needs a spawned "
                   f"subagent — {st.get('spawns', 0)} spawn(s) this session, "
                   f"{done_total} delegate completion(s) already claimed "
                   f"({'; '.join(names)}). Spawn the chunk with run_subagent, "
                   "or retag the item self: if the main agent should do it."))
        sys.exit(0)

    # PostToolUse: only an applied todo_write may change state
    if not (d.get("tool_response") or {}).get("success"):
        sys.exit(0)
    all_contents = {(t.get("content") or "") for t in todos if isinstance(t, dict)}
    known = set(st.get("items", []))
    if st.get("seen_todos") and known and all_contents and not items:
        inc = {strip_tag(c) for c in all_contents}
        overlap = inc & {strip_tag(c) for c in known}
        if len(overlap) * 2 < len(inc):
            sys.exit(0)   # foreign write (subagent's own list): leave state alone
    done = dict(st.get("done", {}))
    for c, n in completed.items():
        done[c] = max(done.get(c, 0), n)
    st["done"] = done
    st["delegate"] = [{"content": c, "status": s} for c, s in items]
    st["items"] = sorted(known | all_contents)
    st["seen_todos"] = True
    save(st)
    sys.exit(0)

if event == "Stop":
    if d.get("stop_hook_active"):
        sys.exit(0)
    st = load()
    if not st.get("seen_todos"):
        sys.exit(0)
    pending = [i["content"] for i in st.get("delegate", [])
               if str(i.get("status", "pending")).lower() != "completed"]
    available = st.get("spawns", 0) - sum(st.get("done", {}).values())
    if pending and len(pending) > max(available, 0):
        shown = "; ".join(pending[:3])
        block((f"{len(pending)} delegate: chunk(s) still have no subagent "
               f"({st.get('spawns', 0)} spawned, {sum(st.get('done', {}).values())} "
               f"completed, {max(available, 0)} spawn(s) left for pending work): {shown}. "
               "Spawn them with run_subagent (background for parallel chunks), or retag "
               "self: the ones the main agent should do — retag self: too while a chunk's "
               "inputs do not exist yet; an empty todos: [] write also clears them "
               "(DELEGATE rule)."))
    sys.exit(0)

sys.exit(0)
PY
