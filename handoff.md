# Handoff — end-of-session summary (HANDOFF in `~/agent-workflow/workflow.md`)

Read this after the review step, before closing an implementation session. Write naturally in plain language (`~/agent-workflow/workflow.md` OWNER-CHAT and OWNER-TESTS apply — match the owner's chat language). No rigid key-value template.

## Walkthrough

- **Small changes** (Direct, Fast, or small Medium): include a short 2–4 bullet summary of owner-visible changes directly in chat.
- **Larger changes** (Planned or multi-file Medium): write a native Antigravity `walkthrough.md` artifact (`ArtifactMetadata` with `UserFacing: true`, `RequestFeedback: false`) covering what changed, verification results and any deviations from the plan, then point to the artifact in chat without repeating it. Include proof artifacts when they apply:
  - **Architecture / flow diagram**: when the change alters data flow, module boundaries, or system structure, include a concise Mermaid diagram (before/after or flow) so the owner can verify the design without reading the diff.
  - **Browser screenshots**: when the change affects a web UI that can be opened locally, verify the changed flow with the `browser` subagent and embed the screenshots in `walkthrough.md` (copied into the artifact directory first).

## What the handoff message includes

1. **Summary** — the short bullets (small change) or a brief note pointing to the `walkthrough.md` artifact (larger change).
2. **Review result** (required — never skip) — short line showing it ran plus a clickable link to the report (match the chat language, e.g. `Change review: 2 rounds — [report](...)` or in Finnish `Katselmointi: 2 kierrosta — [raportti](...)`), or `skipped — tiny docs diff` when applicable. No finding counts needed in chat.
3. **Owner docs** _(only if changed)_ — quote up to 2 changed sentences with `file:line`, or link `$SCRATCH/reports/owner-docs-<name>.md` when more changed.
4. **Manual tests** _(only if any)_ — if `before commit` or unmarked steps remain, present the next step per `OWNER-TESTS` and end with `"Paste the output."` (hold the commit question until they pass). If only `after push` steps remain, note how many follow after the push.
5. **Commit proposal** — when no `before commit` test is pending (and no open decision blocks it), show the exact commit message from `create-commit-msg` and end with one direct question asking to commit and push.

## Special cases

- **Pre-approved task** (`~/agent-workflow/workflow.md` PRE-APPROVED): commit and push first, then send the handoff as a short status update with no closing question.
- **One-commit finish**: when the task has a work-log entry and no Finalize check needs the owner — no `[ ]` left, no `after push` test, no deploy check, no outside verification pending — run `finalize-task` → One-commit finish before the commit so the finished entry rides in the same commit, and mention in the commit question that pushing ends the task. Confirm from `git status -sb` after pushing. Otherwise keep Finalize separate after commit, push and all owner checks pass.
