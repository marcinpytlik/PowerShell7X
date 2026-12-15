# SPN-05 — Acceptance

Baseline: main 115e6886a6b40cadb2bae7a66195b34a49849dc1.
Status: IMPLEMENTED / verification pending.

| Bramka | Status |
|---|---|
| Manifest 0.5.0, 13 publicznych funkcji | NOT RUN |
| Regresja SPN-01/02/03/04 offline | NOT RUN |
| HTML encoding, CSV formula mitigation, JSON raw, digest | NOT RUN |
| CreateNew/WhatIf, cleanup | NOT RUN |
| Snapshot widoczne delta, UAC, nieporównywalne wyniki | NOT RUN |
| Pakiet rekomendacji, duplikaty, ważność recenzji, brak autoryzacji | NOT RUN |
| Pester/PSScriptAnalyzer | NOT RUN — SPN-06 |

Host wykonawczy nie ma pwsh; przegląd kodu nie jest dowodem wykonania.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN05.ps1
```

Oczekiwane: SPN-01/02/03/04 PASS, SPN-05: PASS (HTML/CSV/JSON, safe export, snapshots, advisory change packet, cleanup). Test tworzy wyłącznie syntetyczne pliki w własnym tymczasowym katalogu i sprząta go w finally. SPN-05 jest czystą fazą offline z zapisem artefaktów, nie wymaga prób live.
