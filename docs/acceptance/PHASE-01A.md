# Phase 01A — Acceptance

| ID | Kryterium | Status |
|---|---|---|
| A01 | Commit i tree SHA utrwalone | PASS — API GitHub |
| A02 | Pełne drzewo, truncated=false, 101 blobs | PASS — API GitHub |
| A03 | JSON/CSV zgodne, unikalne ścieżki, komplet par lab/AK | PASS — test lokalny |
| A04 | Sumy kategorii i modułów spójne | PASS — test lokalny |
| A05 | Porównanie z niezależnym git ls-tree | PASS — niezależny Git |
| A06 | Regresja Phase 00 | PASS — regresja lokalna |

Uruchom: `pwsh -NoProfile -File ./scripts/Test-Phase01A.ps1`. Opcjonalnie `-UpstreamPath` ze ścieżką do lokalnego klonu upstream zawierającego przypięty commit, aby porównać obiekty Git niezależnie od manifestu. Bez tego parametru sprawdzenie A05 jest jawnie SKIPPED. Skrypt nie pobiera ani nie uruchamia skryptów Microsoftu.

## Dowód wykonania — 2026-12-13

Commit testowany: `45224d1c297b818a7df0c585bf330819cff198d3`. Windows, pwsh; dokładna wersja hosta nie została podana. Wynik przekazany przez właściciela:

```text
PHASE 00 PASS — 22 required files, PowerShell syntax, README links.
A05 independent Git comparison SKIPPED (no UpstreamPath)
PHASE 01A PASS — 101 files, 11 modules, 12 labs, 12 answer keys.
ExitCode: 0
A05 independent Git comparison PASS
PHASE 01A PASS — 101 files, 11 modules, 12 labs, 12 answer keys.
ExitCode: 0
```

Drugi przebieg potwierdził niezależną zgodność z lokalnym klonem upstream (git ls-tree). Status 01A: VERIFIED.
