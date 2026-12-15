# Planned and Medium modes — the parts of `~/agent-workflow/workflow.md` that apply only to tasks with a plan

- Planned: every code or config change that does not fit Fast or Medium — the limits and exclusions in `~/agent-workflow/workflow.md` MODES; the owner can also force it by writing "plan".
- Medium: a low-risk code or config change that does not fit Fast but fits the Medium limits in `~/agent-workflow/workflow.md` MODES; the owner can also force it by writing "medium". Medium skips the independent plan-review subagent.
- Shared rules for Planned and Medium:
  - Size first: past ~5 commands or ~25 files the count is a signal, not a trigger — split into separate tasks (each its own plan, review and commit) when parts ship, test or roll back independently, or one change review can't cover the diff; ask the owner before planning. A cohesive change stays one plan — note why in one line. An approved split is recorded in the work order (not a file → one open `[ ]` item per remaining task in the newest work-log entry): the tasks in order, plus constraints across them. A Medium plan also has a hard limit of 10 files (test files not counted — `~/agent-workflow/workflow.md` MODES).
  - Native plan artifact: write the plan as a normal Antigravity Markdown artifact (`ArtifactMetadata` with `RequestFeedback: false` while drafting and reviewing, then `RequestFeedback: true` only after any required plan review passes) and keep updating the same file; never keep a second copy. The artifact lives outside the repo, so Finalize leaves it alone.
  - Native approval: once ready (and any required plan review is done), set `RequestFeedback: true` on the plan artifact so the UI shows the Proceed button. Write at most 1–2 plain lines in chat pointing to the plan card — do not dump a status template or repeat the plan in chat. The owner can review, edit or comment directly on the artifact; the approved content is the source of truth.
  - Pre-approved: owner wrote "pre-approved" in the task prompt → `~/agent-workflow/workflow.md` PRE-APPROVED; the approval step counts as done, reviews and owner tests still run.
  - Top metadata: include `Repo: <absolute path>` and `Complexity: N/10 — <plain-English reason>` near the top (plus `Mode: Medium` for Medium plans).
  - Complexity: covers execution risk and review risk, not effort alone. Guide: 1–3 isolated, low-risk change; 4–7 several modules, callers or moderate risk; 8–10 architecture, migration, broad coupling or high ambiguity. Planned scores 1–3 and every Medium plan skip the independent plan-review subagent — the agent checks the PLAN-REVIEW list itself, and the change review stays the only independent check. Planned scores 4–10 keep the independent plan review. A Medium plan scoring 6–10 becomes Planned before approval. Work that grows past its mode mid-implementation → stop and tell the owner.
  - Context first: gather per SEARCH — locate and read the files and KI sections the task touches; plan claims cite what was read (`file:line`).
  - Plan author: the parent writes the plan draft and drives the review rounds, approval and owner conversation itself.

## Plan format (Antigravity default style)

Keep the plan concise, plain-English and easy to scan in the artifact card. No separate `Agent Implementation Details` wall or rigid boilerplate — include only what matters for the task:

- **Goal**: 1–3 plain sentences explaining the problem, what changes, and what stays the same (OWNER-CHAT rules: no internal jargon where plain words work).
- **User Review Required** _(omit when none)_: decisions, risks, breaking changes or secrets/setup the owner must weigh (use a GitHub alert like `> [!IMPORTANT]` for critical items).
- **Proposed Changes**: short grouped summary of what changes and why, with clickable `[NEW]` / `[MODIFY]` / `[DELETE]` file links (`file:///absolute/path`), plus rollback or key limits when relevant. Note affected KIs or owner docs if any.
- **Verification**:
  - **Automated**: exact local commands the agent will run.
  - **Manual** _(omit or say "None" when none)_: only checks the agent cannot run itself — where to run, exact copy-paste command (no placeholders), expected result, marked `before commit` or `after push` (and `independent` if read-only and standalone).
- **Resume State** _(only when continuing prior work)_: objective, done before, pending, unverified, blockers, and verification notes.

## Pipeline

1. Write or update the plan artifact (`RequestFeedback: false`).
2. Run the plan review (PLAN-REVIEW; skipped for Medium plans and `Complexity: 1-3`, whose checklist the agent runs itself).
3. Add one top metadata line: `Plan review: N rounds (<report link>)` (or `Plan review: skipped — Medium mode` / `skipped — Complexity 1-3`).
4. Set `RequestFeedback: true` on the plan artifact and point the owner to the plan card in 1–2 plain lines. If the owner edits the plan, follow the approved version exactly.
5. On approval: run `save-progress` (Plan approved, not started), then implement.
6. Implement → local checks → change review (`~/agent-workflow/workflow.md` REVIEW) → update the plan artifact if anything deviated from what was approved (any changed manual test step is also checked by the change review) → OWNER-TESTS `before commit` → HANDOFF → on approval commit and push → OWNER-TESTS `after push` → Finalize (`finalize-task`, or merged into the commit question when `~/agent-workflow/handoff.md` allows).

## PLAN-REVIEW

Independent plan review before approval — skipped for Medium plans and for plans marked `Complexity: 1-3` (the agent runs this checklist itself, no subagent). Subagent (profile per `~/agent-workflow/delegate.md` Review profile — `full-review` or `fast-review`; spawn rules `~/agent-workflow/delegate.md` SUBAGENT-REVIEW) gets only the task goal, round number and plan file; reads the repo itself.

Helpers: a large plan — `Complexity: 6+` or more than ~8 files — gets helper splitting by default: one `research` child per independent claim group (at most 9, `extra:` role prefix, background), skipped only when the reviewer states a short reason why it would not help. The reviewer keeps plan-level checks itself and re-reads each claim's cited lines before writing a finding.

Checks:

- Every factual claim about repo/server/tools matches its source (`file:line`, owner output, vendor doc) — unsupported claim = finding.
- Every manual verification step does what it says, runs as written (no placeholders, right flags, sudo where needed) and prints no secret (`conventions.md` → Secrets).
- Safe step order — data saved before anything is moved/deleted, irreversible steps last with owner confirmation (ACTION-SAFE).
- The plain-English summary matches the concrete file/code changes (risks, lost data, decisions) and stays clear to the owner.
- Structural "boring code" gate (`~/agent-workflow/rules/AGENTS.md` CODE-STYLE, `~/agent-workflow/workflow.md` CODE: SIMPLE): related logic stays together in linear top-to-bottom order with upfront guard clauses and max 2 nesting levels; no helper or class extraction for single-use logic without a clear standalone responsibility; no deep inheritance, unnecessary wrapper layers, or compensating workarounds; no hidden side effects, implicit global state, or magic — data flow and error handling stay explicit in place. Reject (fail) any planned design that violates these rules (blocking finding, Medium or High).
- No duplication of existing repo data or logic (reuse helpers, constants, lists; when reuse is impossible, note the coupling in `conventions.md` → Repo checklist).

Finding = matters for the outcome: wrong/unsafe behavior, a command not doing what it says, unsupported claim, broken rule, text the owner would misunderstand, clearly simpler way. ✗taste/unstated_style/rewording — not findings, no round for them. Unsure → not a finding; decide once, ✗re-argue.

Output as `reviewer` skill: full report `$SCRATCH/reports/plan-review-<slug>.md`; one-line return `Plan review #N: X findings (<counts by severity>)` | `Plan review #N: no findings`. Later rounds resume the same subagent (`send_message` to its `conversationId` — `~/agent-workflow/delegate.md` SUBAGENT-REVIEW): pass the round number and the previous findings; the plan artifact path stays the same. Findings → fix plan → review again; none → set `RequestFeedback: true` for approval.
