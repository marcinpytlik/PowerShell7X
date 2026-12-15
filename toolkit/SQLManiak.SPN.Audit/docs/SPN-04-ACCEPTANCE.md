# SPN-04 — Acceptance

Baseline: main fe888d4fd3a52e9f1c373332e8a051574fb66924.
Status: VERIFIED w zakresie SPN-04 offline — 2026-12-15.

| Bramka | Status |
|---|---|
| Manifest 0.4.0, 9 publicznych funkcji | PASS |
| Regresja SPN-01/02/03 offline | PASS |
| Brak recenzji, niepełny snapshot, unsupported SPN | PASS |
| Pozytywne KEEP/REMOVE-CANDIDATE tylko z recenzją | PASS |
| Brak referencji, false / string true, data nieświeża/future, niedopasowane i wielokrotne recenzje | PASS |
| Duplikat, pozytywna infrastruktura bez wyjaśnienia, pipeline, brak zgody na modyfikację | PASS |
| Pester/PSScriptAnalyzer | NOT RUN — SPN-06 |

## Dowód wykonania offline (operator, 2026-12-15)

- Testowany commit: d6df36268d7048dc5cfeb9b01cda98ebea3c9b42.
- PowerShell 7.6.11 Core, Win32NT, Windows 10.0.26300.
- Wynik zgłoszony przez operatora:

```text
SPN-01: PASS (19 fixtures, manifest, exports, pipeline)
SPN-02: PASS (offline inventory, delegation, duplicate candidates, unknown states)
SPN-03: PASS (inert defaults, strict endpoint, synthetic DNS/AD/TCP/CMDB evidence, exact correlation)
SPN-04: PASS (manual evidence, freshness, scope, conflicts, no automatic approval)
nothing to commit, working tree clean
```

Po teście zmieniono tylko dokumentację akceptacji; kod i testy pozostały bez zmian. Akceptacja dotyczy logiki offline; autentyczność i merytoryczna poprawność rzeczywistych recenzji nadal wymagają niezależnej kontroli. Pester/PSScriptAnalyzer pozostają NOT RUN do SPN-06.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN04.ps1
```

Oczekiwane: SPN-01 PASS, SPN-02 PASS, SPN-03 PASS, SPN-04: PASS (manual evidence, freshness, scope, conflicts, no automatic approval).

SPN-04 jest czystą fazą offline. Nie ma dodatkowej bramki live, bo żadna nowa funkcja nie korzysta z katalogu ani sieci. Nie przesyłaj realnych recenzji ani surowych danych do repo. Ocena podpisu/autentyczności recenzji poza zakresem; człowiek zatwierdza niezależnie.
