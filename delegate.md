# Delegate — details for the DELEGATE rule in `~/agent-setup/global-rules.md`

Read this before the first tagged todo list or subagent spawn of a session. The always-on rule carries the core; this file carries the mechanics.

## Chunks

- The hooks remind; they never block `todo_write`, `run_subagent` or Stop. `delegate-tag-gate.sh` warns after a large todo list misses tags or has too few `delegate:` chunks. `delegate-spawn-gate.sh` warns after a `delegate:` item is completed without a matching subagent spawn. Pending work is not stopped.
- Tag by intent: `delegate:` = a narrow independent subagent chunk worth a spawn — reviews included — `self:` = the main agent's. Retag when a chunk changes hands.
- Write `delegate:` items as short chunk titles — the details go in the spawn prompt. The spawn `title` copies the item's text after `delegate:` exactly, plus an optional part/batch suffix for a split (`(part 2)`, `batch B`). Exact or near-exact titles let the advisory hook match the spawn to the item. Helper spawns that do not complete a `delegate:` item start their title with `extra:` — they are untracked and cannot fund an item. Each prompt states what the chunk must not cover, so coverage does not overlap.
- A failed or empty chunk is retried once — except a rate-limit failure: no retry, the main agent does the chunk itself (review chunks excepted — see SUBAGENT-REVIEW).
- A scout earns its spawn only for a broad survey — many files or several areas — or as a plan-review claim-group helper, which the PLAN-REVIEW Helpers rule makes the default for large plans (`~/agent-setup/planned-mode.md`). A survey a few targeted reads answer stays `self:`. Merge related survey questions into one scout, not several narrow scouts.
- Do not delegate broad surveys of files the parent will edit — files the parent must read for editing stay out of the scout's survey — one-entry reads the parent needs anyway, or chunks that overlap `self:` work.
- Chunks split by input, no overlap between `self:` and `delegate:` — the parent re-reads a surveyed source only for what its plan or report will cite: a broad describable survey (find every X, map what changes) spawns in the background at once, the write waits for its inputs; the subagent reads its own sources — ✗reading them in the main agent "to check".
- While children run, continue independent work. When none remains, use one blocking wait instead of repeated polling.
- `scout` and `worker` never spawn children. Review-profile helper children (spawns by a review subagent, not the parent) use `extra:` titles — they are helpers, never chunk funding.
- Context getting full → spawn automatically for whatever describable work remains (review, scan, update); the agent judges.
- Run subagents in the background by default; foreground only when the next step needs the result or a tool approval.
- Never more than 9 subagents running at the same time — count the ones still running; at 9, wait for one to finish before spawning the next.
- Coupled core work and work that needs owner answers or mid-work decisions stays with the main agent.

## Review profile — `full-review` or `fast-review`

Change reviews pick a profile before spawning. Scan reviews always use `full-review`. Plan reviews (PLAN-REVIEW) use `fast-review` only when ALL hold: the plan's Complexity is 5 or lower (1-3 plans and Medium plans skip the review anyway); its "Files to Modify" lists at most 5 files; the planned change is expected to stay small (about 200 changed lines or fewer); nothing touches secrets, permissions, auth, or data deletion/migration; every "Manual Verification" step is read-only or local. A script, hook or config that runs commands may still use `fast-review` when the planned change is small and local and does not change destructive behavior, permissions, secret handling, network/server/deploy behavior, or the execution environment. Any doubt → `full-review`. Test files count toward no file or line limit in this section (definition: `~/agent-setup/workflow.md` MODES).

- `fast-review` — change reviews: only when ALL hold: the diff touches at most 5 files; the diff is small (about 200 changed lines or fewer — a Fast-mode change stays within its 150-line mode limit); nothing touches secrets, permissions, auth, or data deletion/migration. A script, hook or config that runs commands may still use `fast-review` when the diff is about 80 changed lines or fewer and does not change destructive behavior, permissions, secret handling, network/server/deploy behavior, or the execution environment. Any doubt → `full-review`.
- `full-review` — everything else: bigger diffs, code that runs commands or touches data in risky ways, and every review not clearly small and low-risk.
- `fast-review` or `full-review` unknown to the session (profile list not yet reloaded — a session started before the rename still lists `review`/`review-fast`, which stay valid) → use the review profile the session does list. No review profile listed at all → the SUBAGENT-REVIEW `worker` fallback.

## SUBAGENT-PLAN — spawn rules for the `planner` subagent

- The `planner` writes the plan draft and does the plan gather in its own context window, so the parent's window stays free for the owner conversation. Default: every Planned and Medium plan. Skip only when the task is already clear and small — handing it over costs more than it saves — and say so in one line.
- Spawn once the task is clear enough to hand over. Pass the task goal, the mode, the repo root, the work-order line, the plan file path (`$SCRATCH/plans/<slug>.md`) and the key paths already known; state what it must not cover. Foreground: the pipeline waits for the draft. The planner cannot ask the owner — it returns open questions and unverified points instead.
- The parent asks the owner (HALT) and sends the answers back with `run_subagent` `resume`; review findings and owner change requests go back the same way, small fixes the parent edits directly.
- The parent does not re-read the planner's citations — one exception: when the independent plan review is skipped (Medium, `Complexity: 1-3`) the parent runs the PLAN-REVIEW checklist itself and reads the cited lines it checks. The parent drives the pipeline itself: `check-plan.sh`, the review rounds, the approval. `write_plan` available → the parent copies the draft into the native file and keeps it current — the native file stays the single plan of record, the `$SCRATCH` draft is only the transient working copy.
- Empty return or missing plan file → retry once → stop, tell owner. A rate-limit failure is not retried — the parent writes the plan itself and says so.

## SUBAGENT-REVIEW — spawn rules for review subagents (plan reviews, change reviews, scan reviews)

- One subagent in the background, one at a time. Title `<task> round N` (e.g. `P1 round 2`), never "Plan review #N"/"Change review #N" — the return line already carries that label and the UI prints title and return on one line.
- No review profile known to the session (`full-review`, `fast-review`, or pre-rename `review`/`review-fast`) → run on `worker`, add "(review profile unavailable)" to the result line.
- A later round resumes the same subagent (`run_subagent` `resume` — its transcript carries the context; pass only the round number, the previous findings and the delta); spawn fresh only when the earlier agent is gone.
- Empty return or missing report file → retry once → stop, tell owner. A rate-limit failure is not retried either — stop, tell owner (never self-review). ✗review_own_change_silently.
- The subagent runs no commands unless its skill says so (reading or searching files is not running a command).
- Scope: what the change states or touches — each claim at its cited source, read further only when the cite does not hold or is missing; callers and consumers of changed code count as touched; ✗spot-checks of untouched text.
