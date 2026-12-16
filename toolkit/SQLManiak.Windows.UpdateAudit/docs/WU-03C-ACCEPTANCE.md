# WU-03C — Patch Baseline & Compliance Engine (preview)

## Policy contract

A baseline is a local UTF-8 (no BOM) JSON object (schema 1, format SQLManiak.Windows.UpdateAudit.Baseline), approved outside the module. Import validates shape, field types, exact scope and intervals, not authorship. ApprovedBy is descriptive metadata, not authenticated approval. Keep policies in controlled storage with change approval/version control; use one baseline per build family/approved target scope. No automatic Microsoft feed or determination of latest updates.

| Field | Contract |
|---|---|
| BaselineId, BaselineVersion | Explicit policy identity/version |
| ApprovedBy, ApprovedUtc | External approver/time; approval at or before ValidFromUtc |
| ValidFromUtc, ValidUntilUtc | Inclusive start, exclusive end; timestamps with explicit UTC offset |
| MaxAgeHours | 1–8760 hours; entire observation interval must be within age window and not in future |
| Targets | Exact RequestedComputerName and ComputerName pairs, case insensitive, no implicit alias resolution |
| BuildNumber, MinimumUBR | Positive integer build family, nonnegative UBR floor; never compare different build families |
| RequiredKB | Explicit KB requirements; each AcceptedReplacementKB lists individually approved equivalent/replacement KB IDs |
| RequireNoRebootSignal | Boolean; whether selected reboot indicators are mandatory |
| Exceptions | Exact Target, RuleId, external ApprovedBy, Reason, EffectiveUtc, ExpiresUtc; intervals within baseline |

Arrays are required even when empty. Unknown/missing fields, duplicate targets, duplicate requirement/replacement IDs and duplicate exception scopes are rejected. Only exact approved mappings are used; no transitive supersedence inference. Policy may be passed as an imported JSON object or a matching PSCustomObject. No change or installation operation.

## Evidence contract

- Target matching uses the requested label if present, otherwise the observed computer name; the separately specified observed name must also match. Neither identifies a physical machine cryptographically. Transport failure/missing scope and stale/future/invalid evidence are Unknown. Extra observed targets are Unknown (outside scope). All declared targets are represented even with an empty collection.
- BuildFloor: compare numeric UBR only for the exact build family, with matching observed OS build, SystemState build, registry build, UBR and FullBuild. Below floor is NonCompliant; a different family or missing/conflicting data is Unknown. A Partial SystemState can still have independently confirmed build evidence.
- KB: only an exact positive QFE ID and ReportedByQFE state (Observed source) satisfies a required KB or directly approved replacement. Missing IDs, ambiguous duplicates and unavailable source are Unknown, not confirmed absence. WUA history and DISM package text/states are not substituted for KB proof. Use a build floor when appropriate for an approved cumulative-update policy; this is not authoritative vulnerability assessment.
- RebootSignal: when required, consistent positive selected signal is NonCompliant against that policy; all five explicitly NotObserved with matching assessment meet the rule. Incomplete/conflicting signals yield Unknown. NoSelectedSignalObserved is not a guarantee no restart is needed.
- Active exception: changes failing/unknown rule to Unknown with original status, expiry, reason and approver retained. Never produces Compliant. Expired exceptions do not affect status. Exception rule IDs: BuildFloor, KB:KBxxxxxxx, RebootSignal (if enabled).
- Aggregate: any unexcepted NonCompliant rule wins; otherwise any Unknown means Unknown; all rules Compliant is Compliant **only relative to the supplied baseline**. Inventory objects are not modified; assessment is a distinct result containing rule rows. Gate failures yield Unknown with a reason and empty Rules. Do not equate this output to complete patch or security compliance.

## Synthetic acceptance

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU03C.ps1
```

Expected final line: WU-03C: PASS. Includes WU-01–03AB plus scope/alias, missing target, approved replacement, QFE empty/error, unrelated WUA/DISM, build floor and family, reboot, exception expiry, freshness, invalid policy and no inventory mutation. The included fixture is **fictional**, deliberately expired outside its test clock, never a production baseline.

## Local smoke (no update actions)

Use an elevated local PowerShell where appropriate for the requested providers. Collect a fresh inventory, inspect the observed build fields, then create a disposable test-only baseline object. For a build-floor-only test, use the actual observed build and UBR as a test floor, with RequiredKB and Exceptions empty and RequireNoRebootSignal false. Evaluate once and expect Compliant if the build evidence is valid; increase the test floor by 1 and expect NonCompliant. Change the build family and expect Unknown. Do not use this intentionally self-referential test as production policy. For production set floor, requirements, expiry, scope and exceptions through independent approval.

Evaluation from a freshly imported WU-03AB snapshot:
```powershell
$snapshot = Import-SqlManiakWindowsUpdateSnapshot -Path 'C:\Audit\before.json'
$baseline = Import-SqlManiakWindowsUpdateBaseline -Path 'C:\Audit\approved-baseline.json'
$result = @(Test-SqlManiakWindowsUpdateCompliance -Inventory $snapshot.Inventory -Baseline $baseline)
$result | Format-Table Target,ComplianceStatus,Reason
$result | ForEach-Object { $_.Rules } | Format-Table RuleId,Status,Reason,Expected,Evidence
```

Real policy evaluation, multi-server/FCI and live patch-cycle tests remain NOT RUN until separately verified. WU-03D will introduce reporting; WU-04 will add further quality gates.

## Operator acceptance — 2026-12-16

- Tested implementation: `804e359790ae2cd9e4d55ee59faa9e687f9c7214`.
- Offline regression WU-01, WU-02A, WU-02B, WU-02C, WU-03AB and WU-03C: PASS; working tree clean.
- Positive local smoke using fresh real inventory and a disposable build-only policy: current floor Compliant / AllRequirementsMet, floor +1 NonCompliant / RequirementFailed, different build family Unknown / IncompleteOrExceptedEvidence. All expected statuses confirmed.
- No real inventory or production policy committed. The disposable baseline is not a security or production patch approval. Production policy evaluation, remote/multi-server and FCI assessment, and real patch-cycle testing remain NOT RUN.
