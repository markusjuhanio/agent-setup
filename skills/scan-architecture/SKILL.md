---
name: scan-architecture
description: >-
  Read-only macro-level scan of the whole codebase for structural health:
  unnecessary abstractions and AI-generated bloat, cross-module duplication and
  inconsistency, fragmented definitions/config, non-linear "boring code"
  violations, band-aid workarounds, and risky dead or over-engineered code.
---

# Scan Architecture

Paths: per `~/agent-workflow/workflow.md` ROOTS (`$PROJ`, `$SCRATCH`, KIs, work log, reports, owner docs).

## Ground rules (read first)

- **Lens**: "Looking at the whole codebase, is the structure direct, linear, explicit, and free of AI-generated bloat or layered workarounds?"
- **Zoom-out first**: read across modules and domains before judging individual files. The highest-value findings are cross-file patterns (drifting duplicates, inconsistent solutions for the same concern, layered wrappers, tangled boundaries) that single-file reviews miss.
- **Read-only**: never change files, never run commands on the server. If a finding needs server state, write the exact command for the owner under Evidence ("Not confirmed").
- **KI-first**: read `$PROJ/docs/ki/README.md`, `$PROJ/docs/ki/conventions.md`, and the relevant domain modules (`$PROJ/docs/ki/<domain>/README.md` and area modules) before flagging anything; separations or workarounds the KIs describe as intentional (such as privilege or isolation boundaries) are not findings unless you show concrete harm.
- **Noise filter (strict)**: report only concrete structural or maintenance hazards with real cost in this setup — drift risk, violations of the structural "boring code" rules (`~/agent-workflow/rules/AGENTS.md` CODE-STYLE and `~/agent-workflow/workflow.md` CODE: SIMPLE), indirection or bloat that hides behavior or slows safe change, or brittle workarounds replaceable by a cleaner standard mechanism. Drop cosmetic formatting, subjective naming taste, and theoretical "clean architecture" patterns without real payoff.
- **Low/Info restraint**: no `Low` or `Info` items for formatting, naming taste, documentation gaps, or harmless leftover code. Omit any severity section (including `Low`, `Informational Notes`, and `Referrals`) that has 0 items.
- **Scope boundaries and referrals**:
  - Existing runtime bugs, failure/error handling flaws, resource leaks, race conditions, deploy failure modes, and test gaps belong to `scan-quality`.
  - Vulnerabilities, hardcoded secrets, exploit paths, and attacker-caused impact belong to `scan-vulnerabilities`.
  - Borderline rule: structural bloat, indirection, duplication, drift risk, non-linear flow, or a band-aid workaround stays here; active or likely runtime failure, crash, corruption, race, unsafe deploy, or missing verification goes to `scan-quality`; any attacker path goes to `scan-vulnerabilities`.
  - Do not analyze out-of-scope issues here. If one is obvious while scanning, add only a one-line entry under `Referrals` (`[scan-quality]` or `[scan-vulnerabilities]`, `file:line`, one-line reason; no attack details, no analysis, no severity).
- **Prompt checklists and skipping**: steps below are prompts, not requirements. Skip every step with no matching files in the repo and do not mention skipped steps.
- **Mask secrets**: never quote a secret value in the report or chat; give `file:line` and the variable name, value masked.

## Procedure

1. **Map Whole-Codebase Structure (Zoom-Out Pass)**:
   - Read `$PROJ/docs/ki/README.md`, `$PROJ/docs/ki/conventions.md`, and the repo layout.
   - Map module boundaries, shared helpers/libraries, config/schema sources of truth, entry points, and dependency direction.
   - Compare how cross-cutting concerns (validation, parsing, error handling, logging, config loading, state management) are solved across modules.

2. **Scan Unnecessary Abstractions and Indirection**:
   - Single-use helpers, wrappers, factories, adapters, or pass-through classes/modules extracted without a clear standalone responsibility.
   - Deep inheritance, multi-hop wrapper chains, or generic layers serving one caller.
   - Hidden side effects, implicit global state, or "magic" where data flow or error handling cannot be read directly in place.
   - Flag only when flattening or inlining directly improves clarity without breaking an intentional boundary.

3. **Scan Cross-Module Duplication and Inconsistent Patterns**:
   - The same concern (validation, parsing, error handling, retries, config reading, state transitions, formatting) solved in 2+ incompatible ways across modules where one shared pattern or helper belongs.
   - Copy-pasted logic across scripts, services, or modules that will drift when updated in one place.
   - A module re-implementing work another module already owns.

4. **Scan Fragmented Definitions and Drift Risk**:
   - Constants, ports, paths, schemas, env vars, or domain rules split across files or domains without a single source of truth, creating concrete drift risk.
   - Circular or tangled cross-module dependencies, wrong boundaries, or unclear ownership that makes routine changes touch unrelated areas.

5. **Scan Non-Linear Flow and "Boring Code" Violations**:
   - Non-linear top-to-bottom control flow, missing upfront guard clauses, nesting deeper than 2 levels, nested ternaries, dense functional chains, or tangled fallback/retry paths that obscure execution or error handling.
   - Oversized or mixed-responsibility files where mixing concerns hides bugs or makes safe change unusually hard.
   - Flag only when a concrete simplification restores flat, direct flow.

6. **Scan Band-Aid Workarounds ("Purkka") and Over-Engineered / Dead Code**:
   - Compensating patches added to mask another part's flaw instead of fixing the cause.
   - Arbitrary `sleep` delays papering over ordering, fragile string/regex/line-splitting parsing of structured data (JSON, CLI tables, config) where native parsers or flags exist, or wrapper scripts re-implementing built-in tool/service features.
   - Over-engineered "just-in-case" code (speculative extensibility hooks, unused config knobs, plugin layers with no caller).
   - Dead code (unused functions, unreachable branches, stale config keys, obsolete scripts) that misleads readers, invites wrong reuse, or hides the real path.
   - Flag workarounds only when a cleaner standard replacement exists.

