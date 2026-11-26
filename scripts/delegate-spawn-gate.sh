#!/bin/bash
# Spawn gate for the DELEGATE rule (~/agent-setup/global-rules.md): a `delegate:`
# todo item means a subagent owns the chunk, so tagging must lead to a spawn whose
# title copies the item's text — one spawn can no longer cover an unrelated item.
# Titles starting `extra:` are helper spawns for untracked work: they pass the
# gate and are never recorded, so they cannot fund a delegate: item.
# State per session in ${TMPDIR}/devin-delegate-spawn-<session_id>.json:
#   spawns   = [{title, profile, resume, used}] — successful run_subagent calls.
#              title matching: normalized (lowercase, non-alnum → space,
#              light suffix fold — "locking"/"locks" meet "lock") word-set
#              containment in either direction (covers substring too) after
#              dropping filler words (task, chunk, job, work, item, phase,
#              part, step — and the scout/worker profile names) — a title's
#              extra filler word no longer breaks the match;
#              a review-profile (`review`, `review-*`, `*-review`) or
#              resumed spawn
#              (tool_input.resume — only review rounds resume,
#              SUBAGENT-REVIEW) also matches items containing
#              review|verif|round; so does any spawn whose title
#              is itself reviewish (the worker-profile review fallback).
#              `used` = consumed by a completed item, so one spawn covers one item.
#              `extra:`-titled spawns are not recorded at all.
#   done     = {content: count} of delegate: items already marked completed
#              (each consumed one spawn; counts keep duplicate items apart)
#   delegate = latest applied todo_write's delegate:-tagged items
#              [{content, status}] — a list, so identical items count twice
#   items    = contents of the latest applied todo_write (any tag) — a write
#              whose items match the known ones (latest list + delegate items
#              + completed items; exact text, or ≥half the larger set's words
#              shared — 5+ word items only, so a reworded item still counts
#              but a loosely similar one does not) by less than half is a subagent's
#              own list (hook events share the parent's session_id): ignored,
#              so a subagent cannot wipe the parent's delegate state.
#              Residuals: a foreign list sharing half or more is admitted
#              (the parent's next write heals, via the recorded delegate/done
#              items), and a parent's own fresh-start list that keeps under
#              half of its previous one is ignored (re-write keeping at least
#              half of the previous list's items to unblock).
#   seen_todos = a todo_write has been applied this session (gates spawns:
#              planning survey spawns before the first todo list do not fund
#              implementation chunks)
# Rules:
# - PreToolUse run_subagent: while any pending delegate: item has no free
#   matching spawn, every non-`extra:` spawn must match one of the pending
#   items — funded or not, so split parts and retries still pass — or it is
#   blocked here, where the parent can still fix the title, instead of
#   surfacing an unfunded item at completion or Stop. Titles starting
#   `extra:` are untracked helper spawns and always pass; review-profile
#   and resumed spawns are exempt too (SUBAGENT-REVIEW), so the review
#   flow cannot deadlock — they are still recorded and can fund review
#   chunks.
# - PostToolUse run_subagent: append {title, profile, resume, used:false}
#   for non-`extra:` titles (review-profile spawns count for review
#   chunks: a todo item tagged delegate: for the review step needs them).
# - PreToolUse todo_write: each newly completed delegate: item needs a free
#   spawn matching its title — and a pending delegate: item may not be dropped
#   or cleared while it has no spawn at all. Violations block; retagging
#   self: is the opt-out.
# - PostToolUse todo_write (success only): consumes spawns for newly completed
#   delegate: items and refreshes the delegate list (retagging self: removes
#   the item = opt-out; a failed todo_write changes nothing).
# - Stop: pending delegate: items each need a free matching spawn — one per
#   item — or the stop blocks once per turn (stop_hook_active lets the next
#   stop through, same as review-gate.sh). Escape: spawn the chunks or retag
#   self:.
# - review profiles (`review`, `review-*`, `*-review` — the `full-review`/
#   `fast-review` names and the pre-rename ones) count as review spawns
#   everywhere `review` did: PreToolUse exemption, reviewish-item
#   funding, spawn recording.
# Registered in ~/.config/devin/config.json → hooks (canonical:
# ~/agent-setup/config/hooks.json via sync-devin-config.sh): PreToolUse on
# todo_write + run_subagent, PostToolUse on todo_write + run_subagent +
# read_subagent (no-op leg), Stop.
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
    st.setdefault("spawns", [])
    if isinstance(st["spawns"], int):
        # state from the count-based gate: N real spawns were recorded without
        # titles — migrate to wildcard records so mid-flight sessions keep them
        st["spawns"] = [{"title": "", "profile": "", "resume": False,
                         "used": False, "legacy": True}
                        for _ in range(max(0, st["spawns"]))]
    elif not isinstance(st["spawns"], list):
        st["spawns"] = []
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

