# Demo 010 — Structured Logging — JSON Lines

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik potrafi wyjaśnić zapis pojedynczych zdarzeń JSONL, odtworzenie obiektów i filtrowanie poziomu błędu.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Demo generuje trzy fikcyjne zdarzenia w unikalnym katalogu tymczasowym. Nie zapisuje sekretów i usuwa plik po wykonaniu.

## Harmonogram

- 0–1 min — zapytaj, jak odfiltrować błędy z logów bez regexów.
- 1–2 min — omów schemat Utc, Level, Operation.
- 2–3 min — pokaż ConvertTo-Json -Compress i Add-Content.
- 3–5 min — uruchom Demo.ps1 oraz dodatkowy przykład konwersji w pamięci.
- 5–6 min — wyjaśnij ConvertFrom-Json oraz Where-Object Level -eq ERROR.
- 6–7 min — omów retencję, korelację i ochronę danych.

## Polecenia na żywo

```powershell
./Demo.ps1
& {
    $line = [pscustomobject]@{
        Utc = [datetime]::UtcNow.ToString('o')
        Level = 'ERROR'
        Operation = 'Example'
    } | ConvertTo-Json -Compress
    $line
    $line | ConvertFrom-Json | Where-Object Level -eq 'ERROR'
}
```

Pierwsze wywołanie jest właściwą demonstracją. Dalsze polecenia są opcjonalnym rozszerzeniem instruktorskim.

## Omówienie kodu

Każde zdarzenie jest osobnym obiektem serializowanym do jednego wiersza. UtcNow.ToString('o') zapisuje czas UTC w formacie round-trip. Add-Content dopisuje rekordy, Get-Content czyta wiersze, ConvertFrom-Json odtwarza obiekty, a Where-Object filtruje właściwość Level. JSONL nie jest pojedynczą tablicą JSON. W podstawowym demo plik znika w finally; dodatkowy przykład pokazuje format bez pozostawiania pliku. Skrypt nie implementuje trwałego logowania, synchronizacji równoległych zapisów ani rotacji.

## Pytania i odpowiedzi

**Czy ConvertTo-Json -Compress szyfruje dane?** Nie, usuwa zbędne formatowanie.

**Dlaczego UTC?** Ułatwia korelację zdarzeń między strefami czasowymi; nie gwarantuje synchronizacji zegarów.

**Czy JSONL można filtrować bez parsowania?** Można, ale filtrowanie właściwości po parsowaniu jest bardziej odporne na format tekstu.

## Pułapki i plan awaryjny

Nie szukaj events.jsonl po zakończeniu skryptu — został celowo usunięty. Pokaż dodatkowy przykład w pamięci. Przy błędzie parsowania sprawdź rekord osobno, nie ignoruj go automatycznie. Nie publikuj prawdziwych logów bez anonimizacji. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Strukturalne logowanie jobów backupu, Daily Health Check i automatyzacji. Produkcyjne rozszerzenie wymaga m.in. correlation ID, retencji, zabezpieczeń dostępu i obsługi awarii zapisu.
