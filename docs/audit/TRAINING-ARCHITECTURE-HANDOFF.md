# Phase 02 — Training architecture handoff

Candidate pending Phase 01H.3. The audit is a design input, not a finished course.

## Architecture entry gates

- Preserve original 11 modules and 12 lab/answer-key pairs as traceable source objectives; extensions remain distinct.
- PowerShell 7.6 primary; Windows PowerShell 5.1 compatibility; Linux alternatives explicit; no universal compatibility claim.
- Select course objectives, delivery duration, profiles and scope before implementation; 705 source lab minutes are not a course duration.
- Keep Windows full-delivery requirements distinct from optional Azure, M365 and SQL tracks; no live cloud prerequisites for core.
- Carry all 98 source records and 14 packages; preserve source acceptance, denial, cleanup and evidence obligations.
- Review REV01 and REV03 at Phase 02, with explicit exclusions or follow-up evidence; no blanket promotion to PASS.

## Open delivery obligations

| ID | Owner role | Target phase | Supporting phases | Status |
|---|---|---|---|---|
| REV01 | Course architect | 02 | 03, 04, 05, 10 | OPEN / NOT_TESTED |
| REV02 | Lab owner | 05 | 02, 06, 08, 10 | OPEN / NOT_TESTED |
| REV03 | Course architect | 02 | 03, 04, 07, 10 | OPEN / NOT_TESTED |
| OPEN04 | Lab owner | 05 | 07, 10 | OPEN / NOT_TESTED |
| OPEN05 | Security owner | 07 | 03, 04, 05, 10 | OPEN / NOT_TESTED |
| OPEN06 | Cloud lab owner | 08 | 05, 07, 10 | OPEN / NOT_TESTED |
| OPEN07 | Lab owner | 05 | 02, 10 | OPEN / NOT_TESTED |

### REV01

369 historical discovery cells; not runtime failures.

Acceptance gate: Select commands required by actual learning objectives; resolve supported alternatives or document exclusions before delivery; do not claim universal compatibility.

### REV02

44 historical dependency cells; not proven unavailable.

Acceptance gate: Pin selected module/application versions, platform, permissions and prerequisites; verify import and relevant operations in isolated environment.

### REV03

41 historical context-review identities, not additional confirmed failures.

Acceptance gate: Review context of selected examples; classify aliases/scripts/dynamic commands; keep unsafe or unresolved cases excluded from execution.

### OPEN04

15 BLOCKED and 3 SKIPPED cells; 6 distinct scenario IDs RT17, RT19–RT23.

Acceptance gate: Test selected supported scenarios only after approval and preflight; preserve SKIPPED/BLOCKED until evidence; no blanket promotion.

### OPEN05

20 tasks PLANNED / NOT_TESTED.

Acceptance gate: Implement source-level least privilege, denial, cleanup and evidence before selected course delivery.

### OPEN06

28 tasks and 19 unvalidated permission candidates.

Acceptance gate: Independent Azure/M365 approval; exact scopes, entitlement, budget and cleanup; offline alternatives partial only.

### OPEN07

4 design profiles, 16 planned tasks; sizing, licensing, Allfiles review and pins unresolved.

Acceptance gate: Review source fixtures and licensing, verify isolation, sizing and actual selected profile preflight; no production connectivity.

OPEN08 is closed for reported final payload integrity only; retention remains Phase 12. Owner roles are proposed, not named assignments. Actual course duration, audience, delivery profiles, objectives and assessment design are Phase 02 decisions. No need to rerun all discovery or implement all tasks before designing the course.
