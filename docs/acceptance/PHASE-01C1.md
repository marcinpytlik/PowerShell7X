# Phase 01C.1 — Acceptance

- C1-01: pinned tree and per-source blob SHA verification.
- C1-02: coverage of 93 sources, including data classification.
- C1-03: AST and lexical candidates with source path/line and runtime NOT_TESTED.
- C1-04: deterministic two-run comparison.
- C1-05: known candidate smoke checks.

All local checks NOT RUN at implementation time. The validator checks structural coverage and determinism, not complete command recognition or correctness of module hypotheses. No cloud/AD connections or upstream script execution. See [method](../compatibility/COMMAND-INVENTORY.md).
