---
name: sync-kis
description: >-
  Audit codebase and synchronize Knowledge Items ($PROJ/docs/ki/) specs, domain indexes,
  and architecture references. Use when the owner runs `/sync-kis` or asks for a KI audit,
  when a work-order item (or a split series of tasks) is finished, or to create KIs for a new
  domain. Not after a single task: a task updates the KI modules its plan lists.
---

# Knowledge Items Sync (`/sync-kis`)

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. In-repo `$PROJ` is the code repo — not a second git repo. KIs: `$PROJ/docs/ki/`; work log: `$PROJ/docs/work-log*.md`; workflow: `~/agent-setup/workflow.md`. Off-repo mode: KIs and the work log live in `$PROJ`, which is never a git repo — no git commands on them; code-repo git commands run in the cwd. In-repo mode they are tracked in the code repo — plain git commands cover both.

Audits the codebase and synchronizes domain specifications in `$PROJ/docs/ki/` according to the core axiom: `KI Specs ($PROJ/docs/ki/) > Source Code > Documentation > Work Log`.

## Execution Workflow

### 0. Early Exit

A completed sync writes `$SCRATCH/sync-kis-state` (`head:` = the code-repo commit the audit ran against, `ki_hash:` = hash over `$PROJ/docs/ki/`). Before step 1, when the file exists:

1. `git status --short` is empty, the recomputed `ki_hash` equals the recorded one, and every path in `git diff --name-only <head> HEAD` (code repo) is under `docs/ki/` or starts with `docs/work-log` → report "no changes since audited `<head>`", write the work-log entry per the Work Log Update rules in step 4, and stop. No audit runs.
2. Any check fails or the file is missing → run the full audit; step 4 rewrites the state file.

`ki_hash` covers paths + contents of every file under `$PROJ/docs/ki/` — e.g. `find "$PROJ/docs/ki" -type f | sort | xargs shasum | shasum`. Any stable hash works; step 4 uses the same command.

The allowance covers only the paths the sync itself commits — `docs/ki/` edits and `docs/work-log*` entries — so HEAD may sit a few such commits past `head`; any other changed path forces a full audit.

### 1. Discovery & Scope Detection

1. Inspect root directories to identify domain scopes:
   - Domains and their status (Active, Planned) are listed in `$PROJ/docs/ki/README.md` and `$PROJ/docs/ki/conventions.md` → Project (code folder -> KI folder)
   - RULE: the KI tree mirrors the code tree; each code domain gets its own KI folder `$PROJ/docs/ki/<domain>/` with the same structure (README index + numbered modules)
2. Read Work Log & History (`$PROJ/docs/work-log.md`):
   - Parse the complete content of `$PROJ/docs/work-log.md` (all entries, objectives, implementation plans, and TODOs).
   - Finished entries are in `$PROJ/docs/work-log-archive/`; do not read them whole. If the git history points to an archived task, list headers (`grep -n '^## \[' "$PROJ"/docs/work-log-archive/*.md`) and read only that entry.
   - In-repo mode only: inspect git log history and diffs for the work log (`git log -p -n 5 docs/work-log.md`) to capture recently completed milestones and changes across commits. Off-repo the work log is not versioned — there is no history to read.
   - Infer intentional architecture modifications, upcoming components, or operational changes recorded across work-log history.
   - RULE: the work log explains intent; it is not a source of facts. A KI states only what the code does now (file:line read this session). Planned work appears only as `Planned` in the domain index, never as current behavior.
3. Scope = everything:
   - The audit validates every statement in every Active domain's KIs against the current code — there is no diff or "last sync" cutoff. `git log`, `git diff` and `git log -p -- <file>` serve only rule 5 (intent on a mismatch) and step 2's work-log read.
   - Run `git status --short` in the code repo: the audit covers committed state; report uncommitted changes as Unverified.
   - For newly introduced domain folders lacking a corresponding `$PROJ/docs/ki/<domain>/`, flag for new domain initialization.
4. Per-domain scan:
   - If the tool supports subagents and 2+ domains are Active, start one read-only exploration subagent (`research` or `scout`) per domain, in parallel. Give each: the domain's KI folder, the `related_files` from its KI frontmatter, and the domain's code folders per `$PROJ/docs/ki/conventions.md` → Project. Ask it to return, per KI module: each KI statement the code contradicts (quote the KI line + current file:line) and each code behavior with no KI statement.
   - Subagent results are leads, not facts: read every cited line yourself before editing a KI.
   - One domain, or no subagent support: do the scan directly.

### 2. Format & Token Optimization Rules

