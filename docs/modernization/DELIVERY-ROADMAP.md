# Phase 01G.2 — Delivery roadmap

Planning only. Five waves; not calendar estimates. P1 is source urgency, not mandatory purchase or live execution. All packages remain PLANNED / NOT_TESTED. The dependency graph is a work-package planning graph; conditional edges apply only to the named platform slice. MWP14 is cross-cutting: define gates before any mutation, finalize evidence after selected work; wave 5 is closure, not first use. Azure and M365 independent. No cloud dependency for SQL or Windows. Mixed packages contain optional slices; do not activate them merely because a package is P1. Windows conditional packages required only for full Windows delivery. Offline alternative is partial, not runtime PASS.

| Package | Wave | Delivery | Prerequisite packages | Target phases |
|---|---:|---|---|---|
| MWP01 | 1 | CORE_REQUIRED | None | 02, 03, 04, 05, 06, 08, 10, 11 |
| MWP02 | 1 | CORE_REQUIRED | MWP01 | 02, 03, 04, 05, 06, 07, 10 |
| MWP03 | 2 | WINDOWS_CONDITIONAL | MWP01, MWP02 | 02, 03, 04, 05, 07, 10 |
| MWP04 | 2 | WINDOWS_CONDITIONAL | MWP02, MWP03 | 02, 03, 04, 05, 07, 10 |
| MWP05 | 2 | WINDOWS_CONDITIONAL | MWP02, MWP03 | 02, 03, 04, 05, 06, 10 |
| MWP06 | 3 | WINDOWS_CONDITIONAL | MWP02, MWP03 | 02, 03, 04, 05, 06, 10 |
| MWP07 | 3 | PROFILE_CONDITIONAL | MWP01, MWP02, MWP03 | 02, 03, 04, 05, 06, 07, 10 |
| MWP08 | 3 | WINDOWS_CONDITIONAL | MWP01, MWP02, MWP03 | 02, 03, 04, 05, 07, 10 |
| MWP09 | 3 | WINDOWS_CONDITIONAL | MWP02, MWP03, MWP07, MWP08 | 02, 03, 04, 05, 06, 07, 10 |
| MWP10 | 4 | AZURE_OPTIONAL | MWP01, MWP02 | 02, 03, 04, 05, 08, 10 |
| MWP11 | 4 | M365_OPTIONAL | MWP01, MWP02 | 02, 03, 04, 05, 08, 10 |
| MWP12 | 4 | M365_OPTIONAL | MWP01, MWP02, MWP11 | 02, 03, 04, 05, 08, 10 |
| MWP13 | 4 | SQL_OPTIONAL | MWP01, MWP02, MWP07 | 02, 03, 04, 05, 09, 10 |
| MWP14 | 5 | CROSS_CUTTING_REQUIRED | MWP01, MWP02 | 02, 05, 10, 11, 12 |

## Entry and exit gates

### MWP01

- Entry: Approved host and pinned module manifest; cloud-specific pins only for selected track.
- Exit: Host readiness and provenance evidence; reject unapproved package.
- Original source phases: 03, 04, 05, 08, 10.

### MWP02

- Entry: Owned fixture root and synthetic data; no real credentials.
- Exit: Fixture and cleanup tests; source-specific evidence.
- Original source phases: 03, 04, 05, 07.

### MWP03

- Entry: Selected Windows profile, approved images and private network; MWP14 preflight/reset gates.
- Exit: VM, network, AD/DNS/DHCP isolation and readiness evidence.
- Original source phases: 03, 04, 05.

### MWP04

- Entry: Scoped synthetic directory and verified domain; Linux remote subset only with approved endpoint.
- Exit: Bounded updates, denial and restored attributes.
- Original source phases: 03, 04, 05.

### MWP05

- Entry: Approved Windows member server; Linux variants only when selected.
- Exit: Service/log/share tests, ACL denial and cleanup; retain additional Restart-Service rule as extension.
- Original source phases: 03, 04, 05.

### MWP06

- Entry: Verified CIM host and fixtures; remote tests additionally require MWP07 endpoint slice.
- Exit: Compare WMI/CIM semantics, methods, output and authentication; no blanket replacement.
- Original source phases: None specified.

### MWP07

- Entry: Windows WinRM slice requires MWP03; independent Linux SSH slice requires only MWP01/02.
- Exit: Endpoint identity, denied access, bounded jobs and restoration; test selected transport.
- Original source phases: 03, 04, 05, 07.

### MWP08

- Entry: Approved disposable signing environment; Linux alternative separately selected.
- Exit: Signature/tamper checks, policy and certificate cleanup.
- Original source phases: 03, 04, 05, 07.

### MWP09

- Entry: Approved task identity, endpoint and trusted action; Linux alternative uses selected SSH/Linux slice, not Windows as prerequisite.
- Exit: Trigger/action/settings/output and denial tests; remove lab tasks.
- Original source phases: 03, 04, 05, 07.

### MWP10

- Entry: Azure-only MWP14 readiness gate, actual scoped identity and cost approval; no M365 prerequisite.
- Exit: Source-level positive/denial, deallocation, cleanup and residual cost evidence.
- Original source phases: 01E, 03, 04, 05, 08, 10.

### MWP11

- Entry: M365-only MWP14 readiness gate, tenant identity, scoped consent and entitlements; no Azure prerequisite.
- Exit: Role/consent/license evidence, denied escalation and revocation.
- Original source phases: 01E, 03, 04, 05, 08, 10.

### MWP12

- Entry: Verified workload-specific modules and permissions in selected M365 track.
- Exit: Exchange/SPO/Teams results, exact IDs, denial and retention-aware cleanup.
- Original source phases: 03, 04, 05, 08, 10.

### MWP13

- Entry: Only MWP07 Linux/SSH environment slice (LBK12), not Windows remoting; approved SQL Developer image and host.
- Exit: Pinned image, loopback and nonproduction SQL validation; owned cleanup.
- Original source phases: 05.

### MWP14

- Entry: Define preflight/reset policy before mutation; evaluate selected profile gates before execution.
- Exit: After selected work, collect evidence, reset/cleanup and redacted acceptance; no skipped-as-PASS.
- Original source phases: 05.

## Source dependencies and references

All 111 source links preserved in JSON. LBK dependsOn is an ordering prerequisite, including within a package. SBK/CBK references are traceability, not automatically scheduling edges (otherwise circular dependencies may be introduced). Cross-package LBK prerequisites are preserved in the graph; slice-specific dependencies do not require unrelated work. For independent Linux execution MWP07 uses only MWP01/02, and MWP13 requires its LBK12 slice. MWP09 Linux alternative may be selected separately; review actual scheduler and signing requirements before executing. No universal platform equivalence.

## Phase mapping

02 architecture; 03 instructor; 04 student; 05 lab; 06 toolkit; 07 security; 08 cloud; 09 SQL; 10 testing; 11 CI/CD; 12 final acceptance. Original historical 01E references preserved separately, not rescheduled. Final release reviews all selected packages; no skipped branch marked PASS.

## Historical unresolved inventory

369 unknown cells, 44 dependency cells and 41 context-review entries are historical Phase 01C.2 counts, not present-day failures. Phase 01H must review or explicitly defer with evidence and ownership; actual module/runtime evidence remains later work. The 34/33 rule discrepancy remains RECONCILED_REPORTED_LOCAL; additional Restart-Service rule in MWP05 is untested extension. No independent rerun of local artifacts.
