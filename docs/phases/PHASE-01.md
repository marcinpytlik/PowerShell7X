# Phase 01 — Upstream Audit

| Etap | Wynik | Status |
|---|---|---|
| 01A | Zamrożony commit, kompletna inwentaryzacja, walidator | VERIFIED |
| 01B | Audyt treści 12 instrukcji i 12 kluczy, ślad do źródła | VERIFIED |
| 01C | Macierz host/OS/moduł/polecenie i dowody zgodności | PLANNED |
| 01D | Audyt bezpieczeństwa i tożsamości | PLANNED |
| 01E | Audyt Az i Microsoft 365 | PLANNED |
| 01F | Audyt środowiska, zależności i cleanup | PLANNED |
| 01G | Priorytety modernizacji i backlog | PLANNED |
| 01H | Regresja, raport końcowy, PR i akceptacja | PLANNED |

Przypięty commit upstream pozostaje niezmienny. Aktualizacja wymaga nowej wersji baseline i jawnego porównania. Wszystkie wyniki zgodności startują jako NOT TESTED.

## Phase 01C

- 01C.1 Command inventory — VERIFIED.
- 01C.1a Normalization & Quality Gate — VERIFIED (historical CP437).
- 01C.1b Encoding-safe reader — IMPLEMENTED, initial run blocked by two legacy blobs.
- 01C.1b.1 Mixed encoding verification — VERIFIED (local CP1252 round-trip and AST).
- 01C.1b.2 Explicit encoding overrides — IMPLEMENTED, local regression NOT RUN.
- 01C.2 Compatibility matrix — PLANNED.
- 01C.3 Probe — PLANNED.
- 01C.4 Runtime evidence — PLANNED.
