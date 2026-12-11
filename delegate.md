# Delegate — details for the DELEGATE rule in `~/agent-setup/global-rules.md`

Read this before the first subagent spawn of a session. The always-on rule carries the core; this file carries the mechanics.

Agent profiles (`full-review`, `fast-review`, `scout`, `worker`) and their models are defined in `~/agent-setup/agents/*.md`. If a profile is not built into `invoke_subagent`, define it with `define_subagent` from its `~/agent-setup/agents/<name>.md` file (or pass the matching `Model` to `invoke_subagent`, using built-in `research` for read-only surveys).

## Chunks

- Keep `update_steps` plain and user-facing (no `delegate:`/`self:` prefixes).
- Each subagent prompt states what the chunk owns and what it must not cover, so coverage does not overlap.
- A failed or empty chunk is retried once — except a rate-limit failure: no retry, the main agent does the chunk itself (review chunks excepted — see SUBAGENT-REVIEW).
- A research subagent (`research` / `scout`) earns its spawn only for a broad survey — many files or several areas — or as a plan-review claim-group helper (`~/agent-setup/planned-mode.md`). A survey a few targeted reads can answer stays in the main agent. Merge related survey questions into one subagent, not several.
- Do not delegate broad surveys of files the parent will edit — files the parent must read for editing stay out of the research subagent's survey.
- Chunks split by input with no overlap: spawn broad surveys in the background at once; the parent re-reads a surveyed source only for what its plan or report will cite.
- `scout` and `worker` never spawn children. Review subagents may spawn read-only helper children (`extra:` role prefix) for large reviews.
- Context getting full → delegate describable remaining work (review, scan, update) to subagents.
- Run subagents in the background by default; stop calling tools when waiting for their reply (reactive wakeup, no polling).
- Never more than 9 subagents running at the same time — wait for one to finish before spawning the next.
- Coupled core work and work that needs owner answers or mid-work decisions stays with the main agent.

## Review profile — `full-review` or `fast-review`

Change reviews pick a profile before spawning. Scan reviews always use `full-review`. Plan reviews (PLAN-REVIEW) use `fast-review` only when ALL hold: the plan's Complexity is 5 or lower (1–3 plans and Medium plans skip the review anyway); its file list has at most 5 files; the planned change is expected to stay small (about 200 changed lines or fewer); nothing touches secrets, permissions, auth, or data deletion/migration; every manual verification step is read-only or local. Any doubt → `full-review`. Test files count toward no file or line limit in this section (definition: `~/agent-setup/workflow.md` MODES).

- `fast-review` — change reviews: only when ALL hold: the diff touches at most 5 files; the diff is small (about 200 changed lines or fewer — a Fast-mode change stays within its 150-line mode limit); nothing touches secrets, permissions, auth, or data deletion/migration. A script, hook or config that runs commands may still use `fast-review` when the diff is about 80 changed lines or fewer and does not change destructive behavior, permissions, secret handling, network/server/deploy behavior, or the execution environment. Any doubt → `full-review`.
- `full-review` — everything else: bigger diffs, code that runs commands or touches data in risky ways, and every review not clearly small and low-risk.

## SUBAGENT-REVIEW — spawn rules for review subagents (plan reviews, change reviews, scan reviews)

- One subagent in the background, one at a time. Role `<task> round N` (e.g. `P1 round 2`), never "Plan review #N"/"Change review #N" — the return line already carries that label.
- Define `full-review` (`Model: 'pro'`) or `fast-review` (`Model: 'flash'`) via `define_subagent` from `~/agent-setup/agents/<profile>.md` when not already defined.
- A later round resumes the same subagent (`send_message` to its `conversationId` — its transcript carries the context; pass only the round number, the previous findings and the delta); spawn fresh only when the earlier agent is gone.
- Empty return or missing report file → retry once → stop, tell owner. A rate-limit failure is not retried either — stop, tell owner (never self-review). ✗review_own_change_silently.
- The subagent runs no commands unless its skill says so (reading or searching files is not running a command).
- Scope: what the change states or touches — each claim at its cited source, read further only when the cite does not hold or is missing; callers and consumers of changed code count as touched; ✗spot-checks of untouched text.
