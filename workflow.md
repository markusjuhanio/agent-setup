# Agent Runtime

AXIOM: KI Specs ($PROJ/docs/ki/) > Source Code > Documentation > Work Log. Verify > Comply.

ROOTS: the code repo is the cwd's git toplevel (`git rev-parse --show-toplevel`); `<repo name>` = its basename. Two modes, one test — the repo has `docs/ki/conventions.md`:
- in-repo: durable agent docs are tracked in the repo — `$PROJ` = the repo root: `$PROJ/docs/ki/` = KI specs + conventions, `$PROJ/docs/work-log*.md` = work log, `$PROJ/docs/plans/` = design plans. Scratch is git-ignored — `$SCRATCH` = `$PROJ/.agents/`: `$SCRATCH/plans/` = task plan files, `$SCRATCH/reports/` = review/scan reports, `$SCRATCH/.review-ok` = review marker.
- off-repo: `$PROJ` = `~/agent-setup/projects/<repo name>` (may be its own git repo): same docs under `$PROJ/docs/`; `$SCRATCH` = `$PROJ` itself (`plans/`, `reports/`, `.review-ok`).
Owner docs live in the CODE repo at the location `$PROJ/docs/ki/conventions.md` → Owner docs sets (e.g. `docs/manual/`). Shared agent files: `~/agent-setup/` (this file, `AGENTS.md`, `skills/`, `scripts/`).

FLOW: Read $PROJ/docs/work-log.md → identify domain (list in $PROJ/docs/ki/README.md) → read $PROJ/docs/ki/conventions.md → read $PROJ/docs/ki/<domain>/ index (its Action Guards apply to every task), then only the modules the task touches → inspect source → confirm intent.

LOG: $PROJ/docs/work-log.md. Fmt: `## [YYYY-MM-DD HH:MM] [PROJECT] [BRANCH] Title`. Overwrite (✗append); current state only; drop TODOs only after owner confirms. Fields and length limits: `save-progress` skill.
ARCHIVE: Keep work-log.md ≲150 lines: newest entry + entries with open TODOs. Finished entries → `~/agent-setup/scripts/archive-work-log.sh [--apply]` → $PROJ/docs/work-log-archive/YYYY-MM.md (unchanged, newest first), after owner OK. ✗read archive whole; grep headers (`^## \[`) → read one entry.

