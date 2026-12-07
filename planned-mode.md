# Planned and Medium modes — the parts of `~/agent-setup/workflow.md` that apply only to tasks with a plan

- Planned: every code or config change that does not fit Fast or Medium — the limits and exclusions in `~/agent-setup/workflow.md` MODES; the owner can also force it by writing "plan".
- Medium: a low-risk code or config change that does not fit Fast but fits the Medium limits in `~/agent-setup/workflow.md` MODES; the owner can also force it by writing "medium". Medium uses the short plan format below and skips the independent plan-review subagent.
- Shared rules for Planned and Medium:
  - Size first: past ~5 commands or ~25 files the count is a signal, not a trigger — split into separate tasks (each its own plan, review and commit) when parts ship, test or roll back independently, or one change review can't cover the diff; ask the owner before planning. A cohesive change stays one plan — the plan says why in a `Split: stays one task — <reason>` line. An approved split is recorded in the work order (not a file → one open `[ ]` item per remaining task in the newest work-log entry): the tasks in order, plus the reasons and constraints that hold across them (what must move together, what may not be deployed in between). Each later plan in the series reads them first and follows them; a plan that must break one asks the owner. A Medium plan also has a hard limit of 10 files (test files not counted — `~/agent-setup/workflow.md` MODES).
  - Native plan file: when the `write_plan` tool is available, use it from the first draft and keep updating the same file; never keep a second copy. This is the Devin-native plan under `~/.devin/plans/`. When `write_plan` is not available, write the same Markdown to `$SCRATCH/plans/<slug>.md` instead. The native path is outside the repo, so Finalize leaves it alone; a fallback file inside `$SCRATCH/plans/` follows the normal scratch cleanup.
  - Native approval: when `exit_plan_mode` is available, use it only after `check-plan.sh` passes and any required plan review is done. Do not ask "Approve the plan?" in chat first. The owner can review, edit or comment in the native plan view; the approved file content returned by the tool is the source of truth. When `exit_plan_mode` is not available, use the PLAN-CHAT fallback below.
  - Header: every plan carries a `Repo: <absolute path of the repo root>` line under the summary; a Medium plan also carries `Mode: Medium`. Paths in "Files to Modify" and "Docs to Update" are absolute.
  - Complexity: every ready plan has a `Complexity: N/10 — <plain-English reason>` line near the top; the score covers execution risk and review risk, not effort alone. Guide: 1-3 isolated, low-risk change; 4-7 several modules, callers or moderate risk; 8-10 architecture, migration, broad coupling or high ambiguity. Planned scores 1-3 and every Medium plan skip the independent plan-review subagent — the agent runs the PLAN-REVIEW checklist itself, and the change review stays the only independent check. Planned scores 4-10 keep the independent plan review. A Medium plan scoring 6-10 becomes Planned before approval. The score controls review depth, not the session: after approval implementation continues in the session or environment the owner chose, unless the owner asks for a fresh session. Work that grows past its mode mid-implementation → stop and tell the owner.
  - Context first: gather per SEARCH — `code_search`/grep locate the files and KI sections the task touches, read those sections; plan claims cite what was read (file:line). The `planner` subagent does the whole gather in its own context when it authors the plan (Plan author). When the parent writes the plan itself: todo_write the gather first — survey chunks `delegate:`, the parent's citation reads `self:` (DELEGATE; the hook reminders engage only after a list exists) — and a broad describable survey chunk (find every X, map module Y) goes to a subagent per DELEGATE; the parent keeps the reads its claims cite.
  - Plan author: the `planner` subagent writes the plan draft — spawn rules `~/agent-setup/delegate.md` SUBAGENT-PLAN. The parent drives the pipeline itself: `check-plan.sh`, the review rounds, the approval, the owner conversation.

## Planned plan format

Use this order. The owner part ends at the horizontal rule; keep it short and easy to scan. The agent part starts after the rule and carries the implementation detail.

