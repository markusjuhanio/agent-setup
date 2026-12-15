# Agent Workflow

Rules, skills, scripts, and review profiles for [Antigravity](https://antigravity.google). It turns the AI coding agent into a disciplined engineering partner in every repository, without copying setup files into each project.

The agent plans before coding, backs up claims with evidence, gets an independent review before finishing, and asks before anything irreversible. The same setup works across every repository on your machine.

## The problem it solves

AI agents are fast, but without guardrails they tend to:

- state guesses as facts,
- claim work is done without verifying it,
- skip reviews,
- lose context when a session ends,
- run risky or production-touching commands without asking.

This repo adds structure around the agent: clear rules it must follow, skills for recurring tasks, safety scripts, and per-project memory so it knows your codebase.

## Repository layout

| Path                    | What it is                                                                                                                |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| `plugin.json`           | Antigravity plugin manifest so the whole setup loads as one unit.                                                         |
| `hooks.json`            | Safety hook that runs `scripts/git-safety-hook.sh` before shell commands.                                                 |
| `rules/AGENTS.md`       | Always-on rules loaded into every session: evidence, honesty, planning, plain language, and commit rules.                 |
| `workflow.md`           | Core workflow: how the agent reads context, logs work, reviews changes, and writes to you.                                |
| `planned-mode.md`       | Instructions for Medium and Planned tasks: writing plans, scoring complexity, running plan reviews, and getting approval. |
| `delegate.md`           | How the agent delegates work to subagents and runs review agents.                                                         |
| `handoff.md`            | How the agent summarizes finished work and proposes a commit at the end of a task.                                        |
| `skills/`               | 19 task skills — step-by-step guides the agent loads when a task matches (see below).                                     |
| `agents/full-review.md` | Review subagent profile for plans and larger or higher-risk changes.                                                      |
| `agents/fast-review.md` | Review subagent profile for small, low-risk changes and plans.                                                            |
| `scripts/`              | Safety and helper scripts, run by Antigravity or by you.                                                                  |
| `agent-template/`       | Templates and a guide for onboarding a new repository.                                                                    |
| `projects/`             | Per-repository agent files (work logs, knowledge items) for off-repo projects. Git-ignored — stays on this machine.       |

## How it works

### 1. Rules that are always on

`rules/AGENTS.md` is loaded by the `agent-workflow` Antigravity plugin, so every session in every repo starts with the same core rules:

- **Evidence first** — a claim about code counts as verified only if the agent read the file or ran the command in the current session. Everything else is marked unsure.
- **Honest pushback** — the agent pushes back on flawed requests or wrong assumptions instead of agreeing.
- **Ask when unsure** — when facing a real choice, the agent stops and asks one direct question instead of guessing.
- **Independent review** — no task is marked done before a separate review subagent checks the change (except tiny docs-only edits that the agent re-checks itself).
- **Smart delegation** — broad, independent tasks (codebase surveys, scans, reviews, doc updates) go to subagents so the main agent stays focused.
- **Clear communication** — replies are short and plain, with the conclusion first.

### 2. Four ways to work

Tasks follow one of four modes based on size and risk:

- **Direct** — questions, or edits to docs and comments only. Fast path: quick search, answer or edit, local checks, review, and handoff.
- **Fast** — small, reversible code or config edits (up to 5 files and 150 changed lines, excluding tests, and not touching auth, secrets, permissions, data deletion/migrations, server/deploy behavior, or dependencies). No plan needed — just local checks, independent review, and commit approval.
- **Medium** — larger low-risk edits (up to 10 files and 400 changed lines, with the same exclusions). The agent writes a short plan for you to approve on the plan card, skips the separate plan-review subagent, and gets an independent code review at the end.
- **Planned** — all other code or config changes. The agent writes a full plan, an independent subagent reviews it (for complex plans), and you approve it on the plan card before implementation starts.

After approval, Medium and Planned tasks run local checks, an independent code review, and any manual tests you need to run on a server or device. You approve the final commit message before anything is committed or pushed. Your main-session model choice stays yours — subagent profiles only pick models for reviews and surveys.

### 3. Skills

Skills are short guides the agent loads on demand when your request matches:

| Skill                      | What it does                                                                                              |
| -------------------------- | --------------------------------------------------------------------------------------------------------- |
| `code-reviewer`            | Starts an independent review of code or config changes.                                                   |
| `code-verifier`            | Verifies a code or config change with tests.                                                              |
| `reviewer`                 | Starts an independent review of docs-only changes.                                                        |
| `save-progress`            | Saves current progress into the project's work log.                                                       |
| `finalize-task`            | Runs final checks on a finished task and marks its work-log entry done.                                   |
| `resume-task`              | Reads the work log to restore context for a previous task.                                                |
| `sync-kis` / `update-docs` | Keeps the project's knowledge base and owner docs in sync with the code.                                  |
| `scan-vulnerabilities`     | Scans for security vulnerabilities, exposed secrets, and attack paths.                                    |
| `scan-quality`             | Scans for bugs, error-handling gaps, reliability risks, and missing tests.                                |
| `scan-architecture`        | Scans the codebase structure for unnecessary complexity, duplication, and dead code.                      |
| `qa-cases`                 | Turns a plan's test material into a manual QA list for Jira.                                              |
| `decision-report`          | Uses a strong model to make a design decision once so a faster model can implement it later. Report only. |
| `explain-project`          | Gives a clear overview of a codebase.                                                                     |
| `onboard-project`          | Gives a guided tour of a codebase, one chapter per message.                                               |
| `project-features`         | Generates a user-visible feature list for a codebase.                                                     |
| `explain-agent`            | Explains this `agent-workflow` configuration.                                                             |
| `create-commit-msg`        | Proposes a concise commit message without staging or committing.                                          |
| `test-me`                  | Quizzes you on the project so you learn how it works.                                                     |

### 4. Scripts

Helper scripts in `scripts/`:

- `lint-rules.sh` — fails if `rules/AGENTS.md` or any markdown file grows past Antigravity's size limits.
- `archive-work-log.sh` — moves finished work-log entries into monthly archives.
- `git-safety-hook.sh` — blocks force-push and asks for confirmation before running `git reset`, `clean`, `checkout`, `restore`, or `stash`.
- `sync-antigravity-config.sh` — registers `~/agent-workflow` as an Antigravity plugin under `~/.gemini/config/plugins/agent-workflow`.
- `test-agent-workflow.sh` — runs automated checks for the scripts and validates the plugin with `agy plugin validate --strict`.

### 5. Per-project memory

Each repository stores its agent files in one of two places:

- **in-repo** — `docs/ki/` (knowledge items and conventions) and `docs/work-log.md`, committed with the code.
- **off-repo** — `~/agent-workflow/projects/<repo name>/`, kept on your machine only (never a git repo).

The work log is the session-to-session memory: goal, plan summary, evidence, verification status, and open items. New entries go at the top, and finished ones are archived monthly. `agent-template/SETUP.md` walks through onboarding a repo and includes a 6-step test to confirm everything works.

## The life of a task

A planned task:

```
request → plan artifact → plan review (subagent)
        → plan card → you approve
        → implement → local checks → code-reviewer (subagent)
        → your manual tests → commit (approved message) → push
        → after-push tests → finalize (work log + archive)
```

A Medium task uses the same flow, but with a shorter plan and no plan-review subagent.

A Fast task skips planning and the work log: `request → edit → local checks → change review → commit approval → push`.

On a Medium or Planned task, you approve twice — the plan and the commit message — plus any manual tests that require a phone, server, or deploy. On a Fast task, you only approve the commit.

Write "pre-approved" in a task prompt to skip the plan, commit, and finalize approval questions for that task. Reviews, local checks, and manual tests still run, and anything risky or unclear still stops to ask.

## Setup

Requires Antigravity (IDE or CLI), git, and bash. Developed on macOS; the scripts are written for bash 3.2 and BSD tools, so they also run on Linux.

```bash
# 1. Clone to ~/agent-workflow — the rules and skills reference this exact path
git clone https://github.com/markusjuhanio/agent-workflow.git ~/agent-workflow

# 2. Register ~/agent-workflow as an Antigravity plugin
~/agent-workflow/scripts/sync-antigravity-config.sh
```

Finally, onboard each repository: open it in Antigravity and ask "May agent files be added to the repo?" — the answer picks the in-repo or off-repo layout. Then follow [`agent-template/SETUP.md`](agent-template/SETUP.md): copy the templates, fill in the project facts, run `sync-kis`, and run the built-in 6-step test to confirm everything loads.

## Design principles

- **Evidence over confidence.** Unsure is stated plainly; nothing is guessed.
- **Independent review.** The agent that writes code never marks its own work reviewed — a separate subagent does (except tiny docs-only edits).
- **The owner keeps the decisions.** Plans, commit messages, server tests, and deploys need your approval.
- **Plain language.** Everything you read — chat, plans, reports — uses short, clear sentences.
- **Everything is files.** Rules and skills are markdown, helpers are bash. Auditable, diffable, and versioned — no hidden prompt magic.
