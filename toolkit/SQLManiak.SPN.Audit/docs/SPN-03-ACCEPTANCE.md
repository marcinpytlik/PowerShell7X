# SPN-03 — Acceptance

Baseline: main ca90e023d4759371c278c1fb99737aa5de5ba7b0.
Status: OFFLINE VERIFIED — 2026-12-15; live evidence adapters pending.

| Bramka | Status |
|---|---|
| Manifest 0.3.0, 8 publicznych funkcji | PASS |
| Regresja SPN-01 i SPN-02 offline | PASS |
| Domyślne NotRequested, walidacja literal IP/port, krótka nazwa bez sieci | PASS |
| Korelacja 8 syntetycznych obserwacji, alias, identyczny port, duplikaty | PASS |
| DNS/ADComputer/TCP live | NOT RUN — jawnie zatwierdzony cel i osobna próba |
| Pester/PSScriptAnalyzer oraz błędy adapterów live | NOT RUN — SPN-06 |

## Dowód wykonania offline (operator, 2026-12-15)

- Testowany commit: b7ad078fe280195c61380dcd997f9f3d5d8df649.
- PowerShell 7.6.11 Core, Win32NT, Windows 10.0.26300.
- Wynik zgłoszony przez operatora:

```text
SPN-01: PASS (19 fixtures, manifest, exports, pipeline)
SPN-02: PASS (offline inventory, delegation, duplicate candidates, unknown states)
SPN-03: PASS (inert defaults, strict endpoint, synthetic DNS/AD/TCP/CMDB evidence, exact correlation)
nothing to commit, working tree clean
```

Po teście zmieniono jedynie dokumentację; kod i testy nie zmieniły się. Testy pozytywne live pozostają NOT RUN.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN03.ps1
```

Oczekiwane: SPN-01 PASS, SPN-02 PASS, SPN-03: PASS (inert defaults, strict endpoint, synthetic DNS/AD/TCP/CMDB evidence, exact correlation).

Po pozytywnym teście offline: na zatwierdzonym hoście sprawdzić DNS FQDN, jawny DC/zakres i dokładny zatwierdzony IP/port, bez zbiorczych prób. Porównać obserwacje z niezależnym stanem i potwierdzić brak inferencji nieużywania. Żadnych surowych danych produkcyjnych w repo. Testy negatywne dostawców i różne adresy/aliasy/FCI/AG w izolowanym labie SPN-06.
