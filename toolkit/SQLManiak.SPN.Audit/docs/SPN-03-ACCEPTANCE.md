# SPN-03 — Acceptance

Baseline: main ca90e023d4759371c278c1fb99737aa5de5ba7b0.
Status: IMPLEMENTED / verification pending.

| Bramka | Status |
|---|---|
| Manifest 0.3.0, 8 publicznych funkcji | NOT RUN |
| Regresja SPN-01 i SPN-02 offline | NOT RUN |
| Domyślne NotRequested, walidacja literal IP/port, krótka nazwa bez sieci | NOT RUN |
| Korelacja 8 syntetycznych obserwacji, alias, identyczny port, duplikaty | NOT RUN |
| DNS/ADComputer/TCP live | NOT RUN — jawnie zatwierdzony cel i osobna próba |
| Pester/PSScriptAnalyzer oraz błędy adapterów live | NOT RUN — SPN-06 |

Host wykonawczy nie ma pwsh; przegląd kodu nie jest dowodem wykonania.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN03.ps1
```

Oczekiwane: SPN-01 PASS, SPN-02 PASS, SPN-03: PASS (inert defaults, strict endpoint, synthetic DNS/AD/TCP/CMDB evidence, exact correlation).

Po pozytywnym teście offline: na zatwierdzonym hoście sprawdzić DNS FQDN, jawny DC/zakres i dokładny zatwierdzony IP/port, bez zbiorczych prób. Porównać obserwacje z niezależnym stanem i potwierdzić brak inferencji nieużywania. Żadnych surowych danych produkcyjnych w repo. Testy negatywne dostawców i różne adresy/aliasy/FCI/AG w izolowanym labie SPN-06.
