# Phase 01G.1 — Acceptance

Local structural validation PASS on 56fd2c3, 2026-12-14: four pinned source blobs, 98 exact source records, 14 packages, unique primary traceability, nine negative cases, Phase 00 and 01D–01F regression, clean Git. Initial 5c9b04d comparison failed; binary Git blob reading with strict UTF-8 corrected the observed failure. Exact underlying cause was not independently isolated.

## Compatibility reconciliation

User-reported local diagnostics: 34 tracked rules, 33 unique generated keys, 33 matched keys, zero generated-only keys, one rule-only key `restart-service|PS76_LINUX`. Both rules SHA256 values 3F2E6228315358EA40FD86A8B46E0AA8CF648A95CD1F5DD723E845C18E053218. Historical upstream d0057f27222e9084e9555e1f184831627e023908. Zero effective-name matches for Restart-Service in historical source catalog and matrix. Retained in MWP05 as an untested extension. Original local artifacts not independently retrieved. Historical 369 unknown cells, 44 dependency cells and 41 context-review entries remain separate review obligations.

Final retest on e63cc01 PASS: four pinned blobs, 98 records, 14 packages, ten negative cases, Phase 00 and 01D–01F regression, clean Git. VERIFIED locally. All packages PLANNED / NOT_TESTED. No provisioning or runtime validation. Priorities provisional; roadmap next.
