# Phase 01F.3 — Laboratory Backlog

16 shared infrastructure tasks for Phase 05; 14 P1 and 2 P2. References to SBK and CBK are dependencies/traceability, not duplicate implementations or proof of coverage at runtime. P1 applies to the selected delivery profile, not a requirement to buy cloud services. All tasks PLANNED / NOT_TESTED. Before mutation require approved profile, scope, identity and reset plan; no production targets. Dependencies are design/work-package prerequisites, not authorization or automatic execution. LBK15 and LBK16 are cross-cutting gates: define before provisioning, complete evidence after relevant setup. Optional extension profiles need Phase 02 mapping; no upstream lab IDs assigned to LBK12/13. No new infrastructure or licenses in Phase 01F.

| ID | Task | Priority | Profiles | Prerequisite tasks |
|---|---|---|---|---|
| LBK01 | Host Readiness & Virtualization | P1 | LAB-CORE, LAB-WINDOWS, LAB-CROSSPLATFORM | None |
| LBK02 | PowerShell & Module Baseline | P1 | LAB-CORE, LAB-WINDOWS, LAB-CROSSPLATFORM, LAB-CLOUD | LBK01 |
| LBK03 | Windows VM Provisioning | P1 | LAB-WINDOWS | LBK01, LBK04 |
| LBK04 | Isolated Network & Addressing | P1 | LAB-WINDOWS | LBK01 |
| LBK05 | Active Directory & DNS | P1 | LAB-WINDOWS | LBK03, LBK02 |
| LBK06 | DHCP Configuration | P1 | LAB-WINDOWS | LBK04, LBK05 |
| LBK07 | Synthetic Directory Data | P1 | LAB-WINDOWS | LBK05 |
| LBK08 | IIS & SMB Services | P1 | LAB-WINDOWS | LBK03, LBK05 |
| LBK09 | WinRM & Remote Administration | P1 | LAB-WINDOWS | LBK05, LBK02 |
| LBK10 | Code Signing & Certificates | P1 | LAB-WINDOWS | LBK03, LBK02 |
| LBK11 | Laboratory Fixtures | P1 | LAB-CORE, LAB-WINDOWS, LAB-CROSSPLATFORM, LAB-CLOUD | LBK02 |
| LBK12 | Linux & SSH Environment | P2 | LAB-CROSSPLATFORM | LBK01, LBK02 |
| LBK13 | Docker & SQL Server Environment | P2 | LAB-CROSSPLATFORM | LBK12 |
| LBK14 | Azure & Microsoft 365 Readiness | P1 | LAB-CLOUD | LBK02, LBK11 |
| LBK15 | Environment Reset & Recovery | P1 | LAB-CORE, LAB-WINDOWS, LAB-CROSSPLATFORM, LAB-CLOUD | LBK11 |
| LBK16 | Preflight & Acceptance Tests | P1 | LAB-CORE, LAB-WINDOWS, LAB-CROSSPLATFORM, LAB-CLOUD | LBK01, LBK02, LBK11, LBK15 |

## LBK01 — Host Readiness & Virtualization

- Source labs: L01, L02, L03A, L03B, L04, L05, L06, L07, L08, L09, L10, L11.
- Security references: None directly assigned.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Measure host resources and verify supported virtualization/OS, guest entitlements, console access and disk reserve; reject insufficient capacity.
- Cleanup: Read-only capacity report and approved host plan; no host configuration changes.
- Partial offline alternative: Use local fixtures or instructor demonstration.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK02 — PowerShell & Module Baseline

- Source labs: L01, L02, L03A, L03B, L04, L05, L06, L07, L08, L09, L10, L11.
- Security references: None directly assigned.
- Cloud references: CBK01, CBK02, CBK15, CBK21, CBK25.
- Acceptance / denial gate: Pin reviewed engine, modules and dependencies; check command origins and supported host; separate explicit 5.1 legacy tasks; reject mismatch.
- Cleanup: Remove only lab-owned staging; no global module uninstall.
- Partial offline alternative: Compare synthetic module manifests.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK03 — Windows VM Provisioning

- Source labs: L01, L02, L03A, L03B, L04, L05, L06, L07, L08, L11.
- Security references: None directly assigned.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Create three approved disposable VMs from licensed images; verify identity, OS, sizing and console; reject unrelated host or VM.
- Cleanup: Remove only inventoried lab VMs/disks after approval; retain baseline evidence.
- Partial offline alternative: Instructor demonstrates VM topology.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK04 — Isolated Network & Addressing

- Source labs: L01, L02, L03A, L03B, L04, L05, L06, L07, L08, L11.
- Security references: SBK02.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Verify private switch, no production bridge/gateway, collision-free addresses and denied external connectivity; test console recovery before network changes.
- Cleanup: Restore lab NIC settings and remove only owned switch after dependent VMs are removed.
- Partial offline alternative: Review synthetic topology and address plan.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK05 — Active Directory & DNS

- Source labs: L01, L02, L03A, L03B, L04, L05, L06, L07, L08, L11.
- Security references: SBK02, SBK12.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Verify disposable psx.test domain, DNS, time and member secure channels; scoped identity and denied unauthorized operation.
- Cleanup: Remove scoped objects or rebuild coordinated domain; no independent DC rollback assumption.
- Partial offline alternative: Use synthetic directory and DNS records.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK06 — DHCP Configuration

- Source labs: L03A.
- Security references: None directly assigned.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Verify DHCP service only on private network, scope .100–.149 and exclusions; reject external bridge; verify scope query.
- Cleanup: Remove lab scope/leases only; stop service before network teardown.
- Partial offline alternative: Synthetic DHCP scope inventory.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK07 — Synthetic Directory Data

