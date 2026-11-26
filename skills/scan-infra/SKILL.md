---
name: scan-infra
description: >-
  Scan the repo's infrastructure and config files (firewall, SSH, DNS, web/TLS, systemd
  services, deploy scripts) and its code for concrete security misconfigurations, hardcoded
  secrets, existing bugs, fragmented definitions/logic, overly tangled code, and brittle
  workarounds/hacks.
---

# Scan Infrastructure

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. In-repo `$PROJ` is the code repo — not a second git repo. KIs/conventions: `$PROJ/docs/ki/`; reports: `$SCRATCH/reports/`.

## Ground rules (read first)

- Read-only: never change files, never run commands on the server. If a finding needs server output, write the exact command for the owner under Evidence ("Not confirmed").
- Read the KI index and the security module of each domain you scan (`$PROJ/docs/ki/<domain>/README.md`, `$PROJ/docs/ki/<domain>/03-security*.md`) before flagging anything; a setting the KIs describe as intentional is not a finding unless you show a concrete way to abuse it.
- Threat model: `$PROJ/docs/ki/conventions.md` → Threat model (who can reach the system and from where, what protects it, what is open on purpose). If it is still `TODO`, ask the owner for it before scanning; without a threat model, severities are guesses. A service that is not reachable from outside is not judged as if it were.
- **Noise filter (strict):** Do NOT report a finding unless it represents a concrete, plausible risk (unauthorized access, privilege escalation, data/secret exposure, service outage, functional bug, config drift, or brittle operational workaround) in the context of the threat model and KIs. Missing optional hardening, style/naming preferences, or theoretical best practices without a realistic attack, failure, or maintenance hazard in this setup are NOT findings — drop them completely.
- **Low/Info restraint:** Do not create `Low` or `Info` items for cosmetic issues, minor code cleanup, documentation gaps, or missing hardening on internal/localhost-only components. Omit any severity section (including `Low` and `Informational Notes`) that has 0 items.
- Web application domains (API, frontend): scan them as a web application: login and sessions, privilege boundaries between the app user and anything it runs with higher rights, dependencies (audit output from the owner or the lock file), HTTP headers and CORS. A domain marked Planned, or with no code in the repo, gets no findings.
- Skip every step below that has no matching files in the repo, and do not mention skipped steps in the report.
- Never quote a secret value in the report or chat (tokens, passwords, keys, anything under `$PROJ/docs/ki/conventions.md` → Secrets): give file:line and the variable name, value masked.
- The checklists below are prompts, not requirements. Do not report a generic item as a finding just because it is missing; report it only with a concrete risk in this setup. Do not recommend obsolete options (e.g. `Protocol 2` in sshd, `MemoryLimit=`; use `MemoryMax=`).
- Flag fragmented code or config only when splitting definitions, rules, constants, or logic across separate files or domains creates a real drift or bug risk (e.g., half-defined in one place and half in another) and is not intentionally separated by the KIs or threat model.
- Flag overly tangled or "spaghetti" code or config only when deep nesting, convoluted control flow, circular/cross-cutting dependencies, or overly complex chains hide real bugs or security flaws and a concrete simplification reduces risk without breaking intentional boundaries.
- Flag brittle workarounds / hacks ("purkka") only when an ad-hoc glue solution (such as timing sleeps instead of readiness checks, fragile regex/grep scraping of structured output, hardcoded runtime overrides, or unnecessary wrapper layers) creates failure or maintenance risk and can be replaced cleanly with a native feature or proper abstraction — ignore intentional workarounds documented in the KIs.

## Procedure

