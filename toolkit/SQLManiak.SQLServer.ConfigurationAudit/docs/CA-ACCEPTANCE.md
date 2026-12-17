# Phase 11 acceptance

- CA-01: inert manifest/import, no provider without explicit live command.
- CA-02: fixed SELECT plus exact read-only DBCC TRACESTATUS, endpoint and database guards, TLS, identity, configured/effective and unknown coverage.
- CA-03: exact approved scoped baseline, freshness/validity, separate fields, physical scope, missing/partial/duplicate input.
- CA-04: same-instance chronology, explicit cross-instance pair, no implicit physical comparability.
- CA-05: versioned snapshot, SHA256, safe artifact path, WhatIf, no overwrite.
- CA-06: HTML CSV JSON, escaped values and advisory compliance/drift.
- CA-07: syntax and query allowlist, synthetic demo and CI. Hosted CI and operator offline acceptance required before merge.

Live integration NOT RUN: actual SQL Server 2016/2019/2022, FCI, permissions, source projection, registry coverage, Query Store database scope, trace status identity and query cost. No live changes, no inferred patch or security approval.