- Source labs: L02, L03A, L03B, L04, L06, L07, L11.
- Security references: SBK05, SBK08, SBK20.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Generate unique lab OU, users and groups; validate IT/Marketing datasets and scoped writes; reject production objects.
- Cleanup: Restore recorded attributes and remove only owned synthetic objects.
- Partial offline alternative: Use synthetic CSV/JSON objects.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK08 — IIS & SMB Services

- Source labs: L02, L04, L08, L11.
- Security references: SBK06.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Provision approved IIS test site and scoped SMB share on member server; verify ACL and denied access; no admin share dependency.
- Cleanup: Remove owned site/share/files, restore changed features only if safe.
- Partial offline alternative: Review synthetic site/share metadata.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK09 — WinRM & Remote Administration

- Source labs: L05, L07, L08, L11.
- Security references: SBK07, SBK10, SBK11, SBK12, SBK18, SBK19.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Verify endpoint identity, Kerberos/WSMan, constrained scope, bounded jobs and trusted scheduled tasks; reject unknown targets; demonstrate second-hop boundary.
- Cleanup: Stop jobs, remove lab tasks/sessions and restore endpoint, firewall and service baseline.
- Partial offline alternative: Inspect synthetic session/job results; no live auth claim.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK10 — Code Signing & Certificates

- Source labs: L03A, L07.
- Security references: SBK03, SBK09.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Verify lab certificate trust and Authenticode signature; reject tampered script; optional AD CS separate and validated; no export of private keys.
- Cleanup: Remove only lab-owned certificates/trust entries and restore policy.
- Partial offline alternative: Inspect synthetic certificate and signature metadata.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK11 — Laboratory Fixtures

- Source labs: L01, L02, L03A, L03B, L04, L05, L06, L07, L08, L09, L10, L11.
- Security references: SBK01, SBK04, SBK10, SBK20.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Inventory required Allfiles assets, review provenance, create safe fixtures and portable roots; verify ownership, hashes, no literal secrets; reject path escape.
- Cleanup: Remove run-owned fixture root and transcripts under approved retention.
- Partial offline alternative: Use supplied synthetic fixtures once implemented.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK12 — Linux & SSH Environment

- Source labs: Extension candidate; Phase 02 mapping pending.
- Security references: None directly assigned.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Validate supported x64 Linux, PS7.6 and SSH host key/identity; restrict lab network and reject unknown host.
- Cleanup: Remove lab sessions/keys and owned VM only.
- Partial offline alternative: Local cross-platform fixtures; extension mapping deferred to Phase 02.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK13 — Docker & SQL Server Environment

- Source labs: Extension candidate; Phase 02 mapping pending.
- Security references: None directly assigned.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Verify supported Linux container host, nonproduction SQL Developer terms, pinned digest, loopback binding, resource limits and synthetic secrets; reject public exposure.
- Cleanup: Remove only approved lab containers/networks/volumes; no global prune.
- Partial offline alternative: Synthetic SQL metadata; extension mapping deferred to Phase 02.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK14 — Azure & Microsoft 365 Readiness

- Source labs: L09, L10.
- Security references: SBK13, SBK14, SBK15, SBK16, SBK17.
- Cloud references: CBK01, CBK02, CBK03, CBK04, CBK05, CBK06, CBK07, CBK08, CBK09, CBK10, CBK11, CBK12, CBK13, CBK14, CBK15, CBK16, CBK17, CBK18, CBK19, CBK20, CBK21, CBK22, CBK23, CBK24, CBK25, CBK26, CBK27, CBK28.
- Acceptance / denial gate: Independently gate Azure and M365 by approved scope, actual permissions, license/service plans, budget and private access; reject wrong tenant, insufficient entitlement or unapproved spending.
- Cleanup: Apply existing CBK cleanup and grant revocation; verify residual costs/retention; no automatic purchase.
- Partial offline alternative: Use existing CBK offline alternatives; no live authorization claim.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK15 — Environment Reset & Recovery

- Source labs: L01, L02, L03A, L03B, L04, L05, L06, L07, L08, L09, L10, L11.
- Security references: None directly assigned.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Require profile-specific reset runbook before any mutating lab; verify ownership and baseline, test recovery of selected profile after provisioning; coordinated domain rebuild and retention-aware cloud cleanup.
- Cleanup: Stop sessions/jobs; record residuals and verify baseline health; do not delete shared resources.
- Partial offline alternative: Simulate reset decision and ownership checks.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## LBK16 — Preflight & Acceptance Tests

- Source labs: L01, L02, L03A, L03B, L04, L05, L06, L07, L08, L09, L10, L11.
- Security references: None directly assigned.
- Cloud references: None directly assigned.
- Acceptance / denial gate: Before provisioning verify relevant readiness gates; after selected profile setup record actual versions, resource observations, positive and denial tests and cleanup evidence; fail closed when unknown.
- Cleanup: Verify cleanup evidence and retain redacted acceptance report; no fabricated PASS.
- Partial offline alternative: Run structural/fixture tests separately from live tests.
- Owner: Instructor; target Phase 05; PLANNED, NOT_TESTED.

## Delivery order

Define reset and preflight policies up front. Start LBK01, then LBK02 and LBK04; provision LBK03 after private network approval. Follow task prerequisites for role setup; execute only selected branches. LAB-CORE does not require the Windows or cloud branches; LAB-CROSSPLATFORM and LAB-CLOUD are independent add-ons. Finalize LBK15/LBK16 evidence for the selected profile, without marking skipped branches as PASS. Actual VM sizing, image and module versions, Allfiles review, entitlement and isolation tests remain Phase 05 deliverables.
