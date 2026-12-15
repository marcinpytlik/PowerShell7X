# SPN-02 — Acceptance

Baseline: main 6780772c76d21a338d8b820f44d98a06da4b5f14.
Status: VERIFIED w zakresie offline oraz pozytywnego odczytu live wskazanego konta PBIRS — 2026-12-15. Ograniczenia poniżej.

| Bramka | Status |
|---|---|
| Manifest 0.2.0, 4 publiczne funkcje | PASS |
| Regresja 19 przypadków SPN-01 | PASS |
| Offline inventory (4 fikcyjne rekordy), delegacja, duplikaty | PASS |
| Unknown/Partial, brak GUID, brak surowego RBCD | PASS |
| Windows/RSAT: read-only live AD, istniejące konto PBIRS | PASS — potwierdzenie operatora bez danych środowiska |
| Live: brak widocznego konta, odmowa dostępu/błąd, inne typy kont | NOT RUN — odrębne testy w zatwierdzonym labie SPN-06 |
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

Po teście zmieniono wyłącznie README i dokumentację akceptacji. Kod i testy bez zmian. Następnie operator potwierdził poprawny odczyt live (poniżej).

## Polecenie regresji

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN02.ps1
```

Oczekiwane: SPN-01: PASS (19 fixtures, manifest, exports, pipeline) oraz SPN-02: PASS (offline inventory, delegation, duplicate candidates, unknown states).

## Dowód odczytu live (operator, 2026-12-15)

Operator potwierdził poprawny wynik odczytu wskazanego istniejącego konta PBIRS, zgodny z wcześniej opisanym stanem AD, przy dotychczasowych uprawnieniach odczytu. Nie przekazano surowego wyniku ani wartości SPN; świadomie nie zapisano danych konta, DC, domeny, DN ani liczby SPN. Potwierdzenie operatora jest dowodem ręcznym, nie automatycznym porównaniem pełnych list z osobnym Get-ADUser. Nie potwierdzono ponownie konkretnego commitu przy próbie live; od testu offline na gałęzi zmieniano tylko dokumentację.

## Ograniczenia akceptacji

Akceptacja dotyczy testów offline i pozytywnego odczytu wskazanego istniejącego konta PBIRS. Pozostałe scenariusze live (brak widocznego konta, odmowa/błąd, komputer, gMSA, niezależne automatyczne porównanie) przeniesiono do bramki SPN-06 w izolowanym autoryzowanym labie; nie oznaczamy ich jako PASS. Nie testować celowo odmowy na produkcji. Nie deklarujemy kompletności domeny/lasu, efektywnej autoryzacji RBCD ani walidacji DNS. Brak zapisu AD pozostaje kontraktem modułu.
