# SPN-02 — Acceptance

Baseline: main 6780772c76d21a338d8b820f44d98a06da4b5f14.
Status: OFFLINE VERIFIED — 2026-12-15; live AD verification pending.

| Bramka | Status |
|---|---|
| Manifest 0.2.0, 4 publiczne funkcje | PASS |
| Regresja 19 przypadków SPN-01 | PASS |
| Offline inventory (4 fikcyjne rekordy), delegacja, duplikaty | PASS |
| Unknown/Partial, brak GUID, brak surowego RBCD | PASS |
| Windows/RSAT: read-only live AD | NOT RUN — wymaga oddzielnego autoryzowanego testu |
| Pester/PSScriptAnalyzer | NOT RUN — SPN-06 |

## Dowód wykonania offline (operator, 2026-12-15)

- Testowany commit: bb9051abf129e4fcf209abd2b042a318d868ac85.
- PowerShell 7.6.11 Core, Win32NT, Windows 10.0.26300.
- Wynik zgłoszony przez operatora:

```text
SPN-01: PASS (19 fixtures, manifest, exports, pipeline)
SPN-02: PASS (offline inventory, delegation, duplicate candidates, unknown states)
nothing to commit, working tree clean
```

Po teście zmieniono wyłącznie README i dokumentację akceptacji. Kod i testy bez zmian. Test live AD nie został jeszcze wykonany.

## Polecenie regresji

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN02.ps1
```

Oczekiwane: SPN-01: PASS (19 fixtures, manifest, exports, pipeline) oraz SPN-02: PASS (offline inventory, delegation, duplicate candidates, unknown states).

Po PASS offline przeprowadzić odrębną próbę live z kontem read-only w zatwierdzonym zakresie (lab lub dozwolony odczyt). Potwierdzić jednoznaczny wynik dla istniejącego konta, zgodność SPN i trzech flag z niezależnym odczytem AD; sprawdzić znane nieistniejące konto (NoVisibleMatch, nie dowód braku) oraz dozwolony przypadek odmowy/błędu. Bez zapisu AD, bez przekazywania nazw produkcyjnych/raportów do GitHub. Odnotować wynik live oddzielnie; nie deklarować VERIFIED dla live bez dowodu.
