# SPN-07 — Final offline acceptance / release preparation

Baseline: main 356aab1b696c00b1ba33ce0d99ff2cc0c7c8332a. Version 0.7.0 (preview, not GA). Status: OFFLINE VERIFIED 2026-12-15. No change to public APIs or artifact schema versions.

| Gate | State |
|---|---|
| SPN-01–06 offline regression on this revision | PASS |
| End-to-end synthetic PBIRS training: 7 decisions, 6 artifacts, checksums, simulated delta, refusal to overwrite, cleanup | PASS |
| GitHub Actions SPN-07 offline gate | PASS (run 49659060876 on tested revision) |
| Read-only positive PBIRS account and DNS/ADComputer/TCP | Prior operator evidence, SPN-02/03 only |
| Actual negative AD ACL/DNS, TCP timeout/refusal, additional gMSA/computer account, alias/FCI topology | NOT RUN |
| General availability v1.0.0 | NOT APPROVED |

Run using already provisioned pinned test dependencies from SPN-06:

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN07.ps1
```

Expected final line: SPN-07: PASS (synthetic PBIRS scenario, 7 decisions, 6 artifacts, digest, simulated delta, no approval, cleanup; live integration NOT RUN). PSScriptAnalyzer includes new demo and test scripts; review all nonblocking diagnostics. CI runs only offline. No live negative test should be run on production.

## Operator and CI evidence (2026-12-15)

Tested implementation commit: `6c072253bc379c9d9370cde4974391a01eab1ca4`. Operator ran PowerShell 7.6.11 Core on Windows 10.0.26300 (Win32NT). Working tree clean. Aggregate results only; local paths and infrastructure details omitted.

```text
SPN-01: PASS (19 fixtures, manifest, exports, pipeline)
SPN-02: PASS (offline inventory, delegation, duplicate candidates, unknown states)
SPN-03: PASS (inert defaults, strict endpoint, synthetic DNS/AD/TCP/CMDB evidence, exact correlation)
SPN-04: PASS (manual evidence, freshness, scope, conflicts, no automatic approval)
SPN-05: PASS (HTML/CSV/JSON, safe export, snapshots, advisory change packet, cleanup)
SPN-06 AST: PASS (19 module source files)
Pester v5.7.1: 13 passed, 0 failed, 0 skipped, 0 inconclusive, 0 not run (2.52s)
SPN-06 Pester: PASS (13 passed, 0 skipped)
SPN-06 PSScriptAnalyzer: PASS (25 nonblocking diagnostics for review)
SPN-06: PASS (offline regression, AST, Pester, analyzer policy; live integration NOT RUN)
SPN-07: PASS (synthetic PBIRS scenario, 7 decisions, 6 artifacts, digest, simulated delta, no approval, cleanup; live integration NOT RUN)
```

WhatIf messages observed for report and snapshot; tests assert no file was created. SPN-07 verifies 2 KEEP, 4 INVESTIGATE, 1 REMOVE-CANDIDATE, one scoped duplicate, refusal to overwrite, six valid artifact hashes and simulated before/after delta. No real AD change or live probe was performed.

PSScriptAnalyzer: same 25 nonblocking diagnostics as SPN-06 (5 warning, 20 information); reviewed against the [SPN-06 dispositions](SPN-06-ACCEPTANCE.md), no new diagnostics reported. No rule suppression or change in blocking policy. GitHub Actions [run 49659060876](https://github.com/marcinpytlik/PowerShell7X/actions/runs/49659060876), retrieved for the tested commit, returned success; offline gate step success. Post-test changes are documentation only.

## Remaining integration and GA gate

For a real integration gate follow [SPN-06 lab](SPN-06-ACCEPTANCE.md). Record exact revision, approved lab scope, test outcomes and read-only identity confirmation without publishing infrastructure data. Any missing coverage remains NOT RUN/INCONCLUSIVE. Prior positive integration evidence does not establish the changed implementation's full integration coverage. v1.0.0 release/tag requires a separate explicit decision with lab evidence and reviewed residual limitations; do not silently waive gates.

Training deliverables: [45-minute lab](TRAINING-LAB.md), [DBA runbook and diagram](PBIRS-RUNBOOK.md), [demo fixture](../Demos/Fixtures/pbirs-scenario.json) and [demo script](../Demos/Invoke-SpnAuditDemo.ps1). No real infrastructure details or credentials included.
