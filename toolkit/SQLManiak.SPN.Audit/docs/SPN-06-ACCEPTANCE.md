# SPN-06 — Acceptance

Baseline: main 9f4fe0c26689a7f2fa73fd2cbc5c790a89fb5eb2.
Status: OFFLINE VERIFIED — 2026-12-15. Live lab remains NOT RUN. Module 0.6.0; existing public contract and schema versions unchanged.

| Gate | State |
|---|---|
| SPN-01–05 offline regression | PASS |
| AST parser and command allowlist | PASS (19 sources) |
| Pester 5.7.1 (provider doubles, negative inputs, artifact boundary) | PASS (13/13) |
| PSScriptAnalyzer 1.24.0 (all diagnostics, blocking policy) | PASS (25 nonblocking diagnostics reviewed) |
| GitHub Actions offline workflow | PASS (run 49656614175, tested revision) |
| Authorized lab: known and missing account, AD permission denial, negative DNS, TCP timeout/refusal | NOT RUN |
| Additional actual AD gMSA/computer account, alias/FCI topology | NOT RUN |

## Offline acceptance

Install the exact dependency versions separately (see README), then run:

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN06.ps1
```

Expected: SPN-01–05 PASS; AST PASS; Pester PASS (13 Windows tests, or 12 + one Windows-specific skip elsewhere); analyzer PASS with diagnostic count and review of any nonblocking warnings; final SPN-06 PASS. Any failure blocks offline acceptance. Do not copy infrastructure identifiers or paths into issue comments; only share aggregate test evidence.
### Operator and CI evidence (2026-12-15)

Tested implementation commit: `d375065f2bcf954f48ecb04c8c78fe1f42364364`. Operator ran PowerShell 7.6.11 Core on Windows 10.0.26300 (Win32NT). Working tree clean. Synthetic offline results only; local paths and infrastructure details omitted.

```text
SPN-01: PASS (19 fixtures, manifest, exports, pipeline)
SPN-02: PASS (offline inventory, delegation, duplicate candidates, unknown states)
SPN-03: PASS (inert defaults, strict endpoint, synthetic DNS/AD/TCP/CMDB evidence, exact correlation)
SPN-04: PASS (manual evidence, freshness, scope, conflicts, no automatic approval)
SPN-05: PASS (HTML/CSV/JSON, safe export, snapshots, advisory change packet, cleanup)
SPN-06 AST: PASS (19 module source files)
Pester v5.7.1: 13 passed, 0 failed, 0 skipped, 0 inconclusive, 0 not run (3.66s)
SPN-06 Pester: PASS (13 passed, 0 skipped)
SPN-06 PSScriptAnalyzer: PASS (25 nonblocking diagnostics for review)
SPN-06: PASS (offline regression, AST, Pester, analyzer policy; live integration NOT RUN)
```

WhatIf messages observed for report and snapshot; tests assert no file was created. GitHub Actions [run 49656614175](https://github.com/marcinpytlik/PowerShell7X/actions/runs/49656614175), retrieved for the tested commit, returned success; the offline quality gate step also returned success. The post-test changes are documentation only.

### Review of 25 nonblocking analyzer diagnostics

| Rule | Count / severity | Review disposition |
|---|---|---|
| PSUseShouldProcessForStateChangingFunctions | 3 Warning | New-SpnEvidenceObservation and New-SpnInventorySnapshot construct in-memory objects; New-TestReview in Test-SPN04 constructs synthetic data. No external mutation in these functions. No ShouldProcess required for object creation alone. |
| PSUseBOMForUnicodeEncodedFile | 1 Warning | Export-SqlManiakSpnReport.ps1 contains intentional Unicode full-width formula prefixes. UTF-8 source works in the supported PowerShell 7.6+ runtime; Windows PowerShell 5.1 is not supported. Preserve the characters and current encoding. |
| PSUseDeclaredVarsMoreThanAssignments | 1 Warning | Security.Tests.ps1 line 121 assigns rows in BeforeAll; these are consumed in subsequent It blocks. Static analysis does not follow this Pester lifecycle; all 13 cases pass. |
| PSAvoidUsingPositionalParameters | 20 Information | Test-SPN04.ps1 uses positional test-helper arguments. Readability debt only in test code; no security or runtime failure observed. Named arguments can be adopted in a later cleanup. |

No error/parse-error or selected blocking security rule reported. All findings are retained in analyzer output, not suppressed or claimed absent. Accepted for this offline gate; not a security certification.

## Authorized isolated Windows AD lab — separately

Do not use production for deliberately negative ACL or DNS/TCP tests. The lab administrator prepares and documents test fixtures independently (no setup or mutation by this module). Use a read-only identity, exact DC and lab search bases, a known account with visible SPN, a distinct absent name, a distinct restricted account whose read produces an explicit PermissionDenied category, an approved negative FQDN on an approved DNS resolver, and one approved literal IP/port configured to drop or refuse connections. Do not assume a hidden object is explicit ACL denial. Run the lab twice with independently prepared TCP outcomes if possible. No blanket domain scan, no secrets, no firewall/ACL modification by the test. The lab script stops if a prerequisite/outcome does not match; a skipped or unobservable scenario remains NOT RUN/INCONCLUSIVE.

```powershell
# Fictitious placeholders only. Replace every value with approved lab values.
$lab = @{
    RunAuthorizedLab = $true
    Server = 'dc.example.test'
    SearchBase = 'OU=Lab,DC=example,DC=test'
    KnownAccount = 'svc-lab'
    MissingAccount = 'svc-lab-absent'
    DeniedAccount = 'svc-lab-restricted'
    DeniedSearchBase = 'OU=Restricted,DC=example,DC=test'
    MissingDnsFqdn = 'absent.example.test'
    DnsServer = '192.0.2.53'
    TcpHostLabel = 'lab-node.example.test'
    TcpIPAddress = '192.0.2.30'
    TcpPort = 1520
    ExpectedTcpOutcome = 'Timeout'
}
./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN06Lab.ps1 @lab
```

Record only sanitized per-case statuses, OS/PowerShell version, tested commit, and confirmation of read-only authorization. An explicit ACL failure may be hard to reproduce (AD can hide objects or attributes); do not change production permissions to make a test pass. Other account types, alias/FCI topology and scoped duplicates require independently prepared positive/negative observations and separate evidence. SPN-02/03 prior positive reports do not establish these new cases. Mocked Pester tests are not live evidence.

## Limitations

The allowlist inspects static PowerShell commands, not arbitrary .NET behavior or external provider implementation. PSScriptAnalyzer is not a security certification. Export validation is best effort, not a race-proof sandbox; operator must use an access-controlled directory on local storage. JSON is not authenticated, and supplied objects/references are not a trust boundary: never pass arbitrary objects or credentials, or publish production artifacts. A change packet is advisory only.