def norm(s):
    return re.sub(r"\s+", " ", re.sub(r"[^a-z0-9]+", " ", (s or "").lower())).strip()

def reviewish(content):
    return any(w.startswith(("review", "verif", "round"))
               for w in norm(strip_tag(content)).split())

def stem(w):
    # light suffix fold for spawn-title↔item matching — not linguistic, just
    # enough for "locking"/"locks"/"publishes"/"updating"/"updated" to meet
    # their stems; a trailing "e" folds too, so e-enders ("update") unify
    def de(s):
        return s[:-1] if len(s) > 2 and s.endswith("e") and not s.endswith("ee") else s
    if len(w) <= 3 or w.endswith(("ss", "us")):
        return de(w)
    if w.endswith("ies") and len(w) > 4:
        return w[:-3] + "y"
    if w.endswith("ing") and len(w) > 4:
        s = w[:-3]
        if len(s) > 2 and s[-1] == s[-2] and s[-1] not in "aeiou":
            s = s[:-1]
        return de(s)
    if w.endswith("ed") and len(w) > 3 and w[-3] not in "aeiou":
        s = w[:-2]
        if len(s) > 2 and s[-1] == s[-2] and s[-1] not in "aeioud":
            s = s[:-1]
        return de(s)
    if w.endswith("es"):
        return de(w[:-2] if re.search(r"(?:s|x|z|ch|sh)es$", w) else w[:-1])
    if w.endswith("s"):
        return w[:-1]
    return de(w)

# profile names too: items conventionally carry "(scout)"/"(worker)" — a spawn
# title that drops it (e.g. "item text (part 1)") must still match
FILLER = {stem(w) for w in
          ("task", "chunk", "job", "work", "item", "phase", "part", "step",
           "scout", "worker")}

def ws(s):   # stemmed, filler-free word set of a title or item text
    return {stem(w) for w in norm(s).split()} - FILLER

def is_review_profile(p):
    p = str(p)
    return p == "review" or p.startswith("review-") or p.endswith("-review")

def spawn_matches(sp, content):
    if sp.get("legacy"):
        return True   # migrated count-record: funded under the old budget rules
    t, it = ws(sp.get("title")), ws(strip_tag(content))
    if t and it and (t <= it or it <= t):
        return True
    if not reviewish(content):
        return False
    return (is_review_profile(sp.get("profile")) or sp.get("resume")
            or reviewish(sp.get("title")))

def any_match(st, content):
    return any(spawn_matches(sp, content) for sp in st.get("spawns", []))

def allocate(st, contents, used):
    # maximum bipartite matching (Kuhn's augmenting paths): each content gets a
    # distinct free matching spawn — fewest candidates first — and returns
    # (uncovered contents, {position in contents: spawn index})
    spawns = st.get("spawns", [])
    order = sorted(range(len(contents)),
                   key=lambda i: sum(1 for k, sp in enumerate(spawns)
                                     if not used[k] and spawn_matches(sp, contents[i])))
    owner = [None] * len(spawns)   # spawn index -> position in contents

    def aug(i, seen):
        for k, sp in enumerate(spawns):
            if used[k] or k in seen or not spawn_matches(sp, contents[i]):
                continue
            seen.add(k)
            if owner[k] is None or aug(owner[k], seen):
                owner[k] = i
                return True
        return False

    for i in order:
        aug(i, set())
    assign = {i: k for k, i in enumerate(owner) if i is not None}
    return ([contents[i] for i in range(len(contents)) if i not in assign],
            assign)