```markdown
## Description

- 1–3 short sentences in plain English: what the change does and why — the owner gets the point at a glance before any detail. No file names, function names or internal terms (OWNER-CHAT rules apply).

## User Review Required

- Only questions, breaking changes, trade-offs or risks the owner must weigh.
- Omit this whole section when there are none.
- Use a GitHub alert (`> **IMPORTANT**`, `> **WARNING**` or `> **CAUTION**`) for a critical item.

## Proposed Changes

- 2–5 short bullets: what changes, why, and the owner-visible risk or rollback.
- Write for the owner in plain English. File lists and technical detail stay in the agent part.

## Verification Plan

### Manual Verification

- Owner tests after implementation, in order; only tests the agent cannot run itself.
- Each step: what it checks + where (Mac or server), one command in a code block, expected result.
- Mark each step `before commit` or `after push`; a read-only step that does not depend on another step may also be marked `independent`.
- No placeholders. An expected exit code is checked by its own next step, `echo $?`.
- None → `Nothing to test: <reason>`.

---

## Agent Implementation Details

### Implementation Steps

1. Ordered implementation steps for the agent.

### Automated Tests

- Exact commands the agent will run.
- Say which tests are existing and which are new.
- A fixture for data another program produces follows its real format, from a real sample or the producer's config.

### Files to Modify

**area or component**

- [MODIFY] [file basename](file:///absolute/path) — what changes
- [NEW] [file basename](file:///absolute/path) — what it adds
- [DELETE] [file basename](file:///absolute/path) — why it is removed

### Docs to Update

- Every affected KI module and owner-docs file, or `none — <reason>`.

### Couplings

- Each file this change copies knowledge from + the Repo checklist line, or `none — <reason>`.

### Success Criteria

- Observable results that mean the change works.

### Limits

- What the change will not check, handle or cover.

### Resume State

- Only when continuing prior work: objective, done before, pending, unverified, blockers, verification notes.
```

## Medium plan format

Use this shorter order. It keeps owner approval and test planning, but leaves out the full plan's separate docs, coupling and success sections. A docs file that changes is listed under "Files to Modify". A Medium plan must include the top line `Mode: Medium` near `Repo:` and `Complexity:`.

```markdown
## Description

- 1–3 short sentences in plain English: what the change does and why — the owner gets the point at a glance before any detail. No file names, function names or internal terms (OWNER-CHAT rules apply).

## User Review Required

- Only questions, breaking changes, trade-offs or risks the owner must weigh.
- Omit this whole section when there are none.

## Proposed Changes

- 2–5 short bullets: what changes, why, and the owner-visible risk or rollback.

## Verification Plan

### Manual Verification

- Owner tests after implementation, in order; only tests the agent cannot run itself.
- Each step: what it checks + where (Mac or server), one command in a code block, expected result.
- Mark each step `before commit` or `after push`; a read-only step that does not depend on another step may also be marked `independent`.
- None → `Nothing to test: <reason>`.

---

## Agent Implementation Details

### Implementation Steps

1. Ordered implementation steps for the agent.

### Automated Tests

- Exact commands the agent will run.
- Say which tests are existing and which are new.

### Files to Modify

**area or component**

- [MODIFY] [file basename](file:///absolute/path) — what changes
- [NEW] [file basename](file:///absolute/path) — what it adds
- [DELETE] [file basename](file:///absolute/path) — why it is removed

### Risks and Limits

- Main implementation risks, what the change will not cover, and the rollback or escape path.
```

Format rules:

