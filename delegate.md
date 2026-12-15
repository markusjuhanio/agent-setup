# Delegate — details for the DELEGATE rule in `~/agent-workflow/rules/AGENTS.md`

Read this before the first subagent spawn or `run_workflow` of a session. The always-on rule carries the core; this file carries the mechanics.

Subagent types:

- `full-review` and `fast-review` — review profiles in `~/agent-workflow/agents/*.md`. The `agent-workflow` plugin loads them as native subagents: call them by `TypeName` with `invoke_subagent`, no `define_subagent`. Pass `Model` to match the profile (`pro` for `full-review`, `flash` for `fast-review`).
- `research` (built-in) — read-only surveys and review helper children; pass `Model: flash_lite` for simple surveys.
- `self` (built-in) — independent chunks that write files or run commands.

## Chunks

- Each subagent prompt states what the chunk owns and what it must not cover, so coverage does not overlap.
- A failed or empty chunk is retried once; a rate-limit failure is not retried (DELEGATE).
- `research` also serves as a plan-review claim-group helper (`~/agent-workflow/planned-mode.md`); when a survey earns a spawn otherwise: DELEGATE.
- Do not delegate broad surveys of files the parent will edit — files the parent must read for editing stay out of the research subagent's survey.
- Chunks split by input with no overlap: spawn broad surveys in the background at once; the parent re-reads a surveyed source only for what its plan or report will cite.
- Delegated `research` and `self` chunks get the instruction not to spawn children. Only `full-review` spawns read-only `research` helper children (`extra:` role prefix) for large reviews; `fast-review` has no spawn tool.
- Context getting full → delegate describable remaining work (review, scan, update) to subagents.
- Run subagents in the background by default; stop calling tools when waiting for their reply (reactive wakeup, no polling).
- Never more than 9 subagents running at the same time — wait for one to finish before spawning the next.
- Wide fan-out — many independent items, e.g. one survey per domain — → `run_workflow` with `parallel` instead of many manual spawns; read the `run-workflow` skill first. Workflow agents get the same "own this, not that" prompt rules.

## Review profile — `full-review` or `fast-review`

Change reviews pick a profile before spawning. Scan reviews always use `full-review`. Plan reviews (PLAN-REVIEW) use `fast-review` only when ALL hold: the plan's Complexity is 5 or lower (1–3 plans and Medium plans skip the review anyway); its file list has at most 5 files; the planned change is expected to stay small (about 200 changed lines or fewer); nothing touches secrets, permissions, auth, or data deletion/migration; every manual verification step is read-only or local. Any doubt → `full-review`. Test files count toward no file or line limit in this section (definition: `~/agent-workflow/workflow.md` MODES).

- `fast-review` — change reviews: only when ALL hold: the diff touches at most 5 files; the diff is small (about 200 changed lines or fewer — a Fast-mode change stays within its 150-line mode limit); nothing touches secrets, permissions, auth, or data deletion/migration. A script or config that runs commands may still use `fast-review` when the diff is about 80 changed lines or fewer and does not change destructive behavior, permissions, secret handling, network/server/deploy behavior, or the execution environment. Any doubt → `full-review`.
- `full-review` — everything else: bigger diffs, code that runs commands or touches data in risky ways, and every review not clearly small and low-risk.

## SUBAGENT-REVIEW — spawn rules for review subagents (plan reviews, change reviews, scan reviews)

- One subagent in the background, one at a time. Role `<task> round N` (e.g. `P1 round 2`), never "Plan review #N"/"Change review #N" — the return line already carries that label.
- Spawn `full-review` or `fast-review` by `TypeName`, with the matching `Model` (Subagent types above).
- A later round resumes the same subagent (`send_message` to its `conversationId` — its transcript carries the context; pass only the round number and the previous findings — `reviewer` rounds also the path of the refreshed `$SCRATCH/reports/review.diff`); spawn fresh only when the earlier agent is gone.
- Empty return or missing report file → retry once → stop, tell owner. A rate-limit failure is not retried either — stop, tell owner (never self-review). ✗review_own_change_silently.
- The subagent runs no commands unless its skill says so (reading or searching files is not running a command).
- Scope: what the change states or touches — each claim at its cited source, read further only when the cite does not hold or is missing; callers and consumers of changed code count as touched; ✗spot-checks of untouched text.