All KI markdown documents must strictly obey the following formatting standards:

1. **YAML Frontmatter**:
   ```yaml
   ---
   id: KI-<DOMAIN>-<NUMBER or INDEX>
   domain: <domain>
   category: <architecture|data-model|security|operations|monitoring|conventions|overview>
   tags: [<tag1>, <tag2>]
   related_files:
     - <relative/path/to/source>
   invariants: # when applicable
     key: value
   ---
   ```
2. **Dense & Token-Efficient Structure**:
   - Use compact Markdown tables for mappings, matrix specs, port allocations, and schemas.
   - Use linear pipelines (`A ---> B ---> C`) instead of multi-line boxy ASCII art.
   - Use explicit constraint directives:
     - `RULE:`
     - `LIMIT:`
     - `INVARIANT:`
   - Omit narrative filler, conversational prose, and redundant explanatory text.
3. **Edits**: change only lines the code contradicts; do not rewrite modules that are still correct. Before adding a statement, grep `$PROJ/docs/ki/` for it and extend the existing line instead of adding a duplicate.
4. **Secrets**: never write secrets or private data (`$PROJ/docs/ki/conventions.md` → Secrets); use invented examples.
5. **Mismatch is not always drift**: when the code contradicts a KI line, find the commit that changed the code (`git log -p -- <file>`). Intentional change (commit subject or work log says so) → update the KI. No sign of intent, or the code breaks a `RULE:` / `INVARIANT:` / `LIMIT:` → do not edit the KI; report it as a possible bug (KI line + file:line) and wait for the owner. KIs outrank code, so a wrong KI edit turns a bug into the spec.
6. **External software** (servers, frameworks and libraries the project runs on): write its behavior, order of operations or defaults only from the repo's config/source or its official docs read this session, never from memory. Use the names and terms of the installed versions.

### 3. Module Breakdown per Domain

Every domain folder (`$PROJ/docs/ki/<domain>/`) must contain:

- `README.md`:
  - Domain metadata (`KI-<DOMAIN>-INDEX`).
  - High-level overview and topology.
  - Component interconnect matrix.
  - Knowledge Module Registry table linking each module file.
  - Action Guards: every `RULE:` / `✗` in the modules that forbids or limits a command or action, one line each naming the module. Agents read the index on every task but only the modules a task touches, so a guard missing here is missed.
- Domain Modules (only the ones that apply; keep the numbering, fit the file name to the domain):
  - `01-architecture-and-flow.md`: Runtime environment, components and services, request or data lifecycles.
  - `02-data-model.md`: Entity schemas, invariants, validation rules, state persistence.
  - `03-security.md`: Trust boundaries, authentication and authorization, secrets handling, network exposure and hardening.
  - `04-operations-and-deploy.md`: Build and deployment pipeline, configuration, rollbacks, backups, recovery.
  - `05-monitoring-and-troubleshooting.md`: Observability, diagnostics, known failure modes, CLI and tool reference.
  - `06-conventions.md`: Code conventions of this domain (extends `$PROJ/docs/ki/conventions.md`).

### 4. Master Index & Work Log Maintenance

1. **Master Index Sync**:
   - Check `$PROJ/docs/ki/README.md`.
   - If a new domain is introduced or status changes (e.g., Planned -> Active), update the domain directory link and summary.
2. **Work Log Update**:
   - Update `$PROJ/docs/work-log.md` to the current state format per `~/agent-setup/workflow.md` by following the save-progress skill (new entry at the top, archive step 6). Never delete entries or open `[ ]` items.
   - Always log the sync, also when the result is "no drift". Write the audited head commit in the entry (e.g. "audited `bf1b200`") — every sync validates everything, so no base commit is recorded.
   - With no KI changes, use the `finalize-task` one-commit finish.
3. **Sync State**:
   - After all KI edits, write `$SCRATCH/sync-kis-state`: `head:` = the code-repo HEAD the audit ran against, `ki_hash:` = the step-0 hash recomputed now. This file enables the step-0 early exit.

### 5. Check & Report

1. Re-read every changed KI line next to the code line it describes; the KI diff (in-repo: `git diff -- docs/ki/`; off-repo: re-read the changed files — `$PROJ` is not versioned) contains only intended changes; no secrets (grep the diff for long hex strings).
2. Report, without pasting the KIs: one line per changed KI statement with its source (`file:line`), possible bugs from rule 5, and Unverified items with how the owner can check them. "No drift" is a valid result.
3. Propose a commit message and wait for the owner (`$PROJ/docs/ki/conventions.md` → Git).
