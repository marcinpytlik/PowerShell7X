# WU-04A — Quality & Security Gates (preview)

## Changes

- HTML: absent/blank aggregate CollectionStatus is displayed explicitly as NotReported, not inferred Observed.
- Remote CIM: RequestedComputerName is the session target label, ComputerName comes only from a single observed OS record (CSName). If unavailable it is null; alias or session label is not evidence of physical identity. Local/PowerShell worker identity behavior is unchanged. CIM scope remains caller-owned, OS/QFE only. Positive real CIM regression is not yet verified.
- Remote envelope: reject noninteger protocol/schema versions and null observed record entries as InvalidRemoteResult. Do not copy raw exception detail.

## Offline quality gate

Prerequisites: PowerShell **7.4+ Core on Windows** (recommended 7.6), Pester 5.7.1 and PSScriptAnalyzer 1.24.0 provisioned by operator. The gate does not install dependencies. Check them with:

```powershell
Get-Module -ListAvailable Pester,PSScriptAnalyzer |
    Select-Object Name,Version
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU04A.ps1
```

- Parse every module source and manifest using PowerShell AST. Named command allowlist includes internal functions and reviewed external commands. Dynamic invocations are limited to existing local read/scheduler delegates and fixed worker source. Additional guards review expected WUA COM creation, CIM classes, remote worker, registry read-only opening and file modes; reject selected mutation/scan methods. This is a static regression guard, not a sandbox or proof about all .NET calls, runtime provider behavior or malicious changes.
- Execute WU-01–03D synthetic regressions. They do not contact external systems.
- Run 12 Pester security/quality tests: rejected local/batch input, optional provider dispatch, CIM identity with fake inputs, source failure sanitization, mocked WUA success/failure, malformed remote envelopes, CSV formula mitigation, and explicit local HTML summary. Test doubles are not real integration tests.
- Run analyzer recursively and display every diagnostic with rule/severity/file/line. Error/ParseError and explicit security rules fail gate. Other warnings/information are nonblocking review items, not zero findings or auto-waivers.
- Expected final line: WU-04A: PASS. No skipped Pester cases accepted.

Operator smoke: re-export local HTML using freshly collected data, verify CollectionStatus=NotReported. Previous FCI results relate to the earlier accepted build; remote CIM alias fix requires separate real endpoint verification. Positive PSSession regression on the tightened protocol is recorded below. Do not expose hostname, patch inventory, or policy details.

Next: WU-04B CI and separate WU-04C training/documentation. Real controlled negative tests, failover readiness (out of scope), and actual patch-cycle comparison still not verified.

## Initial operator gate — 2026-12-16

Implementation `b911e26b010eba4cc3cfa3b6e5484b43a0625889`: 10 source AST PASS, WU-01–03D PASS, Pester 12 passed/0 failed/0 skipped/0 inconclusive/0 not run, analyzer PASS with 85 nonblocking diagnostics. Review: 63 positional-parameter information, 11 ShouldProcess warnings (object constructors/test helpers, no OS mutation), 7 plural noun warnings (private/test helpers), 2 BOM warnings (Core-only FCI/HTML sources), 1 trailing whitespace and 1 automatic variable assignment. The latter two are corrected in follow-up; automatic-variable assignment is now blocking. Remaining diagnostics stay visible; count is not a security guarantee. Rerun gate on final head and perform operator smoke before acceptance. No raw operator logs committed.

## Final operator acceptance — 2026-12-16

- Tested follow-up implementation `eb4e0eddae634666aad45187559ba968e351bc61`: AST PASS (10 sources); WU-01–03D PASS; Pester 12 passed, 0 failed/skipped/inconclusive/not run; analyzer PASS, 83 nonblocking diagnostics, 0 blocking. Working tree clean. Automatic-variable and trailing-whitespace diagnostics gone.
- Positive real PSSession collection against Windows PowerShell 5.1: OS/QFE/DISM/WUAHistory Observed; SystemState Partial, aggregate Partial/IncompleteSources. Tightened protocol correctly accepted evidence and preserved uncertainty. No raw inventory committed.
- Local HTML visually verified: CollectionStatus NotReported; optional unrequested providers remain NotRequested. No baseline NotAssessed.
- Live CIM alias fix, detailed controlled negative endpoint tests, actual patch-cycle comparisons and full new-build FCI integration NOT RUN. Failover readiness remains out of scope.
