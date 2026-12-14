# Phase 01G.1 — Consolidated modernization backlog

98 tracked source records grouped into 14 proposed work packages. One primary package per source entry; cross-package dependencies and delivery sequencing are deferred to 01G.2. Priority is provisional maximum source priority (P1 wins); source priorities remain unchanged. All packages PLANNED / NOT_TESTED. The embedded source records retain full original requirements; grouping does not waive individual validation, permissions, gates, cleanup or costs. Cloud live tracks optional, independent, and approval-gated. No automatic execution.

## Compatibility reconciliation

The tracked replacement-rules.json contains 34 rules (7 P1, 27 P2), while accepted historical Phase 01C.2d reported 33 generated proposals (7 P1, 26 P2). Rules are keyed by lowercase command plus platform; generated items use source catalog key plus platform. These are not necessarily one-to-one. The generated artifact is not tracked. Local user-reported comparison on 2026-12-14 confirmed 33 unique generated keys, all matched, and one additional rule: `restart-service|PS76_LINUX`. Current and historical rules SHA256 matched. The historical source catalog and matrix both returned zero effective-name matches for Restart-Service. Retain the additional rule in MWP05 as an untested extension, not an omitted generated proposal. Evidence recorded in the JSON; original local artifacts not independently inspected by the assistant. Historical 369 unknown cells, 44 dependency cells and 41 context-review entries remain separate review obligations, not completed migrations. No claim that these historical counts represent the later reconciled matrix. Rule/proposal count discrepancy reconciled from reported local evidence; historical unresolved inventory remains a separate review obligation.

| Package | Scope | Source entries | Provisional priority |
|---|---|---:|---|
| MWP01 — Host, engine and trusted module baseline | Host readiness, reviewed packages and explicit engine/module compatibility. | 7 | P1 |
| MWP02 — Local fixtures, data and safe scripting | Portable fixture roots, transcription, report viewing and disposable credentials. | 5 | P1 |
| MWP03 — Windows infrastructure and network isolation | Disposable VMs, private network, AD DNS and DHCP baseline. | 5 | P1 |
| MWP04 — Scoped directory administration | Synthetic AD objects and bounded attribute updates; Windows endpoint for Linux callers. | 7 | P1 |
| MWP05 — Windows services and inventory | IIS/SMB, event logs, service control and firewall inspection; platform-specific alternatives. | 11 | P1 |
| MWP06 — CIM and WMI migration | Validate query, methods, properties and authentication, not mechanical substitution. | 9 | P1 |
| MWP07 — Remoting and endpoint security | WinRM, second hop, bounded remote jobs and Linux SSH alternative. | 7 | P1 |
| MWP08 — Signing and execution policy | Read-only certificate inventory, signing trust and platform-specific execution semantics. | 4 | P1 |
| MWP09 — Scheduling and job lifecycle | Modern scheduled tasks, explicit identity, action, output and cleanup; Linux scheduling alternatives. | 9 | P1 |
| MWP10 — Azure scope, identity and lifecycle | Independent optional Azure track; budget, scoped access, private network and cleanup. | 12 | P1 |
| MWP11 — Microsoft 365 identity and licensing | Independent optional M365 track; consent, tenant identity, scoped roles and entitlements. | 10 | P1 |
| MWP12 — Microsoft 365 workload administration | Exchange, SPO and Teams operations with platform-specific dependencies and retention-aware cleanup. | 8 | P1 |
| MWP13 — SQL Server container extension | Nonproduction SQL Developer, pinned image and isolated container lifecycle. | 1 | P2 |
| MWP14 — Environment readiness, recovery and acceptance | Profile-specific readiness, reset and evidence; cloud gate shared but tracks independent. | 3 | P1 |

## Traceability

See [matrix](TRACEABILITY-MATRIX.md) and [full source records](consolidated-backlog.json). Cross-package source references (e.g. CBK securityTask and LBK dependencies) remain intact in embedded records. No deduplication by deletion. A package is a planning grouping, not a single executable task or proof of closure.