- The owner part must explain the change in plain English before any technical detail. It must say what problem exists, what will change, what the result will be, what will not change, and what the owner must do. Explain technical terms in a few words. If the owner cannot tell what breaks, what he must do, or what stays the same, the plan is not ready.
- "Description" is required and comes first in the owner part, before "User Review Required" — `check-plan.sh` enforces the section. It is the one-glance version: 1–3 plain-English sentences, no file names or internal terms.
- "Files to Modify" groups files by area with a bold label. Each file line has the exact shape `- [TAG] [basename](file:///absolute/path) — change`, tagged `[NEW]`, `[MODIFY]` or `[DELETE]`; a `[NEW]` line that intentionally creates a missing parent ends with `(create parent)`. Encode spaces in the file URL as `%20`.
- Docs to update in a full Planned plan: grep the KIs and owner docs for every name the change touches — commands, scripts, files, settings, warnings — and list each file with a hit as "update" or "no change: <reason>". A Medium plan lists changed docs directly under "Files to Modify".
- A plan that adds a part to work around another names the simpler alternative and why not. A task naming a decision report follows its recommendation, says where it deviates and why. ✗hide a gap by leaving it out.

## Pipeline

1. Write or update the plan.
2. Run `~/agent-setup/scripts/check-plan.sh <plan file>` until it prints `plan ok`.
3. Run the plan review (PLAN-REVIEW; skipped for Medium plans and for `Complexity: 1-3`, whose checklist the agent runs itself).
4. Add one top metadata line to the plan: `Plan review: no findings` or `Plan review: N findings fixed`; include the report link when there is one. For a skipped review use `Plan review: skipped — Medium mode` or `Plan review: skipped — Complexity 1-3`.
5. Approval:
   - Native: call `exit_plan_mode`. If the owner edited the plan, follow the approved version exactly.
   - Fallback: show PLAN-CHAT and ask for approval.
6. On approval: run `save-progress` (Plan approved, not started), then implement.
7. Implement → local checks → review step (`~/agent-setup/workflow.md` REVIEW) → update the plan's "Proposed Changes" and "Manual Verification" to what was built (each deviation one line; a changed Manual Verification step → the review also checks it does what its check line says and runs as written; the plan file stays until the owner confirms the tests passed) → OWNER-TESTS `before commit` → HANDOFF → on approval commit and push → OWNER-TESTS `after push` → the Finalize question (merged into the commit question when `~/agent-setup/handoff.md` allows).

## PLAN-REVIEW

Plan review, after `check-plan.sh` prints `plan ok`, before approval — skipped for Medium plans and for plans marked `Complexity: 1-3` (the agent runs this checklist itself, no subagent). Subagent (Devin: the profile the Review profile section of `~/agent-setup/delegate.md` selects — `full-review` or `fast-review` when the plan-review conditions there hold; spawn rules `~/agent-setup/delegate.md` SUBAGENT-REVIEW) gets only the task goal, round number and plan file; reads the repo itself.

Helpers: a large plan — `Complexity: 6+` or more than ~8 files in "Files to Modify" — gets scout splitting by default: when the plan's factual claims split into independent claim groups (per Files to Modify area or claim cluster), the reviewer spawns one `scout` child per group (at most 9; `~/agent-setup/delegate.md` Chunks helper children — `extra:` title, background), each with its claims and cited sources. Splitting is skipped only when the reviewer states a short reason in the report why it would not help. It keeps the plan-level checks itself (owner part, Proposed Changes match, Manual Verification, duplication) and re-reads each claim's cited lines before writing it as a finding. Any other plan is checked by the reviewer alone.

Checks:

- Every factual claim about repo/server/tools has a source (file:line, owner output, vendor doc) and matches it — no source = finding.
- Every Manual Verification command does what its check line says, runs as written (no placeholders, right flags, sudo where needed) and prints no secret (conventions.md → Secrets; the owner pastes output back).
- Safe step order — data saved before anything is moved/deleted, irreversible steps last with owner confirmation (ACTION-SAFE).
- "Proposed Changes" matches the agent part (risks, lost data, decisions).
- The owner part clearly answers the required plain-English points: the problem now, what will change, the result, what stays the same, and what the owner must do. A missing or unclear point = finding.
- The owner part is in OWNER-CHAT plain English — an internal name (function, variable, internal issue number) in the owner part = finding.
- The intended change uses the simplest direct structure: related logic stays together, steps follow dependency order, and no extra layer or split exists without a behavior need. A clearly simpler grouping, or a part that only compensates for another part → finding with the simpler way.
- The intended change does not duplicate data or logic that already exists elsewhere in the repo (a list, a set of names, a format, a constant, a helper): it reuses the existing one. A second copy kept in sync by a Repo checklist line still counts as duplication → finding — unless reuse is not possible (a checker that must restate what another file produces; then `~/agent-setup/workflow.md` CODE: COUPLING applies).

