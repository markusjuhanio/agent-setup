# Mistakes

Log of verified agent mistakes, newest last. Each entry: date, repo, why it happened, how it was caught, where (file or rule involved), and one generic short fix.

<!-- entry format:
## [YYYY-MM-DD] <repo name>
- Why: ...
- How caught: ...
- Where: ...
- Fix: ...

Procedure (~/agent-setup/global-rules.md MISTAKE-REPORT): the agent appends one entry itself (why, how caught, where, one generic short fix) — no subagent, no per-entry commit; entries are committed along with later agent-setup work.
-->

## [2026-11-22] nxd
- Why: tests+docs todo items were tagged self: up front, then the agent delegated them to background workers mid-implementation without retagging — the list showed self: while subagents did the work.
- How caught: owner saw the mismatch between the todo tags and the agent's "delegating the two describable chunks" message.
- Where: DELEGATE tag semantics (~/agent-setup/global-rules.md); delegate-spawn-gate.sh only enforces delegate:→spawn, not self:→spawn.
- Fix: a chunk a subagent owns is delegate: — retag self:→delegate: in the same todo_write that spawns it; self: means the main agent does it.

## [2026-11-22] nxd
- Why: During remote debugging of a DoT-over-fallback stall, the agent proposed and had the owner test a chain of single-hypothesis guesses (missing EDNS, missing AD flag, query ID 0x0000) instead of comparing captured wire bytes first. Each guess was disproven by the owner's test output, wasting several owner run-paste cycles.
- How caught: A tcpdump -XX hex capture of both the failing and the working query, obtained only after the guesses failed, showed the difference directly.
- Where: nxd repo, roadmap 4c fallback-resolver owner verification (probes / dnsdist / DNS4EU diagnosis).
- Fix: When debugging a protocol behavior difference, capture and byte-diff the failing vs working wire exchange first; formulate hypotheses only from observed diffs, and test the minimal set of variables they leave open.

## [2026-11-22] agent-setup
- Why: the agent explained that verify-changes re-verifying the whole working diff each review round was a deliberate design choice, without checking git history or noticing that the reviewer and plan-review skills already had a delta-round mechanism — it treated an absent feature as intended behavior.
- How caught: owner correction — later rounds should verify only the delta (edits since the previous round plus its findings), not the whole diff again.
- Where: ~/agent-setup/skills/verify-changes/SKILL.md (missing delta mechanism vs skills/reviewer/SKILL.md and planned-mode.md PLAN-REVIEW).
- Fix: before calling observed behavior "deliberate" or "by design", check git log and the sibling implementations for the same feature.

## [2026-11-22] nxd
- Why: when converting a scan report's decisions into roadmap task lines, the agent added tasks for D1/D2/D4 but forgot D3 and D5, which were also decided.
- How caught: owner asked "why no tasks for D3 and D5?".
- Where: nxd repo, docs/plans/roadmap.md 4d block.
- Fix: when recording a set of decisions as work-order items, write the complete set first (one line per decision), then mark the pending ones — do not add tasks ad hoc per decision.

## [2026-11-23] nxd
- Why: while rewriting commands/checks/debug-log.ts, the agent pasted a literal ESC (0x1b) control byte into `const ESC = '<ESC>['` instead of the escape sequence `const ESC = '\u001b';` the original code used.
- How caught: the agent re-read its own write output seconds later; fixed with a perl one-liner before any check ran.
- Where: nxd repo, commands/checks/debug-log.ts during roadmap-4d-P1.
- Fix: when moving code containing escape/control characters, write them as escape sequences (\u001b) and re-read the written lines to confirm no raw control bytes landed.

## [2026-11-23] nxd
- Why: while deleting `bin.free`/`bin.grep` from `core/runtime/bin.ts`, the plan's docs list missed the `bin` row in `docs/ki/core/01-shared-core.md:79`, which still documented `grep` and `free` as live members — the KI grep covered some names but not the member-table rows.
- How caught: verify-changes subagent review, round 1 (low); fixed by appending a removal note to the row before commit.
- Where: nxd repo, docs/ki/core/01-shared-core.md `bin` row, task 4d-P5 (commit 224affe).
- Fix: when deleting an exported symbol, grep the KI docs for its name too, not just code — member tables need the same removal note.

## [2026-11-23] nxd
- Why: running `git add <specific files>` then `git commit` committed a file belonging to a different in-flight task — `git add` does not clear the index, and a rename belonging to another task was already staged (status showed "RM"), so the commit included it.
- How caught: the commit output listed an extra file ("4 files changed", including the rename) that was not part of the intended change.
- Where: nxd repo, finalize commit 735aedc; parallel P6 work had staged `server/unbound/pi-hole.conf → resolver.conf`.
- Fix: before committing, run `git diff --staged --name-only` and check the staged set contains only the intended files; if foreign files are staged, unstage them or commit with `git commit <files>` only.

## [2026-11-23] agent-setup
- Why: the main agent answered a technical comparison with jargon ("wall-clock lever", "serial merge path", "unbounded context cost") despite the LANGUAGE rule requiring plain English.
- How caught: owner pushback — "why did u not answer in plain english?".
- Where: chat answers in this CLI session, especially technical explanations.
- Fix: re-scan the draft for jargon terms before sending and swap each for a common word.

