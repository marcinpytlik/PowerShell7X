# SPN-03 — Acceptance

Baseline: main ca90e023d4759371c278c1fb99737aa5de5ba7b0.
Status: VERIFIED w zakresie testów offline oraz pozytywnych prób live DNS/ADComputer/TCP — 2026-12-15.

| Bramka | Status |
|---|---|
| Manifest 0.3.0, 8 publicznych funkcji | PASS |
| Regresja SPN-01 i SPN-02 offline | PASS |
| Domyślne NotRequested, walidacja literal IP/port, krótka nazwa bez sieci | PASS |
| Korelacja 8 syntetycznych obserwacji, alias, identyczny port, duplikaty | PASS |
| DNS/ADComputer/TCP live — pozytywny scenariusz | PASS — ręczne potwierdzenie operatora, bez danych środowiska |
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

Po teście zmieniono jedynie dokumentację; kod i testy nie zmieniły się. Pozytywne testy live operator potwierdził poniżej.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN03.ps1
```

Oczekiwane: SPN-01 PASS, SPN-02 PASS, SPN-03: PASS (inert defaults, strict endpoint, synthetic DNS/AD/TCP/CMDB evidence, exact correlation).

## Dowód pozytywnej próby live (operator, 2026-12-15)

Operator potwierdził zgodność wyników DNS/ADComputer/TCP w zaproponowanej kontrolowanej próbie na wskazanym istniejącym zasobie. Nie przekazano surowego wyniku ani danych środowiska. Jest to ręczne potwierdzenie, nie niezależna automatyczna kontrola ani dowód testów wszystkich dostawców i topologii. Po teście offline zmieniano tylko dokumentację.

## Ograniczenia

Testy negatywne dostawców i różne adresy/aliasy/FCI/AG pozostają NOT RUN do izolowanego labu SPN-06. Nie wnioskujemy nieużywania SPN ani działania protokołu aplikacji na podstawie wyniku DNS/AD/TCP. Akceptacja dotyczy przedstawionego scenariusza offline i pozytywnych prób live. Żadnych surowych danych produkcyjnych w repo.
