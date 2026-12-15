# SPN-05 — Acceptance

Baseline: main 115e6886a6b40cadb2bae7a66195b34a49849dc1.
Status: VERIFIED w zakresie SPN-05 offline — 2026-12-15.

| Bramka | Status |
|---|---|
| Manifest 0.5.0, 13 publicznych funkcji | PASS |
| Regresja SPN-01/02/03/04 offline | PASS |
| HTML encoding, CSV formula mitigation, JSON raw, digest | PASS |
| CreateNew/WhatIf, cleanup | PASS |
| Snapshot widoczne delta, UAC, nieporównywalne wyniki | PASS |
| Pakiet rekomendacji, duplikaty, ważność recenzji, brak autoryzacji | PASS |
| Pester/PSScriptAnalyzer | NOT RUN — SPN-06 |

## Dowód wykonania offline (operator, 2026-12-15)

- Testowany commit: ccf91be1bd7766bbcd5587476614ffa6e915a327.
- PowerShell 7.6.11 Core, Win32NT, Windows 10.0.26300.
- Wynik zgłoszony przez operatora (lokalną ścieżkę WhatIf pominięto celowo):

```text
SPN-01: PASS (19 fixtures, manifest, exports, pipeline)
SPN-02: PASS (offline inventory, delegation, duplicate candidates, unknown states)
SPN-03: PASS (inert defaults, strict endpoint, synthetic DNS/AD/TCP/CMDB evidence, exact correlation)
SPN-04: PASS (manual evidence, freshness, scope, conflicts, no automatic approval)
SPN-05: PASS (HTML/CSV/JSON, safe export, snapshots, advisory change packet, cleanup)
nothing to commit, working tree clean
```

Operator potwierdził komunikat WhatIf; test weryfikuje brak pliku po symulacji. Po wykonaniu zmieniono jedynie README i dokumentację, kod i testy pozostają bez zmian. Wynik dotyczy syntetycznych danych i testowanych przypadków, nie gwarantuje ochrony wszystkich importerów CSV, pełnego audytu ACL ani autentyczności artefaktów. Pester/PSScriptAnalyzer pozostają NOT RUN do SPN-06.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN05.ps1
```

Oczekiwane: SPN-01/02/03/04 PASS, SPN-05: PASS (HTML/CSV/JSON, safe export, snapshots, advisory change packet, cleanup). Test tworzy wyłącznie syntetyczne pliki w własnym tymczasowym katalogu i sprząta go w finally. SPN-05 jest czystą fazą offline z zapisem artefaktów, nie wymaga prób live.
