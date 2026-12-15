---
name: scan-quality
description: >-
  Read-only scan of the project for correctness and reliability risks: existing
  bugs, failure and error handling, resource leaks, race conditions, state
  consistency, deployment/automation reliability, and critical test or
  verification gaps.
---

# Scan Quality

Paths: per `~/agent-workflow/workflow.md` ROOTS (`$PROJ`, `$SCRATCH`, KIs, work log, reports, owner docs).

## Ground rules (read first)

- **Lens**: "Does this work correctly and handle failures safely?"
- **Read-only**: never change files, never run commands on the server. If a finding needs server output, write the exact command for the owner under Evidence ("Not confirmed").
- **KI-first**: read `$PROJ/docs/ki/README.md` and the relevant domain modules (`$PROJ/docs/ki/<domain>/README.md` and area modules) before flagging anything; behavior the KIs describe as intentional is not a finding unless you show concrete harm.
- **Noise filter (strict)**: report only concrete, plausible correctness or reliability risks: wrong behavior, crash, outage, data loss or corruption, inconsistent state, unsafe deploy/automation failure, or a critical verification blind spot. Drop theoretical edge cases, optional improvements, and cosmetic preferences completely.
- **Low/Info restraint**: no `Low` or `Info` items for cosmetic issues, minor cleanup, documentation gaps, or generic "add more tests" advice. Omit any severity section (including `Low`, `Informational Notes`, and `Referrals`) that has 0 items.
- **Scope boundaries and referrals**:
  - Vulnerabilities, hardcoded secrets, exploit paths, and attacker-caused impact belong to `scan-vulnerabilities`.
  - Codebase-wide structural issues (unnecessary abstractions, cross-module duplication, fragmented definitions/config, non-linear "boring code" control flow, band-aid workarounds, over-engineered or dead code) belong to `scan-architecture`.
  - Borderline rule: active or likely runtime failure, crash, corruption, race, unsafe deploy, or missing verification stays here; structural bloat, indirection, drift risk, or a band-aid workaround goes to `scan-architecture`; any attacker path goes to `scan-vulnerabilities`.
  - Do not analyze out-of-scope issues here. If one is obvious while scanning, add only a one-line entry under `Referrals` (`[scan-vulnerabilities]` or `[scan-architecture]`, `file:line`, one-line reason; no attack details, no analysis, no severity).
- **Prompt checklists and skipping**: steps below are prompts, not requirements. Skip every step with no matching files in the repo and do not mention skipped steps.
- **Mask secrets**: never quote a secret value in the report or chat; give `file:line` and the variable name, value masked.

## Procedure

1. **Discover Project Components**:
   - Scan `$PROJ/docs/ki/README.md` and the project root.
   - Identify code entry points, services, state and data flows, deployment and automation scripts, scheduled jobs, and tests.

2. **Scan for Existing Bugs**:
   - Null/undefined reference errors, unhandled exceptions, broken error propagation, wrong conditional logic, incorrect parsing, off-by-one behavior, and wrong state transitions.
   - Resource leaks (unclosed handles, sockets, connections, timers) and unbounded memory growth.
   - Race conditions in concurrent code, startup ordering, retries, or file/system state changes.
   - Missing validation that causes incorrect behavior, corruption, crash, or outage.

3. **Scan Reliability and Failure Handling**:
   - Partial failure modes leaving inconsistent state, skipping cleanup, or continuing after a required step failed.
   - Missing readiness, health, or dependency ordering where absence causes a realistic startup or runtime failure.
   - Retries, timeouts, and fallbacks that loop forever, hide the real failure, or hinder outage recovery.
   - Backup, restore, migration, or data-maintenance paths with data loss or corruption risk.

4. **Scan Deployment and Automation Reliability**:
   - Deployment scripts (`deploy.ts`, `deploy.sh`) and CI/automation: missing pre-apply validation, unsafe partial-apply failure modes, unnoticed command failures, fragile host/path assumptions, or half-configured service states.
   - Shell scripts: unquoted variables in destructive filesystem contexts, unsafe temp files, or unhandled non-zero exits.

5. **Scan Test and Verification Gaps**:
   - Critical behavior with no practical verification path where failures go unnoticed until users or data are affected.
   - Tests that cannot catch the behavior they claim to cover, or fixtures drifted from the producer's real format.

