# Phase 01A — Acceptance

| ID | Kryterium | Status |
|---|---|---|
| A01 | Commit i tree SHA utrwalone | PASS — API GitHub |
| A02 | Pełne drzewo, truncated=false, 101 blobs | PASS — API GitHub |
| A03 | JSON/CSV zgodne, unikalne ścieżki, komplet par lab/AK | NOT RUN lokalnie |
| A04 | Sumy kategorii i modułów spójne | NOT RUN lokalnie |
| A05 | Porównanie z niezależnym git ls-tree | NOT RUN |
| A06 | Regresja Phase 00 | NOT RUN dla bieżącego commitu |

Uruchom: `pwsh -NoProfile -File ./scripts/Test-Phase01A.ps1`. Opcjonalnie `-UpstreamPath` ze ścieżką do lokalnego klonu upstream zawierającego przypięty commit, aby porównać obiekty Git niezależnie od manifestu. Bez tego parametru sprawdzenie A05 jest jawnie SKIPPED. Skrypt nie pobiera ani nie uruchamia skryptów Microsoftu.