## [2026-11-23] nxd
- Why: a scout claimed a missing store "degrades to empty `· 0` sections" and a stale code comment (commands/users/show-domains.ts:27-29) said the same; the agent "verified" it only by reading the show() output path and the comment, never tracing the entry point — requireStoreUser throws `not-found` before show() runs, so the degraded path is unreachable. The previously correct KI line was replaced with a wrong one.
- How caught: independent docs review (.agents/reports/review-ki-sync.md), round 1; the line was reverted to accurate not-found phrasing.
- Where: nxd repo, docs/ki/server/05-monitoring-and-cli.md `show-domains` row.
- Fix: when a scout or code comment claims behavior for a condition, trace from the command/function entry point to the claimed output — check the guards that run first — before writing it into a KI.

## [2026-11-23] nxd
- Why: a stale path `~/agent-setup/AGENTS.md` was renamed to `~/agent-setup/global-rules.md` in a line listing files that contain `~/agent-setup/scripts/*.sh` path copies — but the agent never grepped global-rules.md for `scripts/`; it holds zero such references, so the corrected line still coupled the wrong file.
- How caught: independent docs review (.agents/reports/review-ki-sync.md), round 1; global-rules.md was dropped from that bullet.
- Where: nxd repo, docs/ki/conventions.md Repo-checklist coupling line.
- Fix: when replacing a name in a "these files are coupled" list, grep the replacement file for the coupled content first — the fix for a stale entry is only right if the new entry actually carries it.

## [2026-11-23] agent-setup
- Why: rewrote scripts/delegate-spawn-gate.sh to store `spawns` as a list of records, but the per-session state files still held the old integer count — every hook event crashed with a TypeError (exit 1) the moment the new hook config was synced mid-session.
- How caught: the owner saw repeated "Hook failed: delegate-spawn-gate.sh" messages in the session UI.
- Where: ~/agent-setup/scripts/delegate-spawn-gate.sh, load().
- Fix: when a persisted state or file format changes, migrate or ignore the old shape on load — never assume on-disk data matches the new code's schema.

## [2026-11-23] agent-setup
- Why: the agent declared a delegate-gate hook block "normal, nothing to fix" from transcript inference alone, while the session's gate state file (/var/folders/.../devin-delegate-spawn-*.json) held the real answer — it showed two defects (a spawn title that missed the word-set match by one filler word, and a foreign-list swallow of the parent's corrective todo_write).
- How caught: owner pushed back ("not anything to fix? rlly?"), forcing a check of the state file and a simulation of the gate logic.
- Where: this session — review of a delegate-spawn-gate.sh stop block in ~/agent-setup.
- Fix: before calling observed behavior normal or bug-free, inspect the mechanism's persisted state (state files, logs) — do not reason from the visible transcript alone.

## [2026-11-24] nxd
- Why: in `tests/helpers.ts` the `import type { SpawnOptions }` line was merged with a new value import into `import { spawnSync, type SpawnOptions }` — the repo's perfectionist rules want `import type` statements in their own group before value-builtin imports.
- How caught: `npm run check` (eslint, two errors) mid-task; fixed by keeping the type import separate and adding `import { spawnSync }` in the value group.
- Where: nxd repo, `tests/helpers.ts` import block, task 4e S2.
- Fix: never merge type and value specifiers in one import statement in this codebase — keep `import type` in the type-import group and add value imports in the value group.

## [2026-11-24] agent-setup
- Why: the spawn-block message I added to delegate-spawn-gate.sh told agents a parallel-chunk title may be "the item text plus a suffix", but items conventionally carry a "(scout)"/"(worker)" marker — the marker word is part of the item's word set, so a title that dropped it still failed the superset match. Observed live: the nxd S3 session followed the hint exactly ("item text (part 1: items 1-8)") and was blocked twice.
- How caught: the session's tool_call_state rows showed all four rejected run_subagent titles and their reasons.
- Where: ~/agent-setup/scripts/delegate-spawn-gate.sh, FILLER set + block message.
- Fix: profile names (scout, worker) are now FILLER words so parenthetical profile markers do not count in matching; when teaching a matching rule in a message, account for tokens the item text may carry that are not content words.

## [2026-11-24] nxd
- Why: I gave the owner a copy-paste server command `echo 'CADDY_EMAIL=...' | sudo tee -a /etc/caddy/ovh.env && grep CADDY_EMAIL /etc/caddy/ovh.env` — the `tee` had sudo but the verification `grep` did not, so it failed with Permission denied on a root-600 file.
- How caught: the owner pasted the output showing `grep: /etc/caddy/ovh.env: Permission denied`.
- Where: nxd repo, roadmap 4e S4 owner test step 1 on mini.
- Fix: before writing copy-paste commands that read files, check the file's permissions — reads of root-only files need sudo too, not just the write.