Finding = matters for the outcome: wrong/unsafe behavior, a command not doing what it says, unsupported claim, broken rule, text the owner would misunderstand, clearly simpler or more direct way. ✗taste/unstated_style/rewording — not findings, no round for them. Unsure → not a finding; decide once, ✗re-argue.

Output as `reviewer` skill: full report `$SCRATCH/reports/plan-review-<slug>.md`; one-line return `Plan review #N: X findings (<counts by severity>)` (e.g. `Plan review #2: 1 finding (1 low)`) | `Plan review #N: no findings`. Later rounds resume the same subagent (`run_subagent` `resume` — `~/agent-setup/delegate.md` SUBAGENT-REVIEW): pass the round number, the previous findings and only the delta — a generated diff file of the kept pre-fix plan against the current one (keep the pre-fix plan, e.g. `$SCRATCH/plans/<slug>.prev.md` for fallback plans or `$SCRATCH/reports/<slug>.prev.md` for native plans; save the delta under `$SCRATCH/reports/`), so the reviewer needs no commands. Findings → fix plan → `check-plan.sh` until `plan ok` → review again; none → approval. Plan changed between approval request and approval → delta round before showing it again; the implementation-time "Proposed Changes"/"Manual Verification" update is not a plan-review round. No subagent → do it yourself; the approval request shows 'review not independent (no subagent)'.

## PLAN-CHAT fallback

Use only when `exit_plan_mode` is not available. After the `Mode: Planned` or `Mode: Medium` first line (MODES), chat is only this template — ≤~10 lines, blank lines not counted; one line per label, except Changes: label line + 2–4 "- " lines, one per owner-visible change; ≤~15 words, one clause; parentheses only for file names; empty labels omitted, ✗"none" lines; formatting per `~/agent-setup/handoff.md` Formatting (blank line between paragraphs, ✗trailing spaces — terminal chat ignores markdown hard breaks); details in the plan file:

```
Status: plan ready | blocked: <reason>

Task: <step and one-line goal>

Complexity: <N>/10 — <plain-English reason>

Plan: <clickable link>

Changes:
- <owner-visible change>
- <owner-visible change>
- <owner-visible change>

Plan review: <rounds — findings fixed per round, result> (<report link>)

Differs from the work order: <only if any; details in the plan>

Before approving: <owner action needed first, only if any>

<the Before approving action per OWNER-CHAT — only when set>
Approve the plan? (only when Before approving is not set)
```

Status: "plan ready", or "blocked: <reason>" when no plan can be written yet. Task: work-order step or task name + one-line goal. Plan: plan file link (LINKS). Changes: behavior, commands, docs; file/function/test lists stay in the plan file or report. Plan review: rounds + findings fixed per round + result + report link (LINKS, PLAN-REVIEW), e.g. `Plan review: 3 rounds — 2 fixed, 1 fixed, 0 left`; "fixed" counts findings closed after each round, "left" = findings still open after the last round; a Medium or `Complexity: 1-3` plan omits this line and appends `; same checklist, independent plan review skipped` to its `Complexity:` line. Differs from the work order: only when the plan deviates from the work order or docs it follows; details in the plan. Before approving: an owner action needed first (a decision or a manual step), only if any — it closes the message per OWNER-CHAT (a manual step as its own paragraph ending "Paste the output.", a decision as the closing question); "Approve the plan?" only after it is settled. Closing = the single question "Approve the plan?", or the pending Before approving action. Resume state and verification notes go into the plan file, ✗chat.
