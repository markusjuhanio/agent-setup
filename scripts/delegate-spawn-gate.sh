#!/bin/bash
# Advisory spawn hook for the DELEGATE rule (~/agent-setup/global-rules.md).
# It records successful run_subagent calls and warns after a delegate: item is
# completed without a matching subagent spawn. It never blocks todo_write,
# run_subagent, or Stop. Helper spawns titled extra: are untracked and cannot
# fund an item.
# State per session in ${TMPDIR}/devin-delegate-spawn-<session_id>.json.
# Registered in ~/agent-setup/config/hooks.json → PostToolUse on todo_write and
# run_subagent. Stdin: hook JSON. Needs python3.
set -euo pipefail
INPUT=$(cat) python3 - <<'PY'
import sys, json, re, os
from collections import Counter

try:
    d = json.loads(os.environ["INPUT"])
except Exception:
    sys.exit(0)
if d.get("hook_event_name") != "PostToolUse":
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
    spawns = st.get("spawns", [])
    if isinstance(spawns, int):
        spawns = [{"title": "", "profile": "", "resume": False,
                   "used": False, "legacy": True} for _ in range(max(0, spawns))]
    if not isinstance(spawns, list):
        spawns = []
    st["spawns"] = spawns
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

def strip_tag(content):
    return re.sub(r"^\s*(?:delegate|self)\s*:", "", content or "", flags=re.I).strip()

def norm(s):
    return re.sub(r"\s+", " ", re.sub(r"[^a-z0-9]+", " ", (s or "").lower())).strip()

def reviewish(content):
    return any(w.startswith(("review", "verif", "round"))
               for w in norm(strip_tag(content)).split())

def is_review_profile(p):
    p = str(p or "")
    return p == "review" or p.startswith("review-") or p.endswith("-review")

FILLER = {"task", "chunk", "job", "work", "item", "phase", "part", "step", "batch", "scout", "worker"}

def clean_title(title):
    return re.sub(r"\s*\((?:part|batch)\s+[^)]+\)\s*$", "", title or "", flags=re.I)

def ws(s):
    return {w for w in norm(s).split() if w not in FILLER}

def spawn_matches(sp, content):
    if sp.get("legacy"):
        return True
    title = clean_title(sp.get("title"))
    t, it = ws(title), ws(strip_tag(content))
    if t and it and (t <= it or it <= t):
        return True
    if not reviewish(content):
        return False
    return (is_review_profile(sp.get("profile")) or sp.get("resume")
            or reviewish(sp.get("title")))

def delegate_items(todos):
    return [(t.get("content") or "", t.get("status") or "pending")
            for t in todos
            if isinstance(t, dict) and re.match(r"^\s*delegate\s*:", t.get("content") or "", re.I)]

tool = d.get("tool_name", "")

if tool == "run_subagent":
    resp = d.get("tool_response") or {}
    ti = d.get("tool_input") or {}
    if resp.get("success"):
        st = load()
        if (st.get("seen_todos")
                and not re.match(r"^\s*extra\s*:", ti.get("title") or "", re.I)):
            st["spawns"].append({
                "title": ti.get("title") or "",
                "profile": ti.get("profile") or "",
                "resume": bool(ti.get("resume")),
                "used": False,
            })
            save(st)
    sys.exit(0)

if tool != "todo_write" or not (d.get("tool_response") or {}).get("success"):
    sys.exit(0)

todos = (d.get("tool_input") or {}).get("todos", []) or []
contents = [(t.get("content") or "") for t in todos if isinstance(t, dict)]
items = delegate_items(todos)
st = load()

# A subagent's own todo_write shares the parent's session id. Ignore a list that
# shares fewer than half of its item texts with the parent's known items.
known = ({strip_tag(c) for c in st.get("items", [])} |
         {strip_tag(i.get("content") or "") for i in st.get("delegate", [])} |
         {strip_tag(c) for c in st.get("done", {})})
new_stripped = {strip_tag(c) for c in contents}
overlap = sum(1 for c in new_stripped if c in known)
if st.get("seen_todos") and known and contents and overlap * 2 < len(new_stripped):
    sys.exit(0)

completed = Counter(c for c, s in items if str(s).lower() == "completed")
done = dict(st.get("done", {}))
warnings = []
used_indexes = set()

for content, count in completed.items():
    newly_completed = max(0, count - done.get(content, 0))
    for _ in range(newly_completed):
        match = None
        for i, sp in enumerate(st.get("spawns", [])):
            if i in used_indexes or sp.get("used"):
                continue
            if spawn_matches(sp, content):
                match = i
                break
        if match is None:
            warnings.append(
                "completed delegate: item has no matching subagent spawn: " + strip_tag(content) +
                ". If the main agent did the work, tag such items self: next time; otherwise spawn the chunk before completing it."
            )
        else:
            used_indexes.add(match)

for i in used_indexes:
    st["spawns"][i]["used"] = True
for content, count in completed.items():
    done[content] = max(done.get(content, 0), count)
st["done"] = done
st["delegate"] = [{"content": c, "status": s} for c, s in items]
st["items"] = contents
st["seen_todos"] = True
save(st)

if warnings:
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PostToolUse",
        "additionalContext": "\n".join(warnings)
    }}))
PY
