# Phase 01C.1 — Acceptance

VERIFIED — lokalny test właściciela, commit 2749a36, 2026-12-13.

- C1-01: pinned tree and per-source blob SHA verification — PASS.
- C1-02: coverage of 93 sources — PASS.
- C1-03: AST and lexical candidates — PASS.
- C1-04: deterministic two-run comparison — PASS.
- C1-05: known candidate smoke checks — PASS.
- Regression 00/01A/01B — PASS.

2358 candidates: AST 924, LEXICAL 1434. Parser errors 13 in 6 sources, dynamic calls detected 0. Exit code 0. Known false positives include LON-DC1, LON-CL1, LON-SVR1, Right-click. These motivate 01C.1a; no runtime compatibility claim.
