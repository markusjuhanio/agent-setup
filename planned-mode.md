# Planned mode — the parts of `~/agent-setup/workflow.md` that apply only to planned tasks

- Planned: every code or config change, however small (unless the owner wrote "Direct") → size first: a task touching more than ~5 commands or ~25 files → propose a split into separate tasks (each with its own plan, review and commit) and ask the owner before planning;
  otherwise → plan in a plan file (two owner sections first — plain language, no file:line citations or jargon (commands and file names are fine), labels bold not `#` headings: "For the owner" ≤8 lines total — What changes 1–2, How 1–2, Why 1, Risks and rollback 1–2, Decisions = questions only the owner can answer or "none"; a decision or a risk the owner must weigh before approving also goes first in the section, in a `> **IMPORTANT**` block; "Test it yourself" — the owner's tests after implementation, in order, each marked `before commit` (runs locally before the commit) or `after push` (runs on the server after the push): one line what it checks + where (Mac or server) + one command per numbered step in a code block (a check needing several commands becomes several numbered steps; a pipe or redirect is still one command, no multi-line scripts; no `<placeholder>`-shaped tokens anywhere in the section — commands and expected results name real values) + one line expected result, only tests the agent's own checks cannot tell, run guided per OWNER-TESTS, none → "Nothing to test: <reason>";
  then the agent sections, one heading per section, named as here: resume state — only when the task continues prior work: objective, done before, pending, unverified, blockers, verification notes; files to change — grouped by area (a bold label each: core, commands, tests, docs …), one file per line tagged `[NEW]`, `[MODIFY]` or `[DELETE]` plus a few words on the change; docs to update — every KI module and owner-docs file the change affects per $PROJ/docs/ki/conventions.md → Rules and Owner docs: grep the KIs and owner docs for every name the change touches (commands, scripts, files, settings, warnings) and list each file with a hit as "update" or "no change: <reason>"; or "none" + one-line reason; couplings — each file this change copies knowledge from (COUPLING) + the Repo checklist line, or "none" + one-line reason; success criteria; tests — a fixture for data another program produces (a log, a file, command output) follows its real format, taken from a real sample or the producer's config, never from what the code under test assumes; limits — what the change will not check, handle or cover, so the owner can decide; a plan that adds a part to work around another part names the simpler alternative and says why it was not chosen; when the task names a decision report, the plan follows its recommendation and says where it deviates and why; ✗hide a gap by leaving it out)
  (the tool's own plan mode if it has one; otherwise `$SCRATCH/plans/YYYY-MM-DD-<slug>.md`, git-ignored in both modes — ROOTS) → `~/agent-setup/scripts/check-plan.sh <plan file>` until it prints `plan ok` → plan review (PLAN-REVIEW) → in chat: PLAN-CHAT only → on approval: end the session — `save-progress` (Plan approved, not started), then the ready prompt for a new session in its own code block: `Implement the approved plan <plan link> (<task>); start from implementation.` → new session: implement → local checks → review step (REVIEW) → update the plan's "For the owner" and "Test it yourself" to what was actually built (each deviation one line; a changed "Test it yourself" step → the review step also checks it does what its check line says and runs as written; the plan file stays until the owner confirms the tests passed) → OWNER-TESTS `before commit` steps → HANDOFF → on approval commit and push → OWNER-TESTS `after push` steps → the Finalize question.

- PLAN-CHAT: planned-mode chat output after the `Mode: Planned` first line (MODES) is only this template — chat, max ~10 lines, blank lines not counted; one line per label — Changes excepted: a label line, then 2–4 "- " lines, one per owner-visible change; max ~15 words, one clause; parentheses only for file names; empty labels omitted — no "none" lines; details belong in the plan file:
  ```
  Status: plan ready | blocked: <reason>

  Task: <step and one-line goal>

  Plan: <clickable link>

  Changes:
  - <owner-visible change>
  - <owner-visible change>
  - <owner-visible change>

  Plan review: <rounds, result> (<report link>)

  Differs from roadmap: <only if any; details in the plan>

  Before approving: <owner action needed first, only if any>

  <the Before approving action per OWNER-CHAT — only when set>
  Approve the plan? (only when Before approving is not set)
  ```
  Status: "plan ready", or "blocked: <reason>" when no plan can be written yet. Task: the roadmap step or task name and its one-line goal. Plan: the plan file link per LINKS. Changes: a label line, then 2–4 "- " lines, one per owner-visible change — behavior, commands, docs; file, function and test lists stay in the plan file or report. Plan review: rounds and result, report link per LINKS (PLAN-REVIEW). Differs from roadmap: only when the plan deviates from the roadmap or docs it follows — details stay in the plan file. Before approving: an owner action needed before approving (a decision or a manual step) — only if any; when set, the action closes the message per OWNER-CHAT — a manual step as its own paragraph ending "Paste the output.", a decision as the closing question — and "Approve the plan?" is asked only after it is settled. The closing is the single question, "Approve the plan?" — or the Before approving action per OWNER-CHAT when one is pending. Resume state (objective, done before, pending, unverified, blockers) and verification notes go into the plan file, never chat.
