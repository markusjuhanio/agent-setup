# agent-setup

A layer of rules, skills, scripts and subagent profiles that turns an AI coding agent ([Antigravity](https://antigravity.google)) into a disciplined engineering partner — in every repository, without copying files into each project.

The agent plans before it codes, shows evidence for every claim, gets an independent review before it says "done", and asks you before anything irreversible. The same setup works in any repo on the machine.

## The problem it solves

AI agents are fast but unreliable by default:

- they state guesses as facts,
- they claim work is done without proof,
- they skip review because nothing forces them to,
- they lose all context when the session ends,
- they happily run commands that touch production.

This repo adds process around the agent: written rules it must follow, skills for recurring jobs, helper scripts, and per-project memory so it knows your codebase.

## Repository layout

| Path | What it is |
|---|---|
| `plugin.json` | Antigravity plugin manifest so the whole setup loads as one unit. |
| `hooks.json` | Lifecycle hook that runs `scripts/git-safety-hook.sh` before shell commands. |
| `rules/AGENTS.md` | Always-on rules injected into every session: evidence, honesty, planning, plain language, commit discipline. |
| `workflow.md` | The runtime: how the agent reads context, logs work, reviews changes and talks to you. |
| `planned-mode.md` | The spec for Medium and Planned tasks: native plan artifacts, complexity scoring, review checklist, approval pipeline. |
| `delegate.md` | Delegation mechanics and review-subagent spawn rules; read on demand, before the first subagent spawn or `run_workflow` of a session. |
| `handoff.md` | The end-of-session handoff format; read on demand, after the review step. |
| `skills/` | 19 task skills — procedure manuals the agent loads when a job matches (see below). |
| `agents/full-review.md` | Profile for the independent review subagent — plan reviews and larger or risky change reviews. |
| `agents/fast-review.md` | Profile for fast reviews of small low-risk changes and plans. |
| `scripts/` | Enforcement and helper scripts, called by the agent or by the owner. |
| `agent-template/` | Templates and a guide for onboarding a new repository. |
| `projects/` | Per-repository agent files (work logs, knowledge items). Git-ignored — stays on this machine. |

## How it works

### 1. Rules that are always on

`rules/AGENTS.md` is loaded by the `agent-setup` Antigravity plugin, so every session in every repo starts with the same non-negotiables:

- **EVIDENCE** — a claim about the code counts as verified only if the agent read the file or ran the command in this session. Everything else is marked unsure.
- **CANDOR** — the agent must push back on a bad request or a wrong assumption instead of agreeing.
- **HALT** — one direct question when a real choice appears; no guessing on anything that matters.
- **VERIFY / REVIEW** — no "done" before an independent review subagent has checked the change; a small docs-only diff that meets the rules in `workflow.md` gets the agent's own re-read instead.
- **DELEGATE** — broad, independent chunks of work (surveys, scans, reviews, doc updates) go to subagents, so the main agent keeps its context for the decisions only it can make.
- **OWNER-CHAT / HANDOFF** — every message to you is short, plain English, conclusion first (workflow.md).

### 2. Four ways to work

Tasks follow one of four modes by scope and risk:

- **Direct** — questions, or changes to docs and comments only. Fast path: narrow search first when search words are clear, answer, local checks, review, handoff.
- **Fast** — small, local, reversible code or config edits: at most 5 files and 150 changed lines (test files not counted), nothing touches auth, secrets, permissions, data deletion or migration, server or deploy behavior, or dependencies. No plan file and no plan approval — but the same local checks, independent review and your commit approval. No work-log entry: the commit is the record. Fast uses narrow context: the files to edit, direct references, and only the conventions sections that apply.
- **Medium** — low-risk code or config edits beyond Fast: at most 10 files and 400 changed lines (test files not counted), with the same risk exclusions. The agent writes a concise plan artifact: what changes, which files, how to test it, and key risks. You approve via the plan card. Medium plans skip the independent plan-review subagent; a complexity score of 6–10 moves the task to Planned first. The final change review stays independent.
- **Planned** — every other code or config change. The agent writes a plan artifact first (goal, risks/questions, changes + files, verification). An independent subagent reviews it (skipped for plans scored `Complexity: 1-3`), and once clean, the plan card shows the Proceed button for approval.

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
| `scan-quality` | Read-only scan for existing bugs, reliability and failure-handling risks, deploy issues, and critical test gaps. |
| `scan-architecture` | Read-only macro-level scan for structural health, unnecessary abstractions, duplication, config fragmentation, workarounds, and bloat. |
| `qa-cases` | Turns a plan's test material into a manual QA list for Jira. |
| `decision-report` | A strong model makes a design decision once; a cheaper model implements it later. A draft mode skips review and commit. |
| `explain-project` | One overview of a codebase. |
| `onboard-project` | Guided tour of a codebase, one chapter per message. |
| `project-features` | Generated user-visible feature list for a codebase. |
| `explain-agent` | Explains this agent setup itself. |
| `create-commit-msg` | Proposes the commit message; nothing else. |
| `test-me` | Quizzes you on the project, including customer mode, so you learn it. |

### 4. Scripts

Helper scripts in `scripts/`:

- `lint-rules.sh` — fails if `rules/AGENTS.md` or any markdown file grows past Antigravity's rule or read limits.
- `archive-work-log.sh` — moves finished work-log entries into monthly archives.
- `git-safety-hook.sh` — `PreToolUse` hook that blocks force-push and forces confirmation on `git reset`, `clean`, `checkout`, `restore`, and `stash`.
- `sync-antigravity-config.sh` — links `~/agent-setup` into `~/.gemini/config/plugins/agent-setup` and removes legacy `~/agent-setup` symlinks.
- `test-agent-setup.sh` — runs behavioral checks for `lint-rules.sh`, `archive-work-log.sh`, `git-safety-hook.sh`, and `agy plugin validate --strict`.

### 5. Per-project memory

Each repository gets agent files in one of two places (`workflow.md` ROOTS decides automatically):

- **in-repo** — `docs/ki/` (knowledge items and conventions) plus `docs/work-log.md`, committed with the code;
- **off-repo** — `~/agent-setup/projects/<repo name>/`, kept on this machine only: a plain folder, never a git repo.

The work log is the session-to-session memory: objective, plan summary, evidence, verification status, open TODOs. New entries go on top; finished ones are archived monthly. `agent-template/SETUP.md` walks through onboarding a repo and includes a 6-step test that proves the setup actually works on your model.

## The life of a task

A planned task:

```
request → plan artifact → plan review (subagent)
        → native Proceed approval on plan card → you approve
        → implement → local checks → code-reviewer (subagent)
        → your manual tests → commit (approved message) → push
        → after-push tests → finalize (work log + archive)
```

A Medium task uses the same implementation path, but the plan is short and the plan-review subagent is skipped.

A Fast task skips the plan steps: `request → edit → local checks → change review → commit approval → push`. Its commit is the record — no work-log entry.

You see two approval points on a Medium or Planned task — the plan and the commit message — plus test steps where only you can check (a phone, a server, a deploy). A Fast task asks only for the commit.

Write "pre-approved" in a task prompt and the agent skips those questions for that task — plan approval, the commit question and the finalize question. The reviews, local checks and your manual test steps still run, and anything risky or unclear still stops to ask.

## Setup

Requires Antigravity (IDE or CLI), git and bash. Developed on macOS; the scripts are written for bash 3.2 and BSD tools, so they also run on Linux.

```bash
# 1. Clone to ~/agent-setup — the rules and skills reference this exact path
git clone https://github.com/markusjuhanio/agent-setup.git ~/agent-setup

# 2. Register ~/agent-setup as a native Antigravity plugin
~/agent-setup/scripts/sync-antigravity-config.sh
```

Finally, onboard each repository: open it in Antigravity and ask "May agent files be added to the repo?" — the answer picks the in-repo or off-repo layout. Then follow [`agent-template/SETUP.md`](agent-template/SETUP.md): copy the templates, fill in the project facts, run `sync-kis`, and run the built-in 6-step test to confirm everything loads.

## Design principles

- **Evidence over confidence.** Unsure is said out loud; nothing is filled in.
- **Independent review.** The agent that writes the code never marks its own work reviewed — a separate subagent does. One exception: a small docs-only diff that meets the rules in `workflow.md`, which the agent re-reads itself.
- **The owner keeps the decisions.** Plans, commit messages, server tests and deploys need your approval.
- **Plain language.** Everything you read — chat, plans, reports — is short, common-word English.
- **Everything is files.** Rules are markdown, skills are markdown, helpers are bash. Auditable, diffable, versioned — no hidden prompt magic.
