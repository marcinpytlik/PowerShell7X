# WU-04B — GitHub Actions & Continuous Integration

## Workflow contract

Workflow: `.github/workflows/windows-update-audit-quality.yml`.
- Hosted Windows runner, PowerShell 7.4+ Core required; fail instead of silently lowering the module requirement. Windows PowerShell 5.1 Desktop parser checks three fixed worker-related sources without invoking them. This is syntax compatibility, not worker runtime or remoting compatibility.
- Events: pull requests targeting main touching this toolkit or workflow; matching pushes to main; manual dispatch (workflow_dispatch). Concurrent runs with the same workflow/event/ref are cancelled in favor of a newer run. Paths scope deliberately does not cover unrelated modules.
- Read-only repository contents permission, immutable checkout commit (actions/checkout v7.0.1, commit 3d3c42e5aac5ba805825da76410c181273ba90b1), no persisted checkout credentials, GitHub-hosted runner (not a domain-connected self-hosted runner), no pull_request_target, secrets, deployment, actual remote/cluster tests or production data artifacts. Dependency setup needs public PSGallery access.
- Exact dependency versions Pester 5.7.1 and PSScriptAnalyzer 1.24.0 installed into runner's current-user scope. Version pinning is not package-content attestation; user/operator remains responsible for dependency trust. No dependency installation inside local test gate.
- 20-minute job limit. Missing runtime/dependency, syntax, regression, Pester or blocking analyzer failure fails job. Nonblocking analyzer diagnostics remain visible in console log. No automatic merge or branch protection changes. Path-filtered jobs should not be made an unconditional required check for unrelated PRs without an always-running gate strategy.

GitHub references:
- [Workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)
- [Checkout release](https://github.com/actions/checkout/releases/tag/v7.0.1)
- [Pinned checkout commit](https://github.com/actions/checkout/commit/3d3c42e5aac5ba805825da76410c181273ba90b1)

## Local acceptance

Operator prerequisites: Windows, PowerShell 7.4+ Core, Windows PowerShell 5.1 Desktop, Pester 5.7.1 and PSScriptAnalyzer 1.24.0.

```powershell
pwsh -NoProfile -NonInteractive -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU04B.ps1
```

Expected:
- WU-04B Desktop syntax: PASS (3 worker-related sources; no execution).
- WU-04A AST, WU-01 through WU-03D, Pester (12 cases), analyzer and WU-04A gates PASS.
- WU-04B: PASS (Desktop worker syntax and offline quality; live integration NOT RUN).

## Hosted acceptance

Open repository Actions or the PR Checks tab and select Windows Update Audit offline quality. Verify the run is associated with the expected commit/PR, its single offline job succeeds, exact dependency versions are logged, and final WU-04B line is present. A queued, skipped, missing or cancelled run is NOT PASS. First manual dispatch might be unavailable until workflow is present on the default branch. If it is not triggered on the PR, record the reason; do not infer a hosted PASS from local success. On main verify push run; manual dispatch as needed. Do not change repo settings or branch protection without separate approval.

Hosted runner infrastructure/PSGallery access are not guaranteed. The gate is offline with respect to Windows Update and production systems; setup does use network for checkout and dependency installation. No CI validation of actual Windows patch cycle, AD, SQL Server FCI, CIM alias integration, remoting, or failover readiness.

## Operator and hosted acceptance — 2026-12-16

- Tested implementation `e890c9f5791bb06eeb0669ebf8d74eb7dd0f0842`. Local PowerShell 7.6.11: Desktop syntax PASS (3 sources), AST PASS (10), WU-01–03D PASS, Pester 12 passed/0 failed/0 skipped, analyzer PASS 83 nonblocking diagnostics, WU-04B PASS; clean working tree.
- Hosted pull_request run [49729598727](https://github.com/marcinpytlik/PowerShell7X/actions/runs/49729598727), job `153192294125`: completed/success, all steps successful. Verified decoded job log: Core 7.6.10, Pester 5.7.1, PSScriptAnalyzer 1.24.0, Desktop syntax PASS, AST PASS, 12 Pester passed, 83 nonblocking diagnostics, WU-04B PASS. No live integration inferred.
- This acceptance update changes documentation only, not the tested workflow or gate. Post-merge push and manual dispatch are separate event checks; not yet verified by this record. No branch protection changed.