7. **Verify Findings**:
   - Re-read every cited file across all participating modules (cite every participating `file:line` for cross-module findings).
   - Check mitigations: KI-documented intentional boundaries or workarounds, privilege or runtime isolation, and framework constraints.
   - Consult docs or search the web if uncertain.
   - Discard false positives, intentional separations, cosmetic taste, or refactors whose churn outweighs the structural gain.
   - Verify proposed simplification preserves behavior and reduces moving parts rather than shifting complexity elsewhere.

8. **Generate Architecture Report**:
   - Create markdown file `$SCRATCH/reports/architecture-scan-findings.md` (create the folder if missing; git-ignored; never commit it).
   - Omit any empty severity section (`Critical Findings`, `High Severity Findings`, `Medium Severity Findings`, `Low Severity Findings`, `Informational Notes`), `Referrals`, or `Controls Confirmed`.
   - Structure report as:

     ```markdown
     # Architecture Scan Report

     ## Summary

     - Domains/modules scanned: <list of domains/modules>
     - Total findings: <number>
     - Critical: <number> | High: <number> | Medium: <number> | Low: <number> | Info: <number>

     ## Critical Findings

     ### <Finding Title>

     - **Component**: <module/cross-module/config/deploy/automation/shared>
     - **Files**: <file path(s)>
     - **Severity**: Critical
     - **Type**: <unnecessary abstraction/cross-module duplication/inconsistent pattern/fragmented definition/tangled flow/workaround/over-engineering/dead code/boundary>
     - **Description**: <detailed explanation>
     - **Maintenance Cost**: <concrete harm: drift risk, obscured flow, change friction, bug-hiding>
     - **Evidence**: <Confirmed: file:line(s) and what they show | Not confirmed: what is missing plus the exact owner command>
     - **Remediation**: <minimal, concrete simplification steps>
     - **Code Reference**: <ref_snippet>

     ## High Severity Findings

     <same format as above>

     ## Medium Severity Findings

     <same format as above>

     ## Low Severity Findings

     <same format as above>

     ## Informational Notes

     ### <Note Title>

     - **Component**: <component>
     - **Files**: <file path(s)>
     - **Description**: <concrete structural caveat or unverified boundary>
     - **Suggestion**: <optional action>

     ## Referrals

     - [scan-quality | scan-vulnerabilities] <file:line> — <one-line reason; no analysis, attack details, or severity>

     ## Controls Confirmed

     - <clean boundary or shared source of truth read this session> — <file:line> (facts only, one line each, no praise; omit the section if empty)
     ```

9. **Review the Report**:
   - Before output, review the report independently per `~/agent-workflow/delegate.md` SUBAGENT-REVIEW: spawn `full-review` (`Model: pro`, never `fast-review`) in the background (Role `scan round N`; show progress via `update_focus`).
   - Give it the round number, the report path, output path `$SCRATCH/reports/architecture-scan-review.md`, and this check: each finding's cited file:line must support its Evidence, Code Reference and severity per `~/agent-workflow/skills/scan-architecture/SKILL.md` (its Noise filter, Low/Info restraint, Scope boundaries, Severity Guidelines); proposed simplifications must truly reduce complexity without breaking intentional boundaries; a claim that fails or a finding the filter rejects → finding with file:line + minimal fix (fix or drop the entry); "Controls Confirmed" must hold at their file:line; what it cannot confirm → Unverified + the confirming command. It returns one line `Scan review #N: <findings by severity>`.
   - Resolve each finding; later rounds resume the same subagent with the round number + updated report path until a clean round.

10. **Severity Guidelines**:
    - **Critical**: systemic structural flaw actively causing repeated drift, broken invariants, or impossible-to-reason-about core behavior across critical modules (rare; reserve for severe macro hazards).
    - **High**: severe cross-module coupling, hidden global state/side effects, duplicated core rules with high drift risk, or layered workarounds obscuring critical paths and making safe change high-risk.
    - **Medium**: concrete "boring code" violations obscuring control flow or error handling (nesting > 2, convoluted branches, hidden magic), inconsistent cross-module handling of a core concern, fragmented config/definitions with real drift risk, or brittle workarounds with a clean standard replacement.
    - **Low**: isolated unnecessary abstraction (single-use wrapper/helper/factory), localized over-engineered "just-in-case" code, risky dead code, or minor localized duplication with a clear cleanup path — never formatting or naming nitpicks.
    - **Info**: only high-signal structural notes needed to interpret scan coverage (e.g., planned domains not yet built, external repos owning shared contracts).

11. **Output Confirmation**:
    - Keep the chat message compact per `~/agent-workflow/workflow.md` OWNER-CHAT. Full details, code snippets, `file:line` lists, and evidence stay in the `.md` report file.
    - Report the finding counts by severity (or confirm none found).
    - Link the report file with a clickable `file://` path per LINKS.
    - Report review rounds and result, with a clickable `file://` link to the review report per LINKS.
    - Highlight the top findings (and any non-trivial finding) in plain, everyday language without jargon (omit if none found):
      - State what is wrong and why it matters.
      - If a finding is complex, explain it step by step with a short concrete example so the owner understands it at a glance without opening the report.
    - End with the handoff line: "To fix findings: new session: plan fixes from <report path>."

## Notes

- If no actionable architecture or structural risks are found, still generate a report stating "No actionable architecture or structural risks found". A short or empty-findings report is the ideal result on a healthy repo: never pad it with generic checklist items to look thorough.
- Findings the owner defers to later are recorded in the work order, not only in the report.
