---
name: create-commit-msg
description: >-
  Inspect git changes and output only a concise commit message. Never stages or commits.
  Use when the user requests a commit message, e.g. "give commit msg", "anna commit msg",
  "suggest commit message", or asks what commit message to use.
---

# Create Commit Message

Paths: code repo = the cwd's git toplevel. Durable docs `$PROJ`: the repo has `docs/ki/conventions.md` → the repo root itself (its `docs/` is tracked); else `~/agent-setup/projects/<repo name>` (`<repo name>` = basename of `git rev-parse --show-toplevel`; may be its own git repo — then `git -C "$PROJ"` reaches it). Scratch `$SCRATCH`: in-repo mode → `<repo>/.agents/` (git-ignored); off-repo mode → `$PROJ/` — holds `plans/`, `reports/`, `.review-ok`. In in-repo mode `$PROJ` is the code repo: do not run its git commands as a second repo.

## Rules

- READ-ONLY: use only `git diff --staged`, `git diff`, `git status --short` and `git log --oneline -10`.
- ✗`git add`, `git commit`, `git reset`, `git stash`, `git restore` or any other command that changes the index, working tree or history. The owner stages and commits.

## Procedure

1. Inspect staged changes: `git diff --staged --name-status` and `git diff --staged`.
   If nothing is staged, use the unstaged changes instead (`git status --short`, `git diff`).
2. Match the repo's style from `git log --oneline -10` (short, imperative, lowercase, e.g. `add ...`, `fix ...`, `update ...`). No history yet: use `$PROJ/docs/ki/conventions.md` → Git (commit style).
   Subject: one short lowercase imperative line, one idea, 50–72 characters at most; no semicolons, `+` or comma-joined clauses. Two ideas → name the main one or propose two commits. No body, no trailers (`Co-Authored-By` etc.). No fluff or explanation.
3. Output ONLY the raw commit message line, one per proposed commit: no commentary, code blocks, backticks, headings or announcements before or after it.
