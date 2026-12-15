# SPN-07 — Final offline acceptance / release preparation

Baseline: main 356aab1b696c00b1ba33ce0d99ff2cc0c7c8332a. Version 0.7.0 (preview, not GA). No change to public APIs or artifact schema versions.

| Gate | State |
|---|---|
| SPN-01–06 offline regression on this revision | NOT RUN |
| End-to-end synthetic PBIRS training: 7 decisions, 6 artifacts, checksums, simulated delta, refusal to overwrite, cleanup | NOT RUN |
| GitHub Actions SPN-07 offline gate | NOT RUN |
| Read-only positive PBIRS account and DNS/ADComputer/TCP | Prior operator evidence, SPN-02/03 only |
| Actual negative AD ACL/DNS, TCP timeout/refusal, additional gMSA/computer account, alias/FCI topology | NOT RUN |
| General availability v1.0.0 | NOT APPROVED |

Run using already provisioned pinned test dependencies from SPN-06:

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN07.ps1
```

Expected final line: SPN-07: PASS (synthetic PBIRS scenario, 7 decisions, 6 artifacts, digest, simulated delta, no approval, cleanup; live integration NOT RUN). PSScriptAnalyzer includes new demo and test scripts; review all nonblocking diagnostics. CI runs only offline. No live negative test should be run on production.

For a real integration gate follow [SPN-06 lab](SPN-06-ACCEPTANCE.md). Record exact revision, approved lab scope, test outcomes and read-only identity confirmation without publishing infrastructure data. Any missing coverage remains NOT RUN/INCONCLUSIVE. Prior positive integration evidence does not establish the changed implementation's full integration coverage. v1.0.0 release/tag requires a separate explicit decision with lab evidence and reviewed residual limitations; do not silently waive gates.

Training deliverables: [45-minute lab](TRAINING-LAB.md), [DBA runbook and diagram](PBIRS-RUNBOOK.md), [demo fixture](../Demos/Fixtures/pbirs-scenario.json) and [demo script](../Demos/Invoke-SpnAuditDemo.ps1). No real infrastructure details or credentials included.
