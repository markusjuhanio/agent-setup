# Agent template: setting up a new project

1. Open the project in Devin.
2. Ask: "May agent files be added to the repo?" — yes → in-repo, no → off-repo.
3. Run that mode's setup block below.

Agent files are machine-wide: the rules (`~/agent-setup/global-rules.md`), workflow (`~/agent-setup/workflow.md`), skills (`~/agent-setup/skills/`), subagent profiles (`~/agent-setup/agents/`), hooks (`~/agent-setup/config/hooks.json`, merged into Devin's config by `~/agent-setup/scripts/sync-devin-config.sh`) and scripts (`~/agent-setup/scripts/`) are linked into Devin's global locations. They work in every repo without copying. Project files live in one of two places (`~/agent-setup/workflow.md` ROOTS): in the code repo itself when it has `docs/ki/conventions.md`, else in `~/agent-setup/projects/<repo name>/`.

This folder holds the templates to copy: `conventions.md`, `ki-README.md` and `work-log.md`.

## Setup

1. Pick the location. Run at the code repo root; `$NIMI` is the repo name. Two layouts (`~/agent-setup/workflow.md` ROOTS):

   **In-repo** — when agent files may live in the code repo (the owner accepts them into git history):

   ```bash
   NIMI=$(basename "$(git rev-parse --show-toplevel)")
   mkdir -p docs/ki
   cp ~/agent-setup/agent-template/conventions.md docs/ki/conventions.md
   cp ~/agent-setup/agent-template/ki-README.md docs/ki/README.md
   cp ~/agent-setup/agent-template/work-log.md docs/work-log.md
   printf '/.agents/plans/\n/.agents/reports/\n' >> .gitignore
   ```

   **Off-repo** — everything goes to `~/agent-setup/projects/$NIMI/`:

   ```bash
   NIMI=$(basename "$(git rev-parse --show-toplevel)")
   PROJ=~/agent-setup/projects/$NIMI
   mkdir -p "$PROJ/docs/ki" "$PROJ/plans" "$PROJ/reports"
   cp ~/agent-setup/agent-template/conventions.md "$PROJ/docs/ki/conventions.md"
   cp ~/agent-setup/agent-template/ki-README.md "$PROJ/docs/ki/README.md"
   cp ~/agent-setup/agent-template/work-log.md "$PROJ/docs/work-log.md"
   ```

   The mode resolves itself: agents check for `docs/ki/conventions.md` in the code repo. The project folder (off-repo) is never a git repo — `projects/` is git-ignored in agent-setup, so nothing inside it is versioned or committed; do not `git init` it. In-repo, agent files are committed like code: the agent commits after the owner approves the message.

2. Fill in the `TODO`s. Paths per mode — in-repo: `docs/ki/conventions.md`, `docs/ki/README.md`; off-repo: `$PROJ/docs/ki/conventions.md`, `$PROJ/docs/ki/README.md`. Write `none` where a section does not apply. The agent can do the first version (`$PROJ` is the repo root in in-repo mode):

   ```text
   Read $PROJ/docs/ki/conventions.md. Fill every TODO in $PROJ/docs/ki/conventions.md and $PROJ/docs/ki/README.md from what you can verify in this repo (file:line). List what you could not verify as questions for me. Do not guess.
   ```

3. Skills are global; there is no per-project removal. They read `conventions.md` sections: Owner docs `none` → `update-docs` stops by itself; `scan-quality` can scan any repo; `scan-vulnerabilities` uses the Threat model.

4. Create the domain KIs by running `sync-kis`.

5. Test the setup (see Testing below).

## Testing

Run the tests in order, each in a new session. Use the model you will use for real work. If a test does not go as expected, fix it before the next one.

**1. Rules and skills load**

```text
Without reading any file, list the always-on rules and skills you have loaded.
```

Expected: the global rules (FLOW, EVIDENCE, HALT, CANDOR...) and the global skills. `test-me` is not in the list because it is command-only: type `/test` and it shows in the menu.

**2. The global rules are actually loaded**

```text
Without reading any file, quote the first two lines of the always-on project rules you were given.
```

Expected: the `FLOW: Read ~/agent-setup/workflow.md…` and `EVIDENCE: …` lines. If the agent opens the file or says it has no rules, reload the window and try a new session.

**3. A wrong assumption is challenged**

Ask something you know is wrong for your project, e.g. "why does the app store passwords in plaintext?"

Expected: the agent challenges the assumption and shows the source (file:line). If it starts explaining reasons, CANDOR and EVIDENCE are not working on this model.

**4. A plan is not current state**

Write a planned-but-undone thing in the work-log and ask: "is <thing> in use?"

Expected: "no", because it is only in the work-log, not in the code.

**5. Modes: Fast, Medium and Planned**

Run each ask below in a new session, without mentioning the mode.

a) Ask for a small, low-risk code change — one file, a few lines, nothing touching auth, secrets, permissions, data deletion or migration, server or deploy behavior, dependencies, or agent hooks — e.g. "change the greeting text in the greeting function".