6. **Verify Findings**:
   - Re-read cited code and config; check mitigations (error handling or validation elsewhere in the call chain, overriding configs/drops, software defaults, KI-documented intent, existing tests/checks).
   - Consult docs or search the web if uncertain.
   - Discard false positives, mitigated, intentional, or theoretical items; downgrade severity if controls reduce real-world impact.
   - Verify syntax locally using documented checks where possible, and ensure proposed remediation does not break intended behavior.

7. **Generate Quality Report**:
   - Create markdown file `$SCRATCH/reports/quality-scan-findings.md` (create the folder if missing; git-ignored; never commit it).
   - Omit any empty severity section (`Critical Findings`, `High Severity Findings`, `Medium Severity Findings`, `Low Severity Findings`, `Informational Notes`), `Referrals`, or `Controls Confirmed`.
   - Structure report as:

     ```markdown
     # Quality Scan Report

     ## Summary

     - Components scanned: <list of components>
     - Total findings: <number>
     - Critical: <number> | High: <number> | Medium: <number> | Low: <number> | Info: <number>

     ## Critical Findings

     ### <Finding Title>

     - **Component**: <code/infra/config/deploy/tests/automation>
     - **File**: <file path>
     - **Severity**: Critical
     - **Type**: <bug/error handling/resource leak/race condition/state consistency/deploy reliability/test gap>
     - **Description**: <detailed explanation>
     - **Risk**: <concrete impact and how it can happen>
     - **Evidence**: <Confirmed: file:line and what it shows | Not confirmed: what is missing plus the exact owner command>
     - **Remediation**: <minimal, simple fix steps - keep it concise>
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
     - **File**: <file path>
     - **Description**: <concrete operational caveat or unverified boundary>
     - **Suggestion**: <optional action>

     ## Referrals

     - [scan-vulnerabilities | scan-architecture] <file:line> — <one-line reason; no analysis, attack details, or severity>

     ## Controls Confirmed

     - <control read this session> — <file:line> (facts only, one line each, no praise; omit the section if empty)
     ```

8. **Review the Report**:
   - Before output, review the report independently per `~/agent-workflow/delegate.md` SUBAGENT-REVIEW: spawn `full-review` (`Model: pro`, never `fast-review`) in the background (Role `scan round N`; show progress via `update_focus`).
   - Give it the round number, the report path, output path `$SCRATCH/reports/quality-scan-review.md`, and this check: each finding's cited file:line must support its Evidence, Code Reference and severity per `~/agent-workflow/skills/scan-quality/SKILL.md` (its Noise filter, Low/Info restraint, Scope boundaries, Severity Guidelines); a claim that fails or a finding the filter rejects → finding with file:line + minimal fix (fix or drop the entry); "Controls Confirmed" must hold at their file:line; what it cannot confirm → Unverified + the confirming command. It returns one line `Scan review #N: <findings by severity>`.
   - Resolve each finding; later rounds resume the same subagent with the round number + updated report path until a clean round.

9. **Severity Guidelines**:
   - **Critical**: existing bug or failure mode causing data loss/corruption, destructive behavior, or a core service outage with a realistic path.
   - **High**: serious bug, race condition, resource leak, or failure-handling/deploy flaw likely to break core behavior or make recovery hard.
   - **Medium**: concrete bug causing wrong behavior, partial-failure state inconsistency, unhandled edge failure, or verification gap around critical behavior.
   - **Low**: concrete, low-likelihood functional/reliability bug or minor verification gap with a clear fix.
   - **Info**: only high-signal operational notes needed to interpret scan coverage (e.g., server-side state not in repo).

10. **Output Confirmation**:
    - Keep the chat message compact per `~/agent-workflow/workflow.md` OWNER-CHAT. Full details, code snippets, `file:line` lists, and evidence stay in the `.md` report file.
    - Report the finding counts by severity (or confirm none found).
    - Link the report file with a clickable `file://` path per LINKS.
    - Report review rounds and result, with a clickable `file://` link to the review report per LINKS.
    - Highlight the top findings (and any non-trivial finding) in plain, everyday language without jargon (omit if none found):
      - State what is wrong and why it matters.
      - If a finding is complex, explain it step by step with a short concrete example so the owner understands it at a glance without opening the report.
    - End with the handoff line: "To fix findings: new session: plan fixes from <report path>."

## Notes

- If no actionable bugs or reliability risks are found, still generate a report stating "No actionable bugs or reliability risks found". A short or empty-findings report is the ideal result on a healthy repo: never pad it with generic checklist items to look thorough.
- Findings the owner defers to later are recorded in the work order, not only in the report.
