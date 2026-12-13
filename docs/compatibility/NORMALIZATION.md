# Phase 01C.1a — Normalization & Quality Gate

Raw inventory pozostaje niezmieniony. Każdy rekord otrzymuje rawIndex, originalName, canonicalName, klasę i powód. EXCLUDED oznacza znany wzorzec niebędący poleceniem; REVIEW_REQUIRED oznacza nierozpoznaną nazwę. CANDIDATE nie potwierdza dostępności. Get-Verb oraz jawna mapa aliasów to heurystyki zależne od baseline hosta; aliasy mogą być redefiniowane. Nie importujemy modułów.

Grupowanie według ścieżki, linii i nazwy kanonicznej scala kandydatów AST/LEXICAL, nie liczy rzeczywistych wywołań. Zachowujemy wszystkie indeksy źródłowe. Surowy skaner nie zachowuje symbolicznych aliasów ?/% — mapa ich nie odzyskuje, potrzebna przyszła korekta ekstrakcji. Nie odrzucamy nieznanych nazw.

Diagnostyka odtwarza podział bloków surowego skanera. Zapisuje ErrorId, pozycje i IncompleteInput, bez treści błędu i fragmentów źródłowych, które mogą zawierać dane logowania. Każdy błąd pozostaje REVIEW_REQUIRED do ręcznego ustalenia przyczyny. Nie traktujemy błędów parsera jako automatycznego dowodu wad upstream.

Raporty w artifacts/phase-01c1a, poza Git. Uruchom kolejno:
- scripts/New-NormalizedCommandInventory.ps1
- scripts/Get-ParserDiagnostics.ps1 -UpstreamPath <lokalny klon>
- scripts/Get-CommandInventoryStatistics.ps1
- scripts/Test-Phase01C1A.ps1 -UpstreamPath <lokalny klon>

Walidator sprawdza deterministyczność normalizacji, zachowanie danych, grupowanie, znane false positives i alias Where oraz zgodność liczby błędów per plik. Nie potwierdza semantyki każdego kandydata ani przyczyn błędów.
