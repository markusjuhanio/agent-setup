---
name: create-commit-msg
description: >-
  Inspect git changes and output only a concise commit message; never stages or commits.
  Use when the user asks for a commit message, e.g. "give commit msg", "anna commit msg",
  "suggest commit message".
---

# Create Commit Message

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. In-repo `$PROJ` is the code repo — not a second git repo.

## Rules

- READ-ONLY: use only `git diff --staged`, `git diff`, `git status --short` and `git log --oneline -10`.
- ✗`git add`, `git commit`, `git reset`, `git stash`, `git restore` or any other command that changes the index, working tree or history. The owner stages and commits.

## Procedure

1. Inspect staged changes: `git diff --staged --name-status` and `git diff --staged`.
   If nothing is staged, use the unstaged changes instead (`git status --short`, `git diff`).
2. Match the repo's style from `git log --oneline -10` (short, imperative, lowercase, e.g. `add ...`, `fix ...`, `update ...`). No history yet: use `$PROJ/docs/ki/conventions.md` → Git (commit style).
   Subject: one short lowercase imperative line, one idea, 50–72 characters at most; no semicolons, `+` or comma-joined clauses. Two ideas → name the main one or propose two commits. No body, no trailers (`Co-Authored-By` etc.). No fluff or explanation.
3. Output ONLY the raw commit message line, one per proposed commit: no commentary, code blocks, backticks, headings or announcements before or after it.

## At commit time (the committing agent, after the owner approves)

- The committed message is exactly what this skill returned and the owner approved — nothing added: no body, no trailers, never "Generated with …" or "Co-Authored-By …" lines. A changed message → ask the owner again. One question per message.
- Before committing, compare the staged file set (`git diff --staged --name-only`) with the task's intended files; foreign staged files stop the commit and go to the owner.
