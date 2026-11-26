# Delegate — details for the DELEGATE rule in `~/agent-setup/global-rules.md`

Read this before the first tagged todo list or subagent spawn of a session. The always-on rule carries the core; this file carries the mechanics.

## Chunks

- The gates see only `delegate:` items: hooks block untagged lists of 4+, nudge lists with too few `delegate:` items, and block completing or dropping a `delegate:` item or ending the turn while `delegate:` chunks have no spawn matching the item — retag `self:` is the opt-out.
- Tag by intent: `delegate:` = a narrow independent subagent chunk worth a spawn — reviews included — `self:` = the main agent's. Retag when a chunk changes hands.
- Write `delegate:` items as short chunk titles — the details go in the spawn prompt. The spawn `title` copies the item's text after `delegate:` exactly, plus an optional part/batch suffix for a split (`(part 2)`, `batch B`). A near-miss title is blocked at spawn; do not paraphrase. Helper spawns that do not complete a `delegate:` item start their title with `extra:` — they are untracked and cannot fund an item. Each prompt states what the chunk must not cover, so coverage does not overlap.
- A failed or empty chunk is retried once.
- Do not delegate broad surveys of files the parent will edit — files the parent must read for editing stay out of the scout's survey — one-entry reads the parent needs anyway, or chunks that overlap `self:` work.
- Chunks split by input, no overlap between `self:` and `delegate:` — the parent re-reads a surveyed source only for what its plan or report will cite: a describable survey (find every X, map what changes) spawns in the background at once, the write waits for its inputs; the subagent reads its own sources — ✗reading them in the main agent "to check".
- While children run, continue independent work. When none remains, use one blocking wait instead of repeated polling.
- Nested `scout`/`worker`/review-profile children (spawns by a subagent, not the parent) use `extra:` titles — they are helpers, never chunk funding.
- Context getting full → spawn automatically for whatever describable work remains (review, scan, update); the agent judges.
- Run subagents in the background by default; foreground only when the next step needs the result or a tool approval.
- Never more than 5 subagents running at the same time — count the ones still running; at 5, wait for one to finish before spawning the next.
- Coupled core work and work that needs owner answers or mid-work decisions stays with the main agent.

## Review profile — `full-review` or `fast-review`

Change reviews pick a profile before spawning. Scan reviews always use `full-review`. Plan reviews (PLAN-REVIEW) use `fast-review` only when ALL hold: the plan's Complexity is 5 or lower (1-3 plans skip the review anyway); its "Files to Modify" lists at most 3 files; none is a script, hook or config that runs commands; nothing touches secrets, permissions, auth, or data deletion/migration; every "Manual Verification" step is read-only or local. Any doubt → `full-review`.

- `fast-review` — change reviews: only when ALL hold: the diff touches at most 3 files — a Fast-mode change (`~/agent-setup/workflow.md` MODES) may touch at most 5; the diff is small (about 200 changed lines or fewer — a Fast-mode change: at most 150); nothing touches secrets, permissions, auth, or data deletion/migration; no changed file is a script, hook or config that runs commands — unless the whole diff is about 50 changed lines or fewer. Plan reviews: the conditions above. Any doubt → `full-review`.
- `full-review` — everything else: bigger diffs, code that runs commands or touches data, and every review not clearly small and low-risk.
- `fast-review` or `full-review` unknown to the session (profile list not yet reloaded — a session started before the rename still lists `review`/`review-fast`, which stay valid) → use the review profile the session does list. No review profile listed at all → the SUBAGENT-REVIEW `worker` fallback.

## SUBAGENT-REVIEW — spawn rules for review subagents (plan reviews, change reviews, scan reviews)

- One subagent in the background, one at a time. Title `<task> round N` (e.g. `P1 round 2`), never "Plan review #N"/"Change review #N" — the return line already carries that label and the UI prints title and return on one line.
- No review profile known to the session (`full-review`, `fast-review`, or pre-rename `review`/`review-fast`) → run on `worker`, add "(review profile unavailable)" to the result line.
- A later round resumes the same subagent (`run_subagent` `resume` — its transcript carries the context; pass only the round number, the previous findings and the delta); spawn fresh only when the earlier agent is gone.
- Empty return or missing report file → retry once → stop, tell owner. ✗review_own_change_silently.
- The subagent runs no commands unless its skill says so (reading or searching files is not running a command).
- Scope: what the change states or touches — each claim at its cited source, read further only when the cite does not hold or is missing; callers and consumers of changed code count as touched; ✗spot-checks of untouched text.
