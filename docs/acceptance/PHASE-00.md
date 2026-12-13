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

Oczekiwane: kod 0 i PHASE 00 PASS. Status wykonania: NOT RUN do chwili uzyskania rzeczywistego wyniku. Walidator nie zastępuje skanera sekretów ani pełnej analizy licencji.
