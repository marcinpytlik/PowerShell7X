# Phase 01C.4 — Runtime Architecture

Phase 01C.3 is a frozen discovery baseline. Runtime evidence is a separate scenario-scoped layer, not a rewrite of discovery or static hypotheses. Import, execution and semantics are distinct stages; PASS refers to an explicit assertion in one scenario, not universal compatibility. Outcomes NOT_TESTED, PASS, FAIL, BLOCKED, SKIPPED and TIMEOUT. Evidence references matrix, accepted discovery manifest, scenario registry, profile and run identity. No credentials, raw command output or arbitrary executable command strings in the initial contract.

## Safety gates

4a validates synthetic contract fixtures only, including successful synthetic assertions; observed evidence is explicitly rejected. 4b classifies every candidate, default deny; 4c introduces reviewed scenario registry; 4d implements isolated execution, timeouts, cleanup and evidence capture. Module imports may execute initialization code and require explicit approval. Windows processes are not a security sandbox; use disposable lab hosts for operations that can change state. Linux containers are restricted and not a complete security boundary. No cloud sign-in, external network, production endpoints, arbitrary script execution or automatic execution of inventory commands in the foundation. Later phases must introduce explicit approvals, bounded assertions, safe fixtures, environment provenance and independent validation before enabling observed evidence.

## Roadmap

| Phase | Scope |
|---|---|
| 01C.4a | Runtime Architecture & Evidence Schema |
| 01C.4b | Command Safety Classification |
| 01C.4c | Selected Training Runtime Scenarios |
| 01C.4d | Controlled Execution |
| 01C.4e | Cross-platform Tests |
| 01C.4f | Runtime Report & Acceptance |

Scope revised: 24 teaching scenarios rather than a universal runtime engine. Dedicated cloud and remoting labs remain separate.

Test-Phase01C4A.ps1 takes explicit AcceptancePath from Phase 01C.3i and optional MatrixPath. It validates the saved acceptance manifest and matrix identity, not a repeat of full 3i independent audit. Synthetic registry hash is derived from serialized in-memory fixtures; no actual scenario approval or execution exists. All runtime statuses remain NOT_TESTED for real commands. Contract is a custom registry, not formal JSON Schema.