def block(reason):
    print(json.dumps({"decision": "block", "reason": reason}))
    sys.exit(2)

event = d.get("hook_event_name")
tool = d.get("tool_name", "")

if event == "PreToolUse" and tool == "run_subagent":
    # fail fast on wrong titles while a delegate: chunk is unfunded: every
    # non-`extra:` spawn must match a pending item — funded or not, so split
    # parts and retries still pass — while the parent copies the item's
    # text into the title (a suffix like "(part 2)" still matches) or marks
    # helper work `extra:`. Blocked here,
    # where the title can still be fixed, instead of surfacing an unfunded
    # item at completion or Stop. `extra:` titles are untracked helper
    # spawns; review-profile (`review`, `review-*`, `*-review`) and resumed
    # spawns are exempt so the review flow cannot deadlock (PostToolUse
    # still records them for review chunks).
    st = load()
    pending = [i["content"] for i in st.get("delegate", [])
               if str(i.get("status", "pending")).lower() != "completed"]
    used = [bool(sp.get("used")) for sp in st.get("spawns", [])]
    unfunded, _ = allocate(st, pending, used)
    ti = d.get("tool_input") or {}
    title = ti.get("title") or ""
    if (unfunded and title
            and not re.match(r"^\s*extra\s*:", title, re.I)
            and not is_review_profile(ti.get("profile"))
            and not ti.get("resume")):
        sp = {"title": title, "profile": ti.get("profile") or "",
              "resume": bool(ti.get("resume"))}
        if not any(spawn_matches(sp, c) for c in pending):
            block((f"spawn title {title!r} matches none of the pending "
                   "delegate: item(s) that still need a subagent: " +
                   "; ".join(unfunded[:3]) + ". Copy the todo item's text "
                   "exactly as the subagent title (a suffix like '(part 2)' "
                   "still matches), or start the title with 'extra:' for "
                   "helper work that funds no item."))
    sys.exit(0)

if event == "PostToolUse" and tool == "run_subagent":
    resp = d.get("tool_response") or {}
    ti = d.get("tool_input") or {}
    if resp.get("success"):
        st = load()
        if (st.get("seen_todos")
                and not re.match(r"^\s*extra\s*:",
                                 ti.get("title") or "", re.I)):
            st["spawns"].append({
                "title": ti.get("title") or "",
                "profile": ti.get("profile") or "",
                "resume": bool(ti.get("resume")),
                "used": False,
            })
            save(st)
    sys.exit(0)

