# Training Release 1.0 — Fast Track acceptance

Status: ACCEPTED — READY FOR TRAINING (2026-12-14). Baseline feature/live-demonstrations a06c2d0. Scope frozen: no changes to demo scripts, runner, preflight or catalog. Release for instructor-led Windows LAB, not production tooling.

## Evidence available

- LD-02: 30 demos executed on original baseline; 55 accepted executions. Not a current full regression.
- LD-03B–F: incremental local acceptance, 60 instructor/expected-output documents.
- LD-03G.1: 8/8 preflight; LD-03G.2: 14/14 runner.
- LD-03G.3A: 12/12 guards; operator reported PASS of T13–T16 after correcting LAB credentials. Detailed final log unavailable; negative cause corroboration for new runner remains REVIEW.
- LD-03G.3B: 17/17 acceptance; optional signing 132 ms, UnknownError with UntrustedRootCorroborated and HashMismatch; six monitored stores and execution policy unchanged. HTML preview manually confirmed, 10 rows, 1442 bytes, cleanup confirmed. 9661 ms includes operator wait, not benchmark.
- LD-03H: training tracks and quick start prepared from catalog. Local smoke passed.

## Deferred (not PASS)

LD-03G.3C: extended negative tests, including wrong EKU, expired/not-yet-valid/non-self-issued certificate, redirected input, conflicts and SQL negative cause corroboration. LD-03G.4/LD-04: full semantic, repeatability, failure-path and cross-platform regression; smoke is limited to 29 standard executions plus intended SQL skip, with bounded inventory checks. No independent proof of absence of all side effects. No positive trusted SQL certificate or Windows Authentication test. No production readiness assertion.

## Release gate

Operator verifies exact HEAD, clean checkout, syntax and smoke result, optional SQL readiness if included in class. Any unexpected FAIL/SKIP blocks full Windows training acceptance. Optional modes already locally tested; do not repeat unless environment changed. Operator approved merge and release after positive smoke. Tag must point to the accepted training tree. No raw logs, secrets or production endpoints in repo.

## Final local acceptance — 2026-12-14

Tested commit: `208f584015ad367123936019f5c368c3eb2186fe`. Operator supplied final console summary: 30 demos / 196 minutes; 29/29 standard PASS; one expected SQL SKIP; optional signing and preview not requested; temporary, job, certificate, policy and SQL environment inventories unchanged; TRAINING RELEASE SMOKE: PASS. No new runtime changes after smoke; only release documentation. Operator explicitly approved merge and release v1.0.0-training. Full regression and additional negative tests remain deferred.
