# SPN-02 — Acceptance

Baseline: main 6780772c76d21a338d8b820f44d98a06da4b5f14.
Status: IMPLEMENTED / verification pending.

| Bramka | Status |
|---|---|
| Manifest 0.2.0, 4 publiczne funkcje | NOT RUN |
| Regresja 19 przypadków SPN-01 | NOT RUN |
| Offline inventory (4 fikcyjne rekordy), delegacja, duplikaty | NOT RUN |
| Unknown/Partial, brak GUID, brak surowego RBCD | NOT RUN |
| Windows/RSAT: read-only live AD | NOT RUN — wymaga oddzielnego autoryzowanego testu |
| Pester/PSScriptAnalyzer | NOT RUN — SPN-06 |

Host wykonawczy nie ma pwsh; przegląd kodu nie jest dowodem wykonania.

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN02.ps1
```

Oczekiwane: SPN-01: PASS (19 fixtures, manifest, exports, pipeline) oraz SPN-02: PASS (offline inventory, delegation, duplicate candidates, unknown states).

Po PASS offline przeprowadzić odrębną próbę live z kontem read-only w zatwierdzonym zakresie (lab lub dozwolony odczyt). Potwierdzić jednoznaczny wynik dla istniejącego konta, zgodność SPN i trzech flag z niezależnym odczytem AD; sprawdzić znane nieistniejące konto (NoVisibleMatch, nie dowód braku) oraz dozwolony przypadek odmowy/błędu. Bez zapisu AD, bez przekazywania nazw produkcyjnych/raportów do GitHub. Odnotować wynik live oddzielnie; nie deklarować VERIFIED dla live bez dowodu.
