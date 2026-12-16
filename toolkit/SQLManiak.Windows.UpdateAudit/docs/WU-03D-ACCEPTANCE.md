# WU-03D — HTML reporting & declared FCI comparison (preview)

## Scope and evidence

- No cluster discovery, SQL connection, target scanning, session creation, patch installation, restart or failover. Inputs are existing schema-1 inventory and operator-declared FCI group(s).
- Each group is a PSCustomObject with ClusterName and Nodes array; each node has exact RequestedComputerName (as collected) and ComputerName (expected observed physical Windows name). 2–16 nodes per group, no duplicate labels or physical names. The group is asserted by the operator, not validated WSFC membership. Do not use virtual SQL/FCI names as physical node identities.
- Compare every unordered pair. Each pair gets a Pair/NotComparable row if either member is absent, unconfirmed, stale/future or its entire observation interval with the other node exceeds MaxComparisonSpanMinutes (default 60). MaxAgeHours defaults to 24. Otherwise produce FullBuild, QFE, DISM and RebootSignal rows.
- FullBuild requires corroborated OS/SystemState/registry build and UBR. QFE/DISM require same confirmed build family and both sources Observed. Compare exact case-insensitive IDs and states; duplicate/missing IDs or states withhold source comparison. OnlyOnA/OnlyOnB and StateDifferences describe observations, not proof of installation/removal. A different build family is itself a FullBuild difference, not a basis for numeric UBR or package comparison.
- RebootSignal compares the positively corroborated selected-signal assessment, not individual file rename entries or readiness. Unknown/conflicting signals yield NotComparable. SameObserved is not compliance, FCI validation or permission to restart/fail over. No WUA history-as-installation comparison.
- FCI results are NotAssessed for compliance. Independent baseline evaluation (WU-03C) may be included in the report.
- HTML uses one supplied inventory, computes optional baseline and FCI results at the same AsOfUtc. Optional supplied snapshot-delta rows are displayed separately and are not independently associated or verified against the inventory. No default baseline, no automatic approval.
- Standalone English-labelled HTML: inventory, source coverage, compliance summary and rule details, declared FCI pair results, optional before/after delta, selected source-record fields. All variable text HTML-encoded, static CSS, restrictive CSP, no scripting or external resources.
- Absolute local existing-directory HTML path, no overwrite (CreateNew), WhatIf, size limit 64 MiB. File may contain sensitive host/patch information; use approved local folders, not shares, links or redirected storage. A failed/interrupted write may leave a partial HTML file. No real snapshots or reports belong in a public repo.

## Offline acceptance

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU03D.ps1
```

Expected last line: WU-03D: PASS. Includes WU-01–03C and synthetic scope, pair comparison, age/span, source failures, build-family guard, encoded HTML, WhatIf, no overwrite and empty inventory.

## Operator usage

```powershell
# Example declarations ONLY — replace with authorized physical targets.
$group = [pscustomobject]@{
    ClusterName = 'SQL-FCI-LAB'
    Nodes = @(
        [pscustomobject]@{ RequestedComputerName='node1.example.test'; ComputerName='NODE1' }
        [pscustomobject]@{ RequestedComputerName='node2.example.test'; ComputerName='NODE2' }
    )
}

# Existing inventory from a trusted collection (or snapshot.Inventory):
Compare-SqlManiakWindowsUpdateFciNode -Inventory $inventory -Group $group |
    Format-Table NodeA,NodeB,Source,ComparisonStatus,Reason -AutoSize

# Approved policy is optional; omit Baseline to report NotAssessed.
Export-SqlManiakWindowsUpdateHtmlReport -Inventory $inventory -FciGroup @($group) `
    -Path 'C:\Audit\WindowsUpdateAudit.html'
```

Smoke: collect fresh local observations and export a unique HTML file outside the repository. Open locally and verify coverage/data are legible, no baseline defaults to NotAssessed. Optionally declare a fictional second node (without contacting it): NotComparable/TargetNotCollected is expected. Use synthetic data for positive pair comparisons unless actual FCI nodes are explicitly authorized and collected. Record only outcomes, do not paste/upload the real report. Detailed real FCI integration matrix, failover validation (out of scope) and real patch-cycle comparison require separate evidence.

WU-04 will extend quality/security gates and training material.

## Operator acceptance — 2026-12-16

- Tested implementation: `c50a610b01731525a3500b23617599f11fef56df`.
- Offline regression WU-01 through WU-03D: PASS; working tree clean.
- Positive local smoke: real HTML report generated and opened; visual confirmation of inventory/source coverage, with baseline correctly NotAssessed. Local CollectionStatus may be blank because the field is not supplied; make this explicit in WU-04.
- Operator confirmed operation on a real cluster and explicitly authorized merge. No topology, detailed pair output or real infrastructure reports committed. Detailed FCI matrix and missing-node live scenario not independently verified; missing-node behavior covered by synthetic test. Failover validation (out of scope) and actual patch-cycle comparison NOT RUN.
