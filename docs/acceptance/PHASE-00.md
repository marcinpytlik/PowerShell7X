# Phase 00 — Acceptance

| ID | Kryterium | Dowód |
|---|---|---|
| A01 | Wymagane dokumenty i katalogi obecne | Test-Phase00.ps1 |
| A02 | Brak błędów parsera skryptów | Test-Phase00.ps1 |
| A03 | Podstawowe odnośniki lokalne README istnieją | Test-Phase00.ps1 |
| A04 | Brak poufnych materiałów w publicznym repo | Przegląd ręczny |
| A05 | Licencja własna rozstrzygnięta przez właściciela lub jawnie odroczona | THIRD-PARTY-NOTICES.md |
| A06 | PR zaakceptowany i scalony | GitHub |

Uruchom w PowerShell 7.6 z dowolnego katalogu: pwsh -NoProfile -File /ścieżka/PowerShell7X/scripts/Test-Phase00.ps1

Oczekiwane: kod 0 i PHASE 00 PASS. Status wykonania: PASS dla commitu 4c0c2d2, 2026-12-13, lokalny Windows / pwsh (wersja nie została zapisana). Walidator nie zastępuje skanera sekretów ani pełnej analizy licencji.

## Dowód lokalny

```text
PHASE 00 PASS — 22 required files, PowerShell syntax, README links.
ExitCode: 0
```

A01–A03: PASS według wyniku właściciela. A04: przegląd zakresu fundamentu, brak materiałów instruktorskich. A05: licencja MIT dla części autorskiej; upstream osobno. A06: potwierdzenie w PR #1. Zmiany dokumentacyjne po teście nie zmieniają walidatora.
