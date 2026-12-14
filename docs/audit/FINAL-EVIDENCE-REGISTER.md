# Phase 01H.1 — Consolidated audit evidence

Pinned main: d61dc37f2fb35f68d7643c2ebd9fff1f3b9fc145. The register indexes seven accepted stages and nine acceptance documents, not a new independent runtime audit. Status is based on reported local acceptance and tracked documents. Historical merge-pending statements in earlier acceptance snapshots are not current branch status. Phase 01G merged via PR #7 and user-reported post-merge regression PASS, clean main.

| Stage | Scope | Evidence summary | Limitation |
|---|---|---|---|
| 01A | UPSTREAM_BASELINE | 101 files, 11 modules, 12 labs and 12 answer keys; reported independent Git comparison PASS. | Pinned inventory; not runtime. |
| 01B | STATIC_CONTENT_AUDIT | 24 references, 12 pairs; static audit. | Not exhaustive runtime evidence. |
| 01C | DISCOVERY_AND_SELECTED_RUNTIME | 564 discovery cells; 72 selected runtime cells (54 PASS, 15 BLOCKED, 3 SKIPPED). | Local artifacts not hosted; no universal compatibility. |
| 01D | STATIC_SECURITY_DESIGN | 20 findings, 14 standards, 20 planned tasks. | No security certification or deployed controls. |
| 01E | STATIC_CLOUD_DESIGN | 28 tasks, 19 permission candidates. | No verified cloud authorization. |
| 01F | STATIC_LAB_DESIGN | 12 labs, 705 source minutes, 4 profiles, 16 tasks. | No provisioning or verified sizing. |
| 01G | STRUCTURAL_PLANNING | 98 records, 14 packages, 111 links, 5 waves, 7 pinned payloads. | All packages PLANNED / NOT_TESTED. |

## Open items

### REV01 — Compatibility unknowns

369 historical discovery cells; not runtime failures.

Proposed owner role: Course architect. Target phase: 02; supporting phases: 03, 04, 05, 10. Status OPEN / NOT_TESTED. Select commands required by actual learning objectives; resolve supported alternatives or document exclusions before delivery; do not claim universal compatibility.

### REV02 — Dependency cells

44 historical dependency cells; not proven unavailable.

Proposed owner role: Lab owner. Target phase: 05; supporting phases: 02, 06, 08, 10. Status OPEN / NOT_TESTED. Pin selected module/application versions, platform, permissions and prerequisites; verify import and relevant operations in isolated environment.

### REV03 — Context review

41 historical context-review identities, not additional confirmed failures.

Proposed owner role: Course architect. Target phase: 02; supporting phases: 03, 04, 07, 10. Status OPEN / NOT_TESTED. Review context of selected examples; classify aliases/scripts/dynamic commands; keep unsafe or unresolved cases excluded from execution.

### OPEN04 — Deferred runtime scenarios

15 BLOCKED and 3 SKIPPED cells; 6 distinct scenario IDs RT17, RT19–RT23.

Proposed owner role: Lab owner. Target phase: 05; supporting phases: 07, 10. Status OPEN / NOT_TESTED. Test selected supported scenarios only after approval and preflight; preserve SKIPPED/BLOCKED until evidence; no blanket promotion.

### OPEN05 — Security and identity implementation

20 tasks PLANNED / NOT_TESTED.

Proposed owner role: Security owner. Target phase: 07; supporting phases: 03, 04, 05, 10. Status OPEN / NOT_TESTED. Implement source-level least privilege, denial, cleanup and evidence before selected course delivery.

### OPEN06 — Cloud permissions and readiness

28 tasks and 19 unvalidated permission candidates.

Proposed owner role: Cloud lab owner. Target phase: 08; supporting phases: 05, 07, 10. Status OPEN / NOT_TESTED. Independent Azure/M365 approval; exact scopes, entitlement, budget and cleanup; offline alternatives partial only.

### OPEN07 — Lab readiness and source fixtures

4 design profiles, 16 planned tasks; sizing, licensing, Allfiles review and pins unresolved.

Proposed owner role: Lab owner. Target phase: 05; supporting phases: 02, 10. Status OPEN / NOT_TESTED. Review source fixtures and licensing, verify isolation, sizing and actual selected profile preflight; no production connectivity.

### OPEN08 — Local evidence retention

Accepted 01C.3i and 01C.4f packages outside Git.

Proposed owner role: Repository owner. Target phase: 01H; supporting phases: 12. Status OPEN / NOT_TESTED. Verify availability and integrity of accepted local packages before final audit acceptance, or record explicit evidence limitation; never substitute rejected package.

REV01–03 retain the historical roadmap counts, not present-day defects. Proposed deferrals require final audit acceptance; no blanket resolution. Local evidence package availability is not checked remotely. No new runtime tests, provisioning, licensing or purchase. Owner roles are proposed, not assigned to named people.
