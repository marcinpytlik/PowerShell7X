# Phase 01 — Upstream Audit

| Etap | Wynik | Status |
|---|---|---|
| 01A | Zamrożony commit, kompletna inwentaryzacja, walidator | VERIFIED |
| 01B | Audyt treści 12 instrukcji i 12 kluczy, ślad do źródła | VERIFIED |
| 01C | Macierz host/OS/moduł/polecenie i dowody zgodności | VERIFIED (discovery and selected runtime fixtures) |
| 01D | Audyt bezpieczeństwa i tożsamości | VERIFIED (static audit and design backlog) |
| 01E | Audyt Az i Microsoft 365 | VERIFIED (static audit and design backlog) |
| 01F | Audyt środowiska, zależności i cleanup | VERIFIED (static audit and design backlog) |
| 01G | Priorytety modernizacji i backlog | VERIFIED (structural planning acceptance) |
| 01H | Regresja, raport końcowy, PR i akceptacja | VERIFIED (final audit acceptance; merge pending) |

Przypięty commit upstream pozostaje niezmienny. Aktualizacja wymaga nowej wersji baseline i jawnego porównania. Wszystkie wyniki zgodności startują jako NOT TESTED.

## Phase 01C

- 01C.1 Command inventory — VERIFIED.
- 01C.1a Normalization & Quality Gate — VERIFIED (historical CP437).
- 01C.1b Encoding-safe reader — VERIFIED (V2).
- 01C.1b.1 Mixed encoding verification — VERIFIED (local CP1252 round-trip and AST).
- 01C.1b.2 Explicit encoding overrides — VERIFIED (encoding acceptance).
- 01C.2a Unique command catalog — VERIFIED (229 names, 1183 groups).
- 01C.2b Command classification — VERIFIED (188 candidates, 41 context review).
- 01C.2c Platform matrix — VERIFIED (564 cells, 369 unknown).
- 01C.2d Replacement catalog — VERIFIED (33 proposals).
- 01C.3a Probe architecture & evidence schema — VERIFIED (PS 5.1 and 7.6).
- 01C.3b Discovery engine — VERIFIED (376 observed records).
- 01C.3c Module inventory — VERIFIED (142 fewer not-found records).
- 01C.3d Alias resolution — VERIFIED (both Windows engines).
- 01C.3d.1 Collision & resolution hardening — VERIFIED (376 compared, zero classification changes).
- 01C.3e Windows PowerShell 5.1 — VERIFIED (stable package, nine hashes).
- 01C.3f PowerShell 7.6 Windows — VERIFIED (both Windows packages, shared baseline).
- 01C.3g PowerShell 7.6 Linux — VERIFIED (three profiles, shared baseline).
- 01C.3h Reconciliation — VERIFIED (564 cells, deterministic outputs).
- 01C.3i Acceptance — VERIFIED (564 cells, 13 negative cases, five hashes).
- 01C.4 Runtime evidence — VERIFIED (selected local fixtures only).
- 01C.4a Runtime architecture & evidence schema — VERIFIED (both Windows engines, 14 negative cases each).
- 01C.4b Safety classification — VERIFIED (188 denied, 12 fixtures, 3 negative cases).
- 01C.4c Selected training scenarios — VERIFIED (24 scenarios, eight negative cases).
- 01C.4d Controlled execution — VERIFIED (18 Windows local assertions, six blocked).
- 01C.4e Cross-platform tests — VERIFIED (54 PASS, 15 BLOCKED, 3 SKIPPED, five negative cases).
- 01C.4f Runtime report & acceptance — VERIFIED (72 cells, 54 PASS, 15 BLOCKED, 3 SKIPPED, five negative cases, three hashed payloads).

Scope reduced from twelve to six steps to prioritize training delivery; deferred universal runtime features are not required for this course.

## Phase 01D

- 01D.1 Security & Identity Upstream Audit — VERIFIED (24 sources, 20 findings).
- 01D.2 Modern Security Baseline & Identity Modernization — VERIFIED (14 standards, 20 findings covered, four negative cases).
- 01D.3 Security Backlog & Acceptance — VERIFIED (20 tasks, 14 standards, seven negative cases; execution NOT_TESTED).

## Phase 01E

- 01E.1 Azure PowerShell & Az Module Audit — VERIFIED (12 findings, seven permission candidates, five negative cases).
- 01E.2 Microsoft 365 & Microsoft Graph Audit — VERIFIED (16 findings, 12 permission candidates, six negative cases).
- 01E.3 Cloud Modernization Backlog & Acceptance — VERIFIED (28 planned tasks, 19 permission candidates, five security tasks, eight negative cases; execution NOT_TESTED).

## Phase 01F

- 01F.1 Upstream Laboratory Requirements Audit — VERIFIED (24 sources, 12 labs, 705 source minutes, six negative cases).
- 01F.2 Modern Laboratory Architecture & Dependencies — VERIFIED (four profiles, three Windows VM roles, 12 lab mappings, eight negative cases).
- 01F.3 Laboratory Backlog & Acceptance — VERIFIED (16 planned tasks, four profiles, 12 labs, 20 security and 28 cloud task IDs, acyclic prerequisites, eight negative cases; execution NOT_TESTED).

## Phase 01G

- 01G.1 Consolidated Backlog & Traceability — VERIFIED locally on e63cc01 (98 records, 14 packages, ten negative cases; 33 matched, one retained extension).
- 01G.2 Prioritization, Dependencies & Delivery Roadmap — VERIFIED locally on f35740e (14 packages, five waves, 111 source links, eight negative cases).
- 01G.3 Modernization Backlog Acceptance — VERIFIED locally on e16ca7b (seven pinned payloads, six negative cases; 98 records, 14 packages, 111 links; execution NOT_TESTED).

## Phase 01H

- 01H.1 Consolidated Audit Evidence & Open Items Review — VERIFIED locally on ce2097e; eight final local payloads checked as reported.
- 01H.2 Final Audit Report & Training Architecture Handoff — VERIFIED locally on 82ca1f4 (seven delivery obligations, eight negative cases).
- 01H.3 Final Regression & Acceptance — VERIFIED locally on 9812431 (independent upstream Git, 12 tracked payloads, two local manifests, eight local payloads, seven delivery obligations, six negative cases).

Phase 01 audit accepted within documented scope. Phase 02 architecture entry approved after merge; see [final acceptance](../acceptance/PHASE-01.md).