if tool == "todo_write" and event in ("PreToolUse", "PostToolUse"):
    todos = (d.get("tool_input") or {}).get("todos", []) or []
    items = delegate_items(todos)
    contents = [(t.get("content") or "") for t in todos if isinstance(t, dict)]
    st = load()

    # a foreign list (a subagent's own todo_write shares the session_id) is
    # ignored at both events: items matching the known ones (the latest
    # applied list + recorded delegate/completed items; exact text, or ≥half
    # the larger set's words shared — 5+ word items only, so a reworded item
    # still counts but a loosely similar one does not) by less than half —
    # subagents may tag items delegate: now, so that alone is not proof
    known = ({strip_tag(c) for c in st.get("items", [])} |
             {strip_tag(i.get("content") or "") for i in st.get("delegate", [])} |
             {strip_tag(c) for c in st.get("done", {})})
    new_stripped = {strip_tag(c) for c in contents}
    def same_item(a, b):
        # fuzzy match only for long items — on a short item one shared word
        # would already pass, so <5-word items need exact text (c == k)
        A, B = set(norm(a).split()), set(norm(b).split())
        return min(len(A), len(B)) >= 5 and len(A & B) * 2 >= max(len(A), len(B))
    overlap = sum(1 for c in new_stripped
                  if any(c == k or same_item(c, k) for k in known))
    foreign = (st.get("seen_todos") and known and contents and
               overlap * 2 < len(new_stripped))
    if foreign:
        sys.exit(0)

    if event == "PreToolUse":
        # pending items may not vanish while they have no spawn at all
        dropped = [i["content"] for i in st.get("delegate", [])
                   if str(i.get("status", "pending")).lower() != "completed"
                   and strip_tag(i["content"]) not in new_stripped]
        unspawned = [c for c in dropped if not any_match(st, c)]
        if unspawned:
            block(("todo_write blocked: dropping pending delegate: item(s) that have "
                   "no subagent spawn — " + "; ".join(unspawned[:3]) + ". Spawn the "
                   "chunk with run_subagent, copying the item's text exactly as "
                   "the title (helper spawns that fund no item start 'extra:'), "
                   "or retag the item self: if the main agent should do it."))
        # each newly completed item consumes one free matching spawn
        completed = Counter(c for c, s in items if str(s).lower() == "completed")
        done = st.get("done", {})
        used = [bool(sp.get("used")) for sp in st.get("spawns", [])]
        sim = [c for c, n in completed.items() for _ in range(max(0, n - done.get(c, 0)))]
        missing, _ = allocate(st, sim, used)
        if missing:
            shown = "; ".join(missing[:2])
            block(("todo_write blocked: completing delegate: item(s) needs a spawned "
                   f"subagent whose title matches the item — "
                   f"{len(st.get('spawns', []))} spawn(s) recorded, none free for "
                   f"'{shown}'. Spawn the chunk with run_subagent, copying the "
                   "item's text exactly as the title ('extra:' titles never "
                   "fund an item; a review-profile spawn covers review rounds), "
                   "or retag the item self: if the main agent should do it."))
        sys.exit(0)

    # PostToolUse: only an applied todo_write may change state
    if not (d.get("tool_response") or {}).get("success"):
        sys.exit(0)
    completed = Counter(c for c, s in items if str(s).lower() == "completed")
    done = dict(st.get("done", {}))
    # same sim + allocate as PreToolUse, so Post marks used exactly the spawns
    # Pre validated (one spawn per completed item — no first-fit drift)
    sim = [c for c, n in completed.items() for _ in range(max(0, n - done.get(c, 0)))]
    used = [bool(sp.get("used")) for sp in st.get("spawns", [])]
    _, assign = allocate(st, sim, used)
    for k in assign.values():
        st["spawns"][k]["used"] = True
    for c, n in completed.items():
        done[c] = max(done.get(c, 0), n)
    st["done"] = done
    st["delegate"] = [{"content": c, "status": s} for c, s in items]
    st["items"] = contents
    st["seen_todos"] = True
    save(st)
    sys.exit(0)

if event == "Stop":
    if d.get("stop_hook_active"):
        sys.exit(0)
    st = load()
    if not st.get("seen_todos"):
        sys.exit(0)
    used = [bool(sp.get("used")) for sp in st.get("spawns", [])]
    pending = [i["content"] for i in st.get("delegate", [])
               if str(i.get("status", "pending")).lower() != "completed"]
    uncovered, _ = allocate(st, pending, used)
    if uncovered:
        shown = "; ".join(uncovered[:3])
        block((f"{len(uncovered)} delegate: chunk(s) have no free subagent spawn "
               f"whose title matches: {shown}. Spawn them with run_subagent, "
               "copying each item's text exactly as the title (background for "
               "parallel chunks; 'extra:' titles never fund an item), or retag "
               "self: the ones the main agent should do — retag self: too while a "
               "chunk's inputs do not exist yet (DELEGATE rule)."))
    sys.exit(0)

sys.exit(0)
PY