1. **Discover Infrastructure Components**:
  - Scan project root for infrastructure and code directories (the domains in `$PROJ/docs/ki/README.md`)
  - Identify configuration files by type:
    - Firewall: ufw/*.rules, iptables*, nftables*
    - SSH: ssh/sshd_config, ssh/ssh_config
    - DNS: dnsdist/*.conf, unbound/*.conf, bind/*.conf
    - Web/TLS: caddy/Caddyfile, nginx/*.conf, apache/*.conf
    - System: systemd/*.service, systemd/*.timer, system/*
    - Secrets: .env, *.env, config.env, secrets/
  - Identify code files that may contain bugs:
    - Scripts: *.ts entry points and deploy.ts (Node projects); leftover *.sh scripts (flag only if they contain actual bugs/security risks or violate an explicit KI rule — not merely for existing)
    - Configuration parsers: *.py, *.js, *.go (for infra tooling)
    - Service implementations: the code of each domain
  - Note which components are present for targeted scanning

2. **Scan Firewall Rules (UFW/iptables)**:
  - Check for overly permissive rules (allow 0.0.0.0/0 or ::/0 without justification in threat model/KIs)
  - Verify default policy is DROP or REJECT (not ACCEPT)
  - Check for SSH access restrictions (should not be world-open unless explicitly required by threat model)
  - Look for unnecessary port exposures
  - Check rate limiting and drop logging only where relevant to exposed surfaces and expected by the threat model/KIs

3. **Scan SSH Configuration**:
  - Verify root login is disabled (`PermitRootLogin no`)
  - Check password authentication is disabled (`PasswordAuthentication no`)
  - Verify key-based authentication is enabled (`PubkeyAuthentication yes`)
  - Check SSH network exposure (non-standard port or firewall/VPN-restricted per threat model)
  - Verify allowed users/groups are restricted (`AllowUsers`/`AllowGroups`)
  - Flag enabled features (`X11Forwarding`, `AllowAgentForwarding`, etc.) only if they create a concrete lateral-movement or forwarding risk in this setup

4. **Scan DNS Configuration (if the repo configures a DNS server)**:
  - Verify recursion is restricted to trusted clients (no open resolver)
  - Check for query/response rate limiting (RRL) and ACLs on exposed listeners
  - Check for DNSSEC validation where expected by KIs
  - Query logging matches what the KIs and the Threat model say about privacy and retention (logging they say must be off is the finding; logs that are off on purpose are not)
  - Verify cache limits are safe against memory exhaustion
  - Check that monitoring/metrics/console endpoints are bound locally or authenticated

5. **Scan Web/TLS Configuration (Caddy/nginx/Apache)**:
  - Verify TLS 1.2+ minimum (no TLS 1.0/1.1) and safe cipher suites
  - Verify automatic HTTPS or valid certificate handling is intact
  - Check HSTS and security headers (`X-Frame-Options`, `X-Content-Type-Options`, etc.) only on browser-facing endpoints where missing headers create a concrete risk
  - Look for exposed admin interfaces or debug endpoints with weak/missing auth

6. **Scan Systemd Services**:
  - Verify network-facing or untrusted-input services run as non-root users
  - Check for missing isolation (`PrivateTmp`, `NoNewPrivileges`, `ProtectSystem`, capability bounding) or resource limits (`MemoryMax`, `CPUQuota`) only where a compromise or bug in that service has a realistic blast radius (do not spam every simple internal oneshot unit with generic hardening lists)
  - Look for exposed service sockets or overly broad file system write paths

7. **Scan for Secrets Exposure**:
  - Search for hardcoded passwords, API keys, tokens
  - Check tracked `.env` files or unignored secret files for sensitive data
  - Look for PEM/KEY files in repo
  - Check for database or upstream credentials in configs
  - Search for high-entropy/base64-encoded secrets
  - Verify no secrets in git history (using `git log -p` if available)

8. **Scan for Existing Bugs & Workarounds in Code**:
  - Check scripts for common issues:
    - TypeScript/Node entry points (`*.ts`): external programs must run through argv arrays with `shell: false` (an `execFile`/`execFileSync` wrapper) — flag `exec`/`spawn` with a shell or string-concatenated command lines; secrets must reach children via stdin or request bodies, never argv or env; inputs validated before reaching SQL, filesystem paths, or shell arguments
    - Shell scripts (`*.sh`): unquoted variables in dangerous contexts, unnoticed command failure (missing `set -e` alone is not a finding when failures are handled explicitly, e.g. `|| exit`), insecure temp files, command injection
  - Check configuration parsers and service implementations for:
    - Null/undefined reference errors, unhandled exceptions, or incorrect error propagation
    - Resource leaks (unclosed file handles, sockets, connections) or unbounded memory growth
    - Race conditions in concurrent code
    - Missing validation on untrusted or external inputs
  - Scan for fragmented definitions and logic across files or domains:
    - Constants, ports, paths, schemas, or rules split across multiple files or domains where part is defined in one place and part in another, creating a concrete drift or outage risk
    - Duplicated validation, parsing, or helper logic across scripts and services that will break if updated in one place
    - Ignore splits that are intentionally separated by the threat model, privilege/isolation boundaries, or KIs
  - Scan for overly tangled ("spaghetti") code or config:
    - Deeply nested branches, convoluted control flow, or tangled fallback/retry paths that hide real error-handling or security bugs
    - Circular or tangled cross-module/cross-config dependencies that make state transitions error-prone
    - Only flag when a concrete simplification prevents bugs without flattening intentional security or isolation boundaries
  - Scan for brittle workarounds and ad-hoc hacks ("purkka"):
    - Arbitrary `sleep` delays used to paper over race conditions or startup ordering instead of proper readiness/health checks or systemd ordering (`After=`/`Requires=`)
    - Fragile string/regex/line-splitting parsing of structured data (JSON, CLI tables, config files) where native parsers or structured flags exist
    - Re-implementing built-in capabilities of the underlying tool/service (Caddy, systemd, dnsdist, Unbound, UFW) via external wrapper scripts, cron jobs, or `sed`/text-munging patches
    - Unnecessary pass-through wrappers or multi-hop glue scripts that add indirection without security or isolation value
    - Only flag when there is a cleaner, standard way to achieve the exact same behavior and the current hack is not documented as intentional in the KIs
  - Focus on existing code, not recent changes (use `verify-changes` for that)

9. **Scan File Permissions**:
  - Check tracked config files and scripts for unsafe permissions (e.g., world-readable private keys, non-executable entry scripts, or overly permissive sensitive directories)
  - Note: git only tracks `644`/`755`; do not flag `644` in git as a finding unless the file contains secrets or server-side permissions are known to be wrong

10. **Scan Deployment Scripts**:
  - Check deployment scripts (`deploy.ts` / `deploy.sh`) for concrete security or reliability bugs:
    - Command injection, unvalidated paths, or hardcoded credentials
    - Missing pre-apply validation (syntax/config checks) or unsafe partial-apply failure modes that could lock out access or break live services

11. **Verify Findings**:
  - For each potential finding, re-read the relevant configuration files or code
  - Check for mitigating factors that weren't initially considered:
    - System-level configurations not in the repo (e.g., files under `/etc` the repo does not manage)
    - Overriding configurations in systemd service drops
    - Default behaviors of the software that already enforce the safe setting
    - Related security measures (firewall, WireGuard, localhost binding) that neutralize the risk
    - Error handling or validation elsewhere in the call chain
  - Search for related files that might address the issue (e.g., `ssh_config.d/*`, drop-in `.conf` files)
  - Consult documentation or search the web if uncertain about a finding's validity or default behavior
  - **Discard** findings that are false positives, already mitigated, intentional per KIs/threat model, or purely theoretical/cosmetic
  - Adjust severity down if compensating controls reduce real-world impact
  - **CRITICAL**: For actionable findings, attempt to verify where possible:
    - Test configuration syntax only against the repo file (for `*.ts` the typecheck command in `$PROJ/docs/ki/conventions.md` → Local checks, e.g. `tsc --noEmit`; e.g. `bash -n <script>`, `nginx -t -c <file>`). The local machine's own config (`sshd -t` without `-f`) says nothing about the server
    - Check if the finding is actually exploitable or reachable in the operational context
    - Verify that proposed remediation would not break functionality

12. **Generate Security Report**:
  - Create markdown file `$SCRATCH/reports/security-scan-findings.md` (create the folder if missing; git-ignored; never commit it)
  - Omit any severity section (`Critical Findings`, `High Severity Findings`, `Medium Severity Findings`, `Low Severity Findings`, `Informational Notes`) that has 0 items.
  - Structure report as:

    ```markdown
    # Infrastructure Scan Report

    ## Summary
    - Components scanned: <list of components>
    - Total findings: <number>
    - Critical: <number> | High: <number> | Medium: <number> | Low: <number> | Info: <number>

    ## Critical Findings
    ### <Finding Title>
    - **Component**: <firewall/ssh/dns/tls/system/secrets/code>
    - **File**: <file path>
    - **Severity**: Critical
    - **Type**: <misconfiguration/hardcoded secret/weak crypto/weak access control/bug/fragmentation/spaghetti/workaround>
    - **Description**: <detailed explanation>
    - **Risk**: <concrete impact and how it can be triggered/exploited>
    - **Evidence**: <Confirmed: (e.g. + Not and can check command config confirmed: file:line how in is missing not or output owner repo) server-side the what |>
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

    ## Controls Confirmed
    - <control read this session> — <file:line> (facts only, one line each, no praise; omit the section if empty)
    ```

13. **Review the Report**:
  - Before output, review the report independently per `~/agent-setup/delegate.md` SUBAGENT-REVIEW: spawn a `review` subagent in the background (title `scan round N`; write "Scan review #N running." first; no subagent → check it yourself + note "review not independent (no subagent)").
  - Give it the round number, the report path, output path `$SCRATCH/reports/scan-review.md`, and this check: each finding's cited file:line must support its Evidence, Code Reference and severity per `~/agent-setup/skills/scan-infra/SKILL.md` (its Noise filter, Low/Info restraint, Severity Guidelines); a claim that fails or a finding the filter rejects → finding with file:line + minimal fix (fix or drop the entry); "Controls Confirmed" must hold at their file:line; what it cannot confirm → Unverified + the confirming command. It writes to the output path and returns one line `Scan review #N: <findings by severity>`.
  - Resolve each finding; later rounds resume the same subagent with the round number + updated report path. Until a clean round → `~/agent-setup/scripts/review-gate.sh --mark`.

14. **Severity Guidelines**:
  - **Critical**: Exploitable RCE, world-open critical ports/admin interfaces, hardcoded/leaked secrets, disabled core security controls on exposed assets, or severe bugs causing data loss/corruption
  - **High**: Weak authentication/authorization, unnecessary network exposure, broken trust/isolation boundaries, weak cryptography in active use, or serious bugs
  - **Medium**: Concrete misconfigurations, missing security logging where required by threat model/KIs, overly permissive rules with a realistic risk path, bugs causing incorrect behavior, or brittle workarounds that risk race conditions/silent failures
  - **Low**: Only concrete, low-likelihood issues, minor functional/config bugs, or isolated workarounds with a clear cleanup path — never pure style, missing optional hardening on non-exposed services, or subjective nitpicks
  - **Info**: Only high-signal operational notes needed to interpret scan coverage (e.g., server-side state not in repo); never generic best-practice advice

15. **Output Confirmation**:
  - Report number of findings by severity
  - Provide path to findings file
  - Report review rounds + result; link the review report per LINKS
  - Highlight most critical issues (or confirm none found)
  - End with the handoff line: "To fix findings: new session: plan fixes from <report path>."

## Notes

- If no actionable security issues or bugs are found, still generate a report stating "No actionable security issues or bugs found". A short or empty-findings report is the ideal result on a well-hardened repo: never pad it with generic checklist items to look thorough
- Findings the owner defers to later are recorded in the work order, not only in the report