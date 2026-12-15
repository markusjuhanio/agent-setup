# Agent Workflow

Shared rules, skills, and safety hooks for [Antigravity](https://antigravity.google). Installed once as a plugin, used across all repositories without copying setup files into every project.

## Setup

Requires Antigravity (IDE or CLI), git, and bash (macOS or Linux).

```bash
git clone https://github.com/markusjuhanio/agent-workflow.git ~/agent-workflow
~/agent-workflow/scripts/sync-antigravity-config.sh
```

To onboard a repository, follow [`agent-template/SETUP.md`](agent-template/SETUP.md). Agent files live either in the repo (`docs/ki/` and `docs/work-log.md`) or locally in `projects/<repo>/` (git-ignored).

## Repository layout

| Path | Purpose |
| --- | --- |
| `plugin.json`, `hooks.json` | Antigravity plugin manifest and pre-command git safety hook. |
| `rules/AGENTS.md` | Always-on rules: evidence-only claims, plain language, and approval gates. |
| `workflow.md` | Core workflow for context loading, logging, reviews, and handoff. |
| `planned-mode.md` | Planning, complexity scoring, and plan-review rules. |
| `delegate.md`, `handoff.md` | Subagent delegation and end-of-task commit handoff rules. |
| `skills/` | 19 task-specific guides loaded on demand. |
| `agents/` | Subagent profiles (`full-review.md`, `fast-review.md`). |
| `scripts/` | Helper scripts for linting, archiving work logs, git safety, and plugin sync. |
| `agent-template/` | Templates and onboarding guide for new repositories. |
| `projects/` | Local per-repo memory for off-repo projects (git-ignored). |

## Task modes

- **Direct** — questions or docs/comment-only edits. Quick search, edit, check, review, handoff.
- **Fast** — small, reversible code/config edits (≤5 files, ≤150 lines, no auth/secrets/migrations/deploy/deps). No plan; local checks, review, and commit approval.
- **Medium** — larger low-risk edits (≤10 files, ≤400 lines, same exclusions). Short plan for approval, local checks, and independent code review.
- **Planned** — everything else. Full plan, subagent plan review (for complex plans), your approval, implementation, local checks, and independent code review.

Adding `pre-approved` to a prompt skips plan, commit, and finalize prompts for that task. Reviews, local checks, and manual tests still run.

## Key skills

- **Reviews & verification:** `code-reviewer`, `code-verifier`, `reviewer`
- **Work log & docs:** `save-progress`, `finalize-task`, `resume-task`, `sync-kis`, `update-docs`
- **Codebase scans:** `scan-vulnerabilities`, `scan-quality`, `scan-architecture`
- **Understanding & planning:** `explain-project`, `onboard-project`, `project-features`, `explain-agent`, `decision-report`, `qa-cases`, `test-me`
- **Git:** `create-commit-msg`

## Scripts

- `lint-rules.sh` — checks that `rules/AGENTS.md` and markdown files stay within Antigravity's size limits.
- `archive-work-log.sh` — moves finished work-log entries to monthly archives.
- `git-safety-hook.sh` — blocks force-push and asks before `git reset`, `clean`, `checkout`, `restore`, or `stash`.
- `sync-antigravity-config.sh` — registers `~/agent-workflow` as an Antigravity plugin.