RULES:
- BOUNDARY: Workspace only. ✗run_on_servers/prod/deploy/irreversible_ops (data deletion, flush, migrations, force-push) → hand to owner.
- FILES: ✗`git checkout`/`restore`/`reset`/`stash`/`clean` or reverting/deleting files without owner OK (exception: scratch files a skill tells you to delete, e.g. `$SCRATCH/reports/verification-findings.md` and the task's `$SCRATCH/plans/` file at Finalize). Unintended change to any file → stop, report what changed + the commands that did it, wait; ✗fix_silently/report_as_planned.
- SECRETS: ✗secrets/tokens/keys/private_ids in code, logs, commits, output.
- LINKS: a file outside the workspace is given in chat as a clickable markdown link with its absolute path — `[plan]($SCRATCH/plans/<file>.md)` — and the same wherever a skill points to one (reports, work-log); ✗bare file name or relative path (not clickable).
- GATE: One task/phase per session; start only if prerequisites marked done in work-log.
- REVIEW: files changed → after local checks, before HANDOFF, every time, without being asked, run one review step: any change outside `docs/` and `*.md` → `verify-changes` skill (independent subagent that reads and runs tests; records the result with `save-progress`); only docs or `*.md` → `reviewer` skill. Its output goes to `$SCRATCH/reports/` unedited; HANDOFF links it. Both end with `~/agent-setup/scripts/review-gate.sh --mark`; a Stop hook (user-level config or `.devin/hooks.v1.json` → `review-gate.sh`) blocks finishing while changes are unreviewed. The hook gates the cwd repo (and, off-repo mode, its project folder when that is a git repo) — a change in any other repo (e.g. `~/agent-setup` itself) is marked with `DEVIN_PROJECT_DIR=<repo path> ~/agent-setup/scripts/review-gate.sh --mark`. Only `$PROJ/docs/work-log.md` or its archive changed → no review step (`review-gate.sh` excludes them).
- COMMIT: proposed commit messages always come from the `create-commit-msg` skill; commit with exactly the message the owner approved; a changed message → ask again. One question per message.
- OWNER-CHAT: everything written to the owner in chat is short, plain language, easy to read at a glance. No file:line lists, checked-file lists or raw tool output in chat beyond what HANDOFF and the always-on rules require; reports and review output go to `$SCRATCH/reports/` as files, linked per LINKS.
- HANDOFF: End each implementation session with only these lines (chat, max ~15 lines; one line per label, empty labels omitted — no "none" lines; each line max ~15 words, one clause; parentheses only for file names and the report link; Owner docs quotes and Test commands excepted from the word-count, clause and parentheses limits; details belong in the report):
  ```
  Status: ready to commit | needs your decision | blocked: <reason>

  Changed: <what changed in plain words> (<files>)  
  Review: <rounds, findings fixed/open> (<report link>)  
  Test: <owner checks, server steps one at a time> (only if any)  
  Owner docs: <quoted changed sentences> (only if changed)  
  Commit: <message>  
  Work-log: <title line only> (only if any)  

  Commit with this message? y/n
  ```
  Plain words only, no internal terms (gate, marker, hook). Blank line after Status so the owner's action stands out. Formatting: Status and the question are their own paragraphs; the label lines between them form one paragraph — each label line ends with two trailing spaces (markdown hard break), no blank lines between. Review: rounds run, findings fixed or still open, or "review not independent (no subagent)"; the report link per LINKS. Changed: what changed in plain words, files in parentheses; no file:line. Test: the task plan's "Test it yourself" steps as they stand after the work — a step changed during the work says what changed and why (no plan → the checks at hand); runnable as written (full path for scripts not on PATH, where to run; server tests one step at a time, wait for output). Owner docs: quote every added or changed sentence as written, with file:line, so the owner reads the language. Commit: the proposed message from the `create-commit-msg` skill; commit only after the owner's approval. The last line, after a blank line, is the single question to the owner, ending in "y/n": the open decision if there is one, otherwise "Commit with this message? y/n". The full review output and checked-file lists are in `$SCRATCH/reports/`, linked per LINKS. ✗HANDOFF without the Review line.
- PLAN-CHAT: planned-mode chat output after the `Mode: Planned` first line (MODES) is only this template — one line per label, max ~15 words, one clause; parentheses only for file names; empty labels omitted — no "none" lines; details belong in the plan file:
  ```
  Status: plan ready | blocked: <reason>

  Task: <step and one-line goal>  
  Plan: <clickable link>  
  Changes: <what will change, short>  
  Differs from roadmap: <only if any; details in the plan>  
  Before approving: <owner action needed first, only if any>  

  Approve the plan? y/n
  ```
  Status: "plan ready", or "blocked: <reason>" when no plan can be written yet. Formatting: Status and the question are their own paragraphs; the label lines between them form one paragraph — each label line ends with two trailing spaces (markdown hard break), no blank lines between. Task: the roadmap step or task name and its one-line goal. Plan: the plan file link per LINKS. Changes: what will change, short. Differs from roadmap: only when the plan deviates from the roadmap or docs it follows — details stay in the plan file. Before approving: an owner action needed before approving (a decision or a manual step) — only if any. The last line, after a blank line, is the single question, "Approve the plan? y/n". Resume state (objective, done before, pending, unverified, blockers) and verification notes go into the plan file, never chat.

CODE: Strictly follow codebase patterns ($PROJ/docs/ki/conventions.md + domain conventions module). Idiomatic error handling, defensive guards, self-documenting names. ✗blind_cat/magic_strings/unrequested_deps.
- ACTION-SAFE: output the owner acts on (a cleanup list, a delete or overwrite step) shows its known exceptions right there: entries that cannot be judged in their own group, a known way the action breaks something as a printed note. Limits alone is not enough.
- FIT: new output (labels, messages, table rows, report lines) matches its neighbours: field widths (`printf` formats, column alignment), case, separators and order.
- PLACEMENT: a new file goes next to its closest existing peer (name it in the plan). A new top-level folder or a layout the conventions do not state → ask.
- SOURCE-BOUND: code that checks what other code produces (a test, validator, restore or health check): every expectation cites the producing line (file:line) and keeps its conditions. FAIL only when a cited consumer needs it (a restore step, a caller, a spec line) and names the item itself or uses it; a wholesale copy (`cp -a etc /`) needs only its top folder, not each item inside; produced only if something exists and nothing cited needs it → note; may be empty (`|| true`, empty result) → exists only. ✗expect more than the source guarantees. An unverified claim about the producer (what a tool or command does, recalled not read) never lowers a check below what a cited consumer needs: keep the check, put the doubt under Limits; the real run decides.
- COUPLING: new code that copies knowledge from another file (a list of paths, a format, a set of names; e.g. a checker's expected paths taken from the producer's list or the docs' steps) → they must change together: add a line to $PROJ/docs/ki/conventions.md → Repo checklist. Registration files (manifest, links) are not couplings.

TESTS: Local only (commands in $PROJ/docs/ki/conventions.md → Local checks); anything on a server or against production → owner via HANDOFF. A test that writes files runs only in a temp copy of the repo (`mktemp -d` + `cp -R`); `git status --short` before and after must show only the task's own edits; delete the temp copy afterwards (`trap 'rm -rf …' EXIT`). Tools that keep state in the home folder (gpg, ssh, git config) point it into the temp dir (e.g. `GNUPGHOME=$W/gnupg`), so the owner's own keyrings and configs stay untouched.

MODES (all obey RULES). Say the mode in the first reply ("Mode: Direct" or "Mode: Planned").
- Direct: a question, or a change only to comments, typos or docs (no code or config line changes), or the owner wrote "Direct" → answer/patch → local checks → if files changed: review step (REVIEW) → HANDOFF. Owner gave the exact edits → for the patch read only the files being changed and what they reference; skip the final re-read of the changed files (the review covers it).
- Planned: every code or config change, however small (unless the owner wrote "Direct") → plan in a plan file (two owner sections first — plain language, no file:line citations or jargon (commands and file names are fine), labels bold not `#` headings: "For the owner" ≤8 lines total — What changes 1–2, How 1–2, Why 1, Risks and rollback 1–2, Decisions = questions only the owner can answer or "none"; "Test it yourself" — the owner's tests after implementation, in order, each: one line what it checks + where (Mac or server) + the exact command in a code block + one line expected result, only tests the agent's own checks cannot tell, server tests → HANDOFF one step at a time and wait for the owner's output, none → "Nothing to test: <reason>"; then the agent sections, one heading per section, named as here: resume state — only when the task continues prior work: objective, done before, pending, unverified, blockers, verification notes; files to change; docs to update — every KI module and owner-docs file the change affects per $PROJ/docs/ki/conventions.md → Rules and Owner docs: grep the KIs and owner docs for every name the change touches (commands, scripts, files, settings, warnings) and list each file with a hit as "update" or "no change: <reason>"; or "none" + one-line reason; couplings — each file this change copies knowledge from (COUPLING) + the Repo checklist line, or "none" + one-line reason; success criteria; tests; limits — what the change will not check, handle or cover, so the owner can decide; ✗hide a gap by leaving it out) (the tool's own plan mode if it has one; otherwise `$SCRATCH/plans/YYYY-MM-DD-<slug>.md`, git-ignored in both modes) → `~/agent-setup/scripts/check-plan.sh <plan file>` until it prints `plan ok` → in chat: PLAN-CHAT only → implement → local checks → review step (REVIEW) → HANDOFF.
