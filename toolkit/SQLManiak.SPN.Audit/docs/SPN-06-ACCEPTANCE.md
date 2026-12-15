# SPN-06 — Acceptance

Baseline: main 9f4fe0c26689a7f2fa73fd2cbc5c790a89fb5eb2.
Status: IMPLEMENTED — runtime NOT RUN. Module 0.6.0; existing public contract and schema versions unchanged.

| Gate | State |
|---|---|
| SPN-01–05 offline regression | NOT RUN on this revision |
| AST parser and command allowlist | NOT RUN |
| Pester 5.7.1 (provider doubles, negative inputs, artifact boundary) | NOT RUN |
| PSScriptAnalyzer 1.24.0 (all diagnostics, blocking policy) | NOT RUN |
| GitHub Actions offline workflow | NOT RUN |
| Authorized lab: known and missing account, AD permission denial, negative DNS, TCP timeout/refusal | NOT RUN |
| Additional actual AD gMSA/computer account, alias/FCI topology | NOT RUN |

## Offline acceptance

Install the exact dependency versions separately (see README), then run:

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN06.ps1
```

Expected: SPN-01–05 PASS; AST PASS; Pester PASS (13 Windows tests, or 12 + one Windows-specific skip elsewhere); analyzer PASS with diagnostic count and review of any nonblocking warnings; final SPN-06 PASS. Any failure blocks offline acceptance. Do not copy infrastructure identifiers or paths into issue comments; only share aggregate test evidence.
The implementation host has no pwsh; this gate is unverified until operator/CI evidence is recorded.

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