## [2026-11-24] nxd
- Why: the S4 change added `email {env.CADDY_EMAIL}` to the Caddyfile, but the manifest applies the Caddyfile with `reload:caddy` — the running daemon expands `{env.*}` placeholders against the environment it started with, so the new variable was empty and the reload failed.
- How caught: the owner's `deploy` on mini failed with `evaluated placeholder {env.CADDY_EMAIL} is empty`; fixed by a one-time `systemctl restart caddy.service`.
- Where: nxd repo, `server/caddy/Caddyfile` + `server/manifest:9` (`reload:caddy`), roadmap 4e S4.
- Fix: a config change that introduces a NEW `{env.X}` reference needs a service restart, not a reload — check the manifest post-action type when a change adds an env placeholder.

## [2026-11-24] nxd
- Why: during a quiz I told the owner a `git pull` is needed on the server before running `deploy` — I based this on an old work-log entry showing the owner once ran `git pull` + `sudo deploy`, not on what `deploy` actually does.
- How caught: the owner said "ei tarvitse git pull"; I verified `server/deploy.ts` lines 394-408 in repo /Users/markus/nxd — `deploy` itself runs `git fetch`, `checkout main` and `merge --ff-only origin/main`, so no separate pull is needed.
- Where: nxd repo, deploy flow.
- Fix: verify a tool's actual behavior against its code, not against remembered work-log history — work-log entries show what was done once, not what is required.

## [2026-11-24] nxd
- Why: while removing wrongly added expectation lines in a test file, I used a placeholder replacement string (`dummy-no-op`) instead of an empty string and corrupted three object closings.
- How caught: immediate file inspection showed `dummy-no-op` in the test.
- Where: manual edit during a task implementation.
- Fix: never use placeholder text as a replacement; re-read the edited hunk before continuing.

## [2026-11-24] nxd
- Why: I started a change review subagent before writing the required owner-facing `Change review #N running.` status line.
- How caught: self-spotted while re-reading workflow.md during handoff preparation.
- Where: set-threats implementation in /Users/markus/nxd.
- Fix: before every review spawn, send the required status line first, then spawn.

## [2026-11-24] agent-setup
- Why: a `delegate:` todo item ("update 3 KI docs + 3 manual docs (Finnish) per plan") got a background subagent spawned with a non-matching title ("Update docs for inspect whitelist split"); the near-match check at spawn needs more than half the title's words shared with the item — only 2 of 6 matched — so the spawn passed as untracked work and marking the item completed was blocked until it was retagged `self:`.
- How caught: todo_write PreToolUse hook blocked with the item named; root cause found by reading ~/agent-setup/scripts/delegate-spawn-gate.sh (ws()/spawn_matches() word-set logic).
- Where: Devin session hooks — delegate-spawn-gate.sh (PreToolUse run_subagent near-match threshold vs PostToolUse spawn recording).
- Fix: when tagging a chunk `delegate:`, copy the item's own words into the run_subagent title verbatim (item text plus an optional part/batch suffix) so the gate's word-set match passes.

## [2026-11-25] agent-setup
- Why: a `delegate:` todo item "worker implements the continue-gate plan" could not be marked completed — the spawn gate found the recorded spawn (title "continue-gate plan implementation") did not match the item, so todo_write was blocked and the item had to be retagged `self:`.
- How caught: PreToolUse todo_write block from delegate-spawn-gate.sh naming the item and "none free"; the gate's stemmer folds "implements" to "implemente" but leaves "implementation" whole, so the two word sets never matched.
- Where: ~/agent-setup/scripts/delegate-spawn-gate.sh matching vs the parent's spawn title choice (continue-gate task, 2026-11-25).
- Fix: when naming a run_subagent title for a delegate: item, copy the item's own key words verbatim — do not swap in a different form of the same word ("implementation" for "implements" fails the match).

## [2026-11-26] nxd
- Why: I recommended SWE-2 Flash for the main, review, and worker roles with too much confidence. The work-log shows medium-high complexity, multi-file production DNS work, and I had not tested Flash on this repo's tasks.
- How caught: owner pushback — "are you sure about the Flash usage?".
- Where: model recommendation discussion in this session.
- Fix: when recommending models for a repo, separate measured facts from inference; match model strength to the logged task complexity and present fast-but-weaker choices as a trial, not as a sure default.

## [2026-11-26] nxd
- Why: the review diff file was written by hand-copying `git diff` output into the write tool instead of redirecting the command output — one context line came out wrong (`perehdytä` typed as `perehdätä`).
- How caught: the change-review subagent flagged the diff file's context line as not matching the real file (listed under Unverified).
- Where: scratch report `$SCRATCH/reports/review-prev.diff` (reviewer skill procedure step 1).
- Fix: generate report/diff files by redirecting command output (`git diff -U5 > file`), never by retyping output into a file.

## [2026-11-26] agent-setup
- Why: I said the owner's proposed model setup was only "mostly" present even though all five roles he listed already matched; I mixed in the separate fallback setting without saying so.
- How caught: owner asked why I said "mostly".
- Where: model recommendation discussion in this session.
- Fix: when comparing a proposed setup with current config, answer the listed items exactly first; mention any extra setting separately and name it.
