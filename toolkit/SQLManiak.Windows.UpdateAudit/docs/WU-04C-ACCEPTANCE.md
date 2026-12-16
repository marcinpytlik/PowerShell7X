# WU-04C — Documentation, Deployment & Training

Candidate 1.0.0-preview; no public API or live collection changes. Base WU-04B had positive local and hosted offline gate, not a production certification.

## Deliverables

- ADMIN-RUNBOOK-PL.md and SQLManiak_Windows_UpdateAudit_Podrecznik_Administratora.docx: install/import, permissions, local and remote collection, batch, snapshot, baseline, FCI, HTML, operational and deployment checks.
- TRAINING-LAB-PL.md and isolated synthetic demo with historical evaluation time, fictional KB, missing node and safe export.
- CHANGELOG.md, preview manifest and CI gate.

## Offline acceptance

From repository root, on Windows PowerShell 7.4+ Core with Desktop 5.1 and approved Pester 5.7.1 / PSScriptAnalyzer 1.24.0:

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU04C.ps1
```

Expected: WU-01–04B PASS (12 Pester tests, no failures or skips); WU-04C PASS. Nonblocking analyzer diagnostics remain visible. Inspect generated synthetic demo HTML and Word handbook separately. Confirm GitHub Actions successful for the proposed head before merge. Record local test version and outcome; do not attach real inventory.

## Explicitly out of scope

Live integration is not run by this gate. Prior positive local/PSSession and operator-confirmed FCI observations are not evidence of full topology, failover readiness, negative live matrix, CIM alias fix validation or a real patch installation cycle. Production policy, permissions, retention and adoption require separate operator approval. Do not tag or publish a release until local and hosted gates are accepted.
