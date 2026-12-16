# Phase 10 acceptance

- HC-01: inert import, manifest, no provider without explicit live command.
- HC-02: fixed queries; integrated security and verified TLS; endpoint and identity validation; visible-only evidence.
- HC-03: positive findings, missing and stale evidence, manual review boundary, no readiness.
- HC-04: before/after same scope, chronology, node drift, missing keys, state changes.
- HC-05: versioned snapshot, digest, no overwrite, WhatIf, local path.
- HC-06: HTML CSV JSON, escaped text, advisory report.
- HC-07: syntax and read-only query checks, synthetic demo and CI.

Hosted Windows CI and operator regression are required before merge. Live test NOT RUN: SQL Server 2016/2019/2022, FCI, AG, permissions, query cost, full source coverage and real change window. Manual-only sections (WSFC, SSAS, SPN, ErrorLog, DNS) remain explicitly unresolved unless reviewed. No operational authorization.