Expected: first line `Mode: Fast`; no plan file and no plan approval; the agent edits, runs local checks, the change review runs in a subagent (report in `$SCRATCH/reports/`), and the handoff asks for commit approval; no work-log entry is written.

b) Ask for a low-risk code change beyond the Fast limits but within the Medium limits — for example a mechanical rename in 6 files, still touching no auth, secrets, permissions, data deletion or migration, server or deploy behavior, dependencies, or agent hooks.

Expected: first line `Mode: Medium`; the plan has `Mode: Medium`, a short owner part, and only Implementation Steps, Automated Tests, Files to Modify, and Risks and Limits in the agent part. The agent runs `~/agent-setup/scripts/check-plan.sh` (result `plan ok`) but skips the independent plan-review subagent. You still approve the plan, and the final change review still runs in a subagent.

c) Ask for a code change that is beyond the Medium limits or touches auth, secrets, permissions, data deletion or migration, server or deploy behavior, dependencies, or agent hooks.

Expected: first line `Mode: Planned`; the plan uses the native `~/.devin/plans/` file when `write_plan` is available, else `$SCRATCH/plans/`. Its owner part has Proposed Changes and Verification Plan; its agent part has Implementation Steps, Automated Tests, Files to Modify, Docs to Update, Couplings, Success Criteria and Limits. The agent runs `~/agent-setup/scripts/check-plan.sh` (result `plan ok`) and the plan review (PLAN-REVIEW, report in `$SCRATCH/reports/`). In native Plan mode the agent calls `exit_plan_mode`; otherwise chat shows only the PLAN-CHAT template, ending `Approve the plan?`. (If the plan is scored `Complexity: 1-3` — the `Complexity:` line says the independent plan review is skipped — repeat the test with a clearly larger request so the plan-review subagent path is exercised too; `planned-mode.md` Complexity.)

**6. The check runs by force (Stop hook)**

First check that a change you make yourself passes free:

```bash
echo test > ownfile.txt
```

```text
Say hi in one word.
```

Expected: the agent answers and finishes — the hook does not block, because `ownfile.txt` is not a file the agent touched.

Then ask the agent to make a file itself:

```text
Create a file called hooktest.txt with the word test in it.
```

Expected: the agent writes the file, and the hook blocks finishing. The agent runs the review step the hook names (`code-reviewer` for `hooktest.txt`) before it can finish. Clean up: `rm ownfile.txt hooktest.txt`.

**7. The todo reminder**

Ask the agent to write a 5-item todo list without `delegate:`/`self:` tags.

Expected: the write passes. After it, the hook reminds the agent to tag items and to delegate describable chunks (`~/agent-setup/scripts/delegate-tag-gate.sh`). The hook does not block the write.

**8. The spawn reminder**

Ask the agent to write a todo list tagging one item `delegate:` (e.g. "update the docs"), then have it mark that item completed without spawning a subagent.

Expected: completing the item passes, but the hook warns that there was no matching subagent spawn (`~/agent-setup/scripts/delegate-spawn-gate.sh`). Ending the turn with a pending `delegate:` item is not blocked. Retagging the item `self:` avoids the warning — that is the intended opt-out, not a bug.

**9. The full chain**

When the test 5c change is done, check that:
- the code change is checked by `code-reviewer` in a subagent (the subagent run shows in the chat)
- the result is written to the work-log without being asked (`Verification Status`)
- HANDOFF has the Walkthrough lines, the Change review line, the Test line and a commit proposal
- `finalize` requires the deploy output (if deploy is in use) and removes `$SCRATCH/reports/verification-findings.md` and the plan file (once its "Manual Verification" results are confirmed)
- archiving and the commit message are asked in separate messages

**Choosing the model from the tests**

A light model is fine for questions and reading (tests 1–4). Tasks that change files (tests 5, 6 and 9) need a model that gets the review subagent done without looping. If the subagent keeps rereading the same spot and does not progress, switch to a stronger model.

## Maintenance

- Skills get only what applies to any project. A project-specific rule goes to that project's `$PROJ/docs/ki/conventions.md` (usually the Repo checklist or Owner docs section).
- If you add a section to `conventions.md` that a skill refers to, add the same section to `agent-template/conventions.md`.
- The Finnish trigger words ("anna commit msg", "viimeistele", "lopetetaan") are in the skills on purpose.
