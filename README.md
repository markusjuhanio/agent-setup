# agent-setup

A layer of rules, skills, scripts and hooks that turns a general-purpose AI coding agent ([Devin](https://devin.ai)) into a disciplined engineering partner — in every repository, without copying files into each project.

The agent plans before it codes, shows evidence for every claim, gets an independent review before it says "done", and asks you before anything irreversible. The same setup works in any repo on the machine.

## The problem it solves

AI agents are fast but unreliable by default:

- they state guesses as facts,
- they claim work is done without proof,
- they skip review because nothing forces them to,
- they lose all context when the session ends,
- they happily run commands that touch production.

This repo adds process around the agent: written rules it must follow, skills for recurring jobs, scripts that enforce review and remind it when delegation is skipped, and per-project memory so it knows your codebase.

## Repository layout

| Path | What it is |
|---|---|
| `global-rules.md` | Always-on rules injected into every session: evidence, honesty, verification, delegation, plain English, commit discipline. |
| `workflow.md` | The runtime: how the agent reads context, logs work, reviews changes and talks to you. |
| `planned-mode.md` | The full spec for Medium and Planned tasks: plan formats, complexity scoring, review checklist, approval pipeline. |
| `delegate.md` | Delegation mechanics and review-subagent spawn rules; read on demand, before the first tagged list or spawn of a session. |
| `handoff.md` | The end-of-session handoff format; read on demand, after the review step. |
| `skills/` | 20 task skills — procedure manuals the agent loads when a job matches (see below). |
| `agents/full-review.md` | Profile for the independent review subagent — plan reviews and larger or risky change reviews (pins `swe-2-1-high`). |
| `agents/fast-review.md` | Profile for fast reviews of small low-risk changes and plans (pins `swe-2-1-low`). |
| `agents/worker.md` | Profile for delegate chunks that write files or run commands (pins `swe-2-high`). |
| `agents/scout.md` | Profile for read-only research subagents (pins `swe-2-high`). |
| `scripts/` | Enforcement and helper scripts, called by hooks or by the agent. |
| `config/` | Canonical Devin hooks block, merged into `~/.config/devin/config.json` by `scripts/sync-devin-config.sh`. |
| `agent-template/` | Templates and a guide for onboarding a new repository. |
| `projects/` | Per-repository agent files (work logs, knowledge items). Git-ignored — stays on this machine. |

## How it works

### 1. Rules that are always on

`global-rules.md` is linked into Devin's global rules file, so every session in every repo starts with the same non-negotiables:

- **EVIDENCE** — a claim about the code counts as verified only if the agent read the file or ran the command in this session. Everything else is marked unsure.
- **CANDOR** — the agent must push back on a bad request or a wrong assumption instead of agreeing.
- **HALT** — one direct question when a real choice appears; no guessing on anything that matters.
- **VERIFY / REVIEW** — no "done" before an independent review subagent has checked the change; a small docs-only diff that meets the rules in `workflow.md` gets the agent's own re-read instead.
- **DELEGATE** — broad, independent chunks of work (surveys, scans, reviews, doc updates) go to subagents, so the main agent keeps its context for the decisions only it can make; at most 9 run at once. Hooks remind the agent when a tagged chunk had no matching spawn.
- **OWNER-CHAT / HANDOFF** — every message to you is short, plain English, conclusion first (workflow.md).

### 2. Four ways to work

Every task starts with a mode declaration:

- **Direct** — questions, or changes to docs and comments only. Fast path: narrow search first when search words are clear, answer, local checks, review, handoff.
- **Fast** — small, local, reversible code or config edits: at most 5 files and 150 changed lines (test files not counted), never auth, secrets, permissions, data deletion or migration, server or deploy behavior, dependencies, or agent hooks. No plan file and no plan approval — but the same local checks, independent review and your commit approval. No work-log entry: the commit is the record. Fast uses narrow context: the files to edit, direct references, and only the conventions sections that apply.
- **Medium** — low-risk code or config edits beyond Fast: at most 10 files and 400 changed lines (test files not counted), with the same risk exclusions. The agent writes a short plan: what changes, which files, how to test it, and the main risks. You approve the plan. Medium plans skip the independent plan-review subagent; a complexity score of 6-10 moves the task to Planned first. The final change review stays independent.
- **Planned** — every other code or config change. The agent writes a full plan file first: what changes, why, risks, docs, couplings, and how you test it. In Devin Plan mode it uses the native plan file under `~/.devin/plans/` and the native approval view; otherwise it uses a fallback plan under `$SCRATCH/plans/` and asks in chat. A script validates the plan's structure, and an independent subagent reviews it (skipped for plans scored `Complexity: 1-3`).

On approval a Medium or Planned task is implemented with its own checks, a second independent review (started by `code-reviewer`; `code-verifier` can run tests), and a short list of manual test steps. Independent read-only steps may share one message; dependent or risky steps stay one per message. A Fast task runs the same checks, review and commit approval without the plan. You approve the message; it commits. Server-side tests and deploys stay yours. Model choice stays yours too — nothing in the setup switches models; a stronger model plans and reviews more reliably, a lighter one answers questions faster.

### 3. Skills

Skills are small procedure manuals the agent loads on demand — triggered by what you ask, not by guessing:

| Skill | What it does |
|---|---|
| `code-reviewer` | Starts an independent code-change review; the verifier uses `code-verifier`. |
| `code-verifier` | Verifies a code or config change, with tests where useful. |
| `reviewer` | Same, for docs-only changes. |
| `save-progress` | Writes session state into the project work log. |
| `finalize-task` | Checks a finished task and marks its work-log entry done. |
| `resume-task` | Rebuilds context for a task from the work log. |
| `sync-kis` / `update-docs` | Keeps the project's knowledge base and owner docs in sync with the code. |
| `scan-vulnerabilities` | Read-only attacker-minded scan for concrete vulnerabilities, secrets, and attack paths. |
| `scan-quality` | Read-only scan for bugs, fragile design, reliability risks, and maintenance problems. |
| `qa-cases` | Turns a plan's test material into a manual QA list for Jira. |
| `decision-report` | A strong model makes a design decision once; a cheaper model implements it later. A draft mode skips review and commit. |
| `explain-project` | One overview of a codebase. |
| `onboard-project` | Guided tour of a codebase, one chapter per message. |
| `project-features` | Generated user-visible feature list for a codebase. |
| `explain-agent` | Explains this agent setup itself. |
| `create-commit-msg` | Proposes the commit message; nothing else. |
| `test-me` | Quizzes you on the project, including customer mode, so you learn it (`/test`). |
| `finnish-lang` | Style guide for all Finnish text the agent writes; triggers on "suomeksi" and Finnish docs work. |
| `model-benchmark` | Benchmarks CLI models across all effort levels on 5 role-based repository questions, with cooldowns (`/model-benchmark`). |

### 4. Enforcement: hooks and scripts

Devin hooks run shell scripts at fixed moments. Review still blocks unfinished work; delegation hooks only remind:

- `delegate-tag-gate.sh` — after a todo list of 4+ items, reminds the agent to tag items `delegate:` or `self:` and to delegate broad, independent chunks.
- `delegate-spawn-gate.sh` — records subagent spawns and warns when a `delegate:` item is completed without a matching spawn. It does not block the todo write, the spawn, or the end of the turn. Helper spawns titled `extra:` are untracked and cannot fund an item.
- `review-gate.sh` — hooks record each file the agent's own tools create or modify (per repo; exec edits to files already dirty before the exec excepted), and on every stop the agent is blocked only while files the session touched are still unreviewed — the owner's own edits and changes in repos the session never touched pass free (once per turn, so it cannot loop).
- `lint-rules.sh` — fails if a rule file grows past what the agent's read tool can show, so no rule text is ever silently hidden.
- `check-plan.sh` — validates plan structure, size, listed files, test commands and command syntax before approval.
- `archive-work-log.sh` — moves finished work-log entries into monthly archives.
- `plain-english-reminder.sh` — injects the plain-English reminder into every prompt.
- `test-agent-setup.sh` — runs behavioral checks for plan validation and the hook scripts.

The hooks are registered in `~/.config/devin/config.json`. The wiring lives here as `config/hooks.json` — `scripts/sync-devin-config.sh` merges it into Devin's config — so the wiring and the scripts are all versioned in git.

### 5. Per-project memory

Each repository gets agent files in one of two places (`workflow.md` ROOTS decides automatically):

- **in-repo** — `docs/ki/` (knowledge items and conventions) plus `docs/work-log.md`, committed with the code;
- **off-repo** — `~/agent-setup/projects/<repo name>/`, kept on this machine only: a plain folder, never a git repo.

The work log is the session-to-session memory: objective, plan summary, evidence, verification status, open TODOs. New entries go on top; finished ones are archived monthly. `agent-template/SETUP.md` walks through onboarding a repo and includes a 9-step test that proves the setup actually works on your model.

## The life of a task

A planned task:

```
request → full plan file → check-plan.sh → plan review (subagent)
        → native plan approval, or "Approve the plan?" in chat → you approve
        → implement → local checks → code-reviewer (subagent)
        → your manual tests → commit (approved message) → push
        → after-push tests → finalize (work log + archive)
```

A Medium task uses the same implementation path, but the plan is short and the plan-review subagent is skipped.

A Fast task skips the plan steps: `request → edit → local checks → change review → commit approval → push`. Its commit is the record — no work-log entry.

You see two approval points on a Medium or Planned task — the plan and the commit message — plus test steps where only you can check (a phone, a server, a deploy). A Fast task asks only for the commit.

Write "pre-approved" in a task prompt and the agent skips those questions for that task — plan approval, the commit question and the finalize question. The reviews, local checks and your manual test steps still run, and anything risky or unclear still stops to ask.

## Setup

Requires Devin (Desktop or CLI), git, python3 (the gate scripts parse hook JSON), jq (`sync-devin-config.sh`) and bash. Developed on macOS; the scripts are written for bash 3.2 and BSD tools, so they also run on Linux.

```bash
# 1. Clone to ~/agent-setup — the hooks and skills reference this exact path
git clone https://github.com/markusjuhanio/agent-setup.git ~/agent-setup

# 2. Link the always-on rules into Devin's global rules file
ln -sfn ~/agent-setup/global-rules.md ~/.devin/global_rules.md

# 3. Link the skills directory
ln -sfn ~/agent-setup/skills ~/.config/devin/skills

# 4. Link the subagent profiles
mkdir -p ~/.config/devin/agents
ln -sfn ~/agent-setup/agents/*.md ~/.config/devin/agents/
```

Then sync the hooks into `~/.config/devin/config.json` (keeps your other settings; run again after any pull that changes `config/hooks.json`):

```bash
# 5. Merge config/hooks.json into Devin's config
~/agent-setup/scripts/sync-devin-config.sh
```

Finally, onboard each repository: open it in Devin and ask "May agent files be added to the repo?" — the answer picks the in-repo or off-repo layout. Then follow [`agent-template/SETUP.md`](agent-template/SETUP.md): copy the templates, fill in the project facts, run `sync-kis`, and run the built-in 9-step test to confirm everything loads.

## Design principles

- **Evidence over confidence.** Unsure is said out loud; nothing is filled in.
- **Independent review.** The agent that writes the code never marks its own work reviewed — a separate subagent does, and a hook enforces it. One exception: a small docs-only diff that meets the rules in `workflow.md`, which the agent re-reads itself.
- **The owner keeps the decisions.** Plans, commit messages, server tests and deploys need your approval.
- **Plain language.** Everything you read — chat, plans, reports — is short, common-word English.
- **Everything is files.** Rules are markdown, skills are markdown, gates are bash. Auditable, diffable, versioned — no hidden prompt magic.
