# WU-03A/B — Snapshot & Comparison (preview)

## Contract

- Export/import a versioned JSON envelope (format version 1), with SHA-256 over the UTF-8 bytes of the exact inner JSON string. It detects corruption, not authenticity; an author can recompute it. No signature, no trust in unverified collection.
- One inventory entry per case-insensitive requested target name (fallback: ComputerName). No automatic DNS/alias resolution. An observed name match is not proof of machine identity, e.g. after replacement.
- Sources and counts are preserved; unknown, failed and not-requested observations are not zero. Unknown schema/status, duplicate targets and malformed counts fail closed.
- Explicit existing local destination directory, absolute JSON path, max 64 MiB envelope, CreateNew, WhatIf; no network calls or update actions. Use trusted local directories, not mapped shares, links or redirected storage. A failed/interrupted write can leave a partial file: importer rejects it; do not overwrite the original.
- Comparison requires matching target and observed names, chronological completed observations, and Observed QFE/DISM on both sides. Exact case-insensitive record IDs; duplicate or incomplete IDs/states withhold the source. FullBuild comparison requires independently observed build in both snapshots (unrelated unknown reboot fields may be present). WUA history is deliberately not treated as installed inventory.
- NewlyObserved / NoLongerObserved are evidence deltas, not installed/uninstalled conclusions. TargetOnlyBefore/After means input scope differs. NoChange means the compared fields match, not that hosts are up to date. No compliance determination, CVE mapping, reboot recommendation, latest KB lookup or cluster-wide inference.
- Treat files as sensitive infrastructure inventory. Use approved local storage; do not commit real snapshots or disclose them in chat. Objects returned by Import are mutable; use freshly imported, unmodified payloads for comparison.

## Acceptance

Run on PowerShell 7.4+ (operator uses PowerShell 7.6.11 Core on Windows):

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Windows.UpdateAudit/Tests/Test-WU03AB.ps1
```

Expected final line: WU-03AB: PASS. Includes WU-01 through WU-02C, synthetic round-trip, tampering, duplicate targets/records, malformed counts, no overwrite, WhatIf, chronology, scope, known build, source failure, and no inferred compliance.

Positive live smoke: collect the same allowed target twice using identical source options; export twice to two unique local paths; import and compare. No installation needed. Record only PASS/FAIL and aggregate statuses; keep raw infrastructure information internal. Real patch-cycle comparison and FCI integration NOT RUN until validated separately.

WU-03C will add independently approved, versioned baselines, requirement evidence, freshness and three-way compliance; WU-03D will cover summary/reporting. Do not equate this stage to compliance.

## Operator acceptance — 2026-12-16

- Tested implementation: `b6d92a5c256a6893c25b256936e6ad369ca67cb5`.
- Offline regression WU-01, WU-02A, WU-02B, WU-02C and WU-03AB: PASS; working tree clean.
- Positive local smoke: two real inventory snapshots exported and imported successfully. QFE, DISM and SystemState FullBuild each returned NoChange; all rows NotAssessed. No raw inventory committed.
- Actual patch-cycle delta, remote snapshot smoke and Windows Server/FCI remain NOT RUN. Compliance evaluation is not part of this acceptance.
